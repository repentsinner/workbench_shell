import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'codicons.dart';
import 'layout_constants.dart';
import 'workbench_intents.dart';
import 'workbench_theme.dart';

/// A node in the View menu's descriptor tree (§spec:menu-model). The
/// shell renders the tree platform-agnostically: a [PlatformMenu] tree
/// on macOS, a Material [SubmenuButton] tree in-window. Hosts build the
/// tree; the shell owns only the rendering.
///
/// An entry is one of:
///
/// - [WorkbenchViewMenuTab] — a command leaf (label + intent).
/// - [WorkbenchMenuCheckbox] — a command carrying a checked state.
/// - [WorkbenchMenuRadio] — a command carrying a selected state; radio
///   entries sharing a submenu read as a mutually-exclusive set.
/// - [WorkbenchMenuSubmenu] — a nested submenu (label + children).
/// - [WorkbenchMenuSeparator] — a divider between adjacent groups.
sealed class WorkbenchMenuEntry {
  const WorkbenchMenuEntry();
}

/// Base for entries that dispatch an [Intent] when selected. The host
/// registers an `Action<Intent>` for the intent's runtime type at the
/// widget that owns the target state; the shell does not constrain the
/// intent shape — each entry carries its own.
sealed class WorkbenchMenuActionEntry extends WorkbenchMenuEntry {
  const WorkbenchMenuActionEntry();

  /// Intent dispatched via `Actions.maybeInvoke` on selection.
  Intent get intent;

  /// Label shown in the menu.
  String get label;

  /// Optional keyboard shortcut, displayed next to the label. The
  /// glyph is cosmetic — hosts bind the activator themselves via a
  /// surrounding `Shortcuts` widget. `WorkbenchShortcuts` only installs
  /// the Cmd/Ctrl+J bottom-panel toggle.
  MenuSerializableShortcut? get shortcut;
}

/// A command leaf the View menu can select. The shell does not own tab
/// content (see package SPEC §spec:tabbed-panel); it only owns the menu
/// chrome.
///
/// The menu item label is static. Selection semantics — focus the
/// tab, or hide the panel if the tab is already focused — are
/// decided by the host's registered `Action<Intent>` handler for
/// [intent].
class WorkbenchViewMenuTab extends WorkbenchMenuActionEntry {
  @override
  final Intent intent;

  @override
  final String label;

  @override
  final MenuSerializableShortcut? shortcut;

  const WorkbenchViewMenuTab({
    required this.intent,
    required this.label,
    this.shortcut,
  });
}

/// A checkable command. [checked] is the host's value, owned through
/// the same controlled/uncontrolled seam as every other property
/// (§spec:layout-customization): the entry reports the current state and
/// the host updates it via the [intent]'s `Action`. Renders upstream's
/// check mark in the row's leading gutter in-window; degrades to a leading
/// "✓ " glyph on the macOS native menu, which carries no checked field.
class WorkbenchMenuCheckbox extends WorkbenchMenuActionEntry {
  @override
  final Intent intent;

  @override
  final String label;

  @override
  final MenuSerializableShortcut? shortcut;

  /// Whether the item shows as checked.
  final bool checked;

  const WorkbenchMenuCheckbox({
    required this.intent,
    required this.label,
    required this.checked,
    this.shortcut,
  });
}

/// A radio command. Radio entries listed together in one submenu read
/// as a mutually-exclusive set: exactly one carries [selected] `true`.
/// Renders the selected member with the same check mark a checked
/// [WorkbenchMenuCheckbox] takes in-window, as upstream does; degrades to a
/// leading "✓ " glyph on the macOS native menu.
class WorkbenchMenuRadio extends WorkbenchMenuActionEntry {
  @override
  final Intent intent;

  @override
  final String label;

  @override
  final MenuSerializableShortcut? shortcut;

  /// Whether this item is the selected member of its group.
  final bool selected;

  const WorkbenchMenuRadio({
    required this.intent,
    required this.label,
    required this.selected,
    this.shortcut,
  });
}

/// A nested submenu — a label plus its own [children] tree. Nests
/// natively on every platform (`PlatformMenu` on macOS, `SubmenuButton`
/// in-window), so it needs no degradation.
class WorkbenchMenuSubmenu extends WorkbenchMenuEntry {
  /// Label shown on the parent menu, opening [children] on hover.
  final String label;

  /// Entries rendered inside the submenu.
  final List<WorkbenchMenuEntry> children;

  const WorkbenchMenuSubmenu({required this.label, required this.children});
}

/// A divider between adjacent menu groups. Leading and trailing
/// separators, and runs of consecutive separators, collapse to nothing.
class WorkbenchMenuSeparator extends WorkbenchMenuEntry {
  const WorkbenchMenuSeparator();
}

bool _isMacOS() => !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

/// Platform-aware workbench menu bar.
///
/// On macOS, installs a [PlatformMenuBar] so the menu surfaces in
/// the system menu bar (with standard app/window/help defaults and
/// native keyboard-shortcut rendering). On other platforms, renders
/// an in-window Material [MenuBar] above [child].
///
/// The View menu is modeled on VS Code: the shell renders the
/// host-supplied [entries] tree (§spec:menu-model) — commands, submenus,
/// separators, and checkable/radio items. Each command dispatches its
/// own [Intent] via `Actions.invoke`; hosts register the matching
/// `Action<Intent>` at the widget that owns the target state. The shell
/// publishes one default intent, [ToggleBottomPanelIntent], bound to
/// Cmd/Ctrl+J by `WorkbenchShortcuts`; hosts add a Panel entry to the
/// tree if they want a menu affordance for it.
class WorkbenchMenuBar extends StatelessWidget {
  /// The View menu's entry tree (§spec:menu-model). Each command-bearing
  /// node dispatches its [WorkbenchMenuActionEntry.intent] on selection.
  final List<WorkbenchMenuEntry> entries;

  /// Child widget tree to wrap. On macOS, [PlatformMenuBar] passes
  /// this through unchanged while attaching menus to the system
  /// menu bar. On other platforms, a Material [MenuBar] is stacked
  /// above [child].
  final Widget child;

  /// When set, forces the native (macOS system menu bar) vs
  /// in-window rendering path. Intended for tests; production
  /// code should leave this null to use the platform default.
  final bool? useNativeMenuBar;

  /// Label for the macOS application menu (the leftmost system-menu
  /// entry, bold by convention). The shell carries no host identity,
  /// so this defaults to the neutral [defaultApplicationMenuLabel];
  /// hosts pass their own application name. macOS shows the bundle's
  /// `CFBundleName` for the app-menu *title* regardless, but
  /// `PlatformMenu.label` must still be non-empty.
  ///
  /// Only the macOS path consumes this; the in-window Material menu
  /// bar renders no application menu.
  final String applicationMenuLabel;

  /// Neutral, host-agnostic default for [applicationMenuLabel]. Keeps
  /// `workbench_shell` free of any host's name so third-party
  /// consumers get a generic label rather than a specific product name.
  static const String defaultApplicationMenuLabel = 'App';

  const WorkbenchMenuBar({
    super.key,
    required this.entries,
    required this.child,
    this.useNativeMenuBar,
    this.applicationMenuLabel = defaultApplicationMenuLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (useNativeMenuBar ?? _isMacOS()) {
      return _buildMacOSMenuBar(context);
    }
    return _buildInWindowMenuBar(context);
  }

  Widget _buildMacOSMenuBar(BuildContext context) {
    return PlatformMenuBar(
      menus: [
        PlatformMenu(
          label: applicationMenuLabel,
          menus: const [
            PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.about),
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.servicesSubmenu,
            ),
            PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.hide),
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.hideOtherApplications,
            ),
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.showAllApplications,
            ),
            PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.quit),
          ],
        ),
        PlatformMenu(
          label: 'View',
          menus: _buildPlatformChildren(context, entries),
        ),
        const PlatformMenu(
          label: 'Window',
          menus: [
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.minimizeWindow,
            ),
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.zoomWindow,
            ),
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.toggleFullScreen,
            ),
          ],
        ),
      ],
      child: child,
    );
  }

  Widget _buildInWindowMenuBar(BuildContext context) {
    final workbench = context.workbenchTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Theme(
          data: workbenchMenuThemeData(context),
          child: Container(
            decoration: BoxDecoration(
              color: workbench.menuBarBackground,
              border: Border(
                bottom: BorderSide(color: workbench.menuBarBorder),
              ),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: MenuBar(
                children: [
                  SubmenuButton(
                    style: _menuBarButtonStyle(workbench),
                    menuChildren: workbenchMenuPanelChildren(
                      _buildMaterialChildren(context, entries),
                    ),
                    child: const Text('View'),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }

  /// Returns a [PlatformMenuItem.onSelected] callback that dispatches
  /// [intent] when the host's registered action reports enabled, or
  /// `null` (which disables the native menu item) otherwise.
  ///
  /// Evaluated at build time: `PlatformMenuBar` rebuilds when its
  /// child tree rebuilds, so hosts that want live enable-state updates
  /// trigger a rebuild of [WorkbenchMenuBar] (e.g. by wrapping it in
  /// a [ListenableBuilder] tied to the same source of truth).
  VoidCallback? _onSelectedFor(BuildContext context, Intent intent) {
    final action = Actions.maybeFind<Intent>(context, intent: intent);
    if (action == null || !action.isEnabled(intent)) return null;
    return () => Actions.maybeInvoke(context, intent);
  }

  // --- macOS native path (PlatformMenu tree) ---

  /// Builds the native menu children for [entries], splitting the list
  /// into [PlatformMenuItemGroup] runs at each [WorkbenchMenuSeparator]
  /// so the native menu draws a divider between groups. A single run
  /// (no separators) is returned unwrapped, since a lone group draws no
  /// divider.
  List<PlatformMenuItem> _buildPlatformChildren(
    BuildContext context,
    List<WorkbenchMenuEntry> entries,
  ) {
    final groups = <List<PlatformMenuItem>>[<PlatformMenuItem>[]];
    for (final entry in entries) {
      switch (entry) {
        case WorkbenchMenuSeparator():
          if (groups.last.isNotEmpty) groups.add(<PlatformMenuItem>[]);
        case WorkbenchMenuSubmenu(:final label, :final children):
          groups.last.add(
            PlatformMenu(
              label: label,
              menus: _buildPlatformChildren(context, children),
            ),
          );
        case final WorkbenchMenuActionEntry entry:
          groups.last.add(
            PlatformMenuItem(
              // The native menu carries no checked field, so a checked
              // checkbox/radio degrades to a leading "✓ " glyph
              // (§spec:menu-model).
              label: _platformLabel(entry),
              shortcut: entry.shortcut,
              onSelected: _onSelectedFor(context, entry.intent),
            ),
          );
      }
    }
    groups.removeWhere((group) => group.isEmpty);
    if (groups.length <= 1) {
      return groups.isEmpty ? const <PlatformMenuItem>[] : groups.single;
    }
    return [for (final group in groups) PlatformMenuItemGroup(members: group)];
  }

  String _platformLabel(WorkbenchMenuActionEntry entry) => switch (entry) {
    WorkbenchMenuCheckbox(:final label, :final checked) =>
      checked ? '✓ $label' : label,
    WorkbenchMenuRadio(:final label, :final selected) =>
      selected ? '✓ $label' : label,
    WorkbenchViewMenuTab(:final label) => label,
  };

  // --- in-window Material path (SubmenuButton tree) ---

  /// Builds the Material menu children for [entries]. Delegates to the shared
  /// [buildMaterialMenuChildren] so the container-title overflow popup
  /// (§spec:view-container-title) renders host entries through the same path.
  List<Widget> _buildMaterialChildren(
    BuildContext context,
    List<WorkbenchMenuEntry> entries,
  ) => buildMaterialMenuChildren(context, entries);
}

/// Renders a [WorkbenchMenuEntry] tree as in-window Material menu children
/// (§spec:menu-model): separators become a [Divider], submenus nest a
/// [SubmenuButton], and command-bearing entries render an enable-aware
/// [WorkbenchMenuRow] bound to the host's `Action<Intent>`.
///
/// Library-internal so both [WorkbenchMenuBar] and the view-container title
/// overflow popup (§spec:view-container-title) share one renderer rather than
/// duplicating the switch.
List<Widget> buildMaterialMenuChildren(
  BuildContext context,
  List<WorkbenchMenuEntry> entries,
) {
  return [
    for (final entry in entries)
      switch (entry) {
        WorkbenchMenuSeparator() => const Divider(height: 1),
        WorkbenchMenuSubmenu(:final label, :final children) => SubmenuButton(
          style: workbenchMenuSubmenuRowStyle,
          menuChildren: workbenchMenuPanelChildren(
            buildMaterialMenuChildren(context, children),
          ),
          child: Text(label),
        ),
        final WorkbenchMenuActionEntry entry => _EnableAwareMenuEntry(
          key: ValueKey('view-menu-${entry.intent.runtimeType}-${entry.label}'),
          entry: entry,
          dispatchContext: context,
        ),
      },
  ];
}

/// Forces in-window Material menu chrome — `MenuBar`, `MenuAnchor`,
/// `SubmenuButton`, `MenuItemButton` and the shell's menu rows — to read from
/// [WorkbenchTheme] rather than the ambient [ThemeData]. macOS's system menu
/// bar is untouched; it renders through `PlatformMenuBar` (`NSMenu`), which
/// ignores Material theming.
///
/// The popup — panel, rows and separators — reads VS Code's `menu.*` family;
/// the strip that opens it keeps `menubar.*` (§spec:chrome-material-theming).
/// `MenuButtonThemeData` covers both top-level `SubmenuButton`s and the
/// `MenuItemButton`/checkbox entries inside a menu — all descend from Flutter's
/// private menu-button base and resolve through `MenuButtonTheme` (Flutter
/// exposes no separate `SubmenuButtonTheme`) — so it carries the popup's row
/// styling and the strip's own buttons override it with
/// [_menuBarButtonStyle], which a widget-level `style` lets them do. Shared by
/// the View menu bar and the view-container title overflow popup
/// (§spec:view-container-title) so both surfaces render identically.
ThemeData workbenchMenuThemeData(BuildContext context) {
  final workbench = context.workbenchTheme;
  return Theme.of(context).copyWith(
    menuBarTheme: MenuBarThemeData(style: workbenchMenuBarStyle(workbench)),
    menuButtonTheme: MenuButtonThemeData(
      style: workbenchMenuButtonStyle(workbench),
    ),
    menuTheme: workbenchMenuTheme(workbench),
    dividerTheme: DividerThemeData(color: workbench.menuSeparatorBackground),
  );
}

/// Strip styling for a menu bar, from the `menubar.*` family
/// (§spec:chrome-material-theming): the bar's own flat, square, unpadded
/// panel. Context-free for the same reason as [workbenchMenuButtonStyle].
@internal
MenuStyle workbenchMenuBarStyle(WorkbenchTheme workbench) {
  return MenuStyle(
    backgroundColor: WidgetStatePropertyAll(workbench.menuBarBackground),
    elevation: const WidgetStatePropertyAll(0),
    shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
    padding: const WidgetStatePropertyAll(EdgeInsets.zero),
  );
}

/// Row styling for a popup menu, from the `menu.*` family
/// (§spec:chrome-material-theming). Takes a [WorkbenchTheme] rather than a
/// [BuildContext] so both menu surfaces share one definition: the shell's own
/// popups through [workbenchMenuThemeData], and a host's `MenuAnchor` through
/// `applyWorkbenchChrome`, which composes onto a [ThemeData] and has no
/// context to read.
@internal
ButtonStyle workbenchMenuButtonStyle(WorkbenchTheme workbench) {
  final foreground = workbench.menuForeground;
  final selectionForeground = workbench.menuSelectionForeground;
  final selectionBackground = workbench.menuSelectionBackground;
  final selectionBorder = workbench.menuSelectionBorder;
  final disabledForeground = workbench.disabledForeground;
  // The row's glyphs follow the highlight in the label's colour.
  final rowIconColor = WidgetStateProperty.resolveWith<Color>(
    (states) => _isRowHighlighted(states) ? selectionForeground : foreground,
  );
  // A disabled row's label takes `disabledForeground` (menu.ts
  // `.action-item.disabled .action-label`); its glyphs keep the row colour
  // and dim by opacity instead.
  final rowForeground = WidgetStateProperty.resolveWith<Color>(
    (states) => states.contains(WidgetState.disabled)
        ? disabledForeground
        : rowIconColor.resolve(states),
  );
  return ButtonStyle(
    // The highlighted row paints a real fill rather than an ink overlay, so
    // a translucent `menu.selectionBackground` (2026 Dark) composites over
    // the panel the way it does upstream.
    backgroundColor: WidgetStateProperty.resolveWith(
      (states) =>
          _isRowHighlighted(states) ? selectionBackground : Colors.transparent,
    ),
    foregroundColor: rowForeground,
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    // `.monaco-menu { font-size: 13px }`, which the row label inherits.
    textStyle: WidgetStatePropertyAll(
      workbench.bodyText.copyWith(color: foreground),
    ),
    iconColor: rowIconColor,
    // VS Code registers `menu.selectionBorder` as null outside high
    // contrast; the highlighted row then draws no outline.
    side: selectionBorder == null
        ? null
        : WidgetStateProperty.resolveWith(
            (states) => _isRowHighlighted(states)
                ? BorderSide(color: selectionBorder)
                : BorderSide.none,
          ),
    // VS Code sizes a row at [WorkbenchLayoutConstants.menuRowHeight] and
    // rounds its fill; Material's MenuItemButton is taller and square, and
    // pads itself out to a touch target. Shrink-wrap so the rendered row
    // matches the shell's density rather than Material's touch sizing.
    minimumSize: const WidgetStatePropertyAll(
      Size(0, WorkbenchLayoutConstants.menuRowHeight),
    ),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    shape: const WidgetStatePropertyAll(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(WorkbenchLayoutConstants.cornerRadiusMedium),
        ),
      ),
    ),
  );
}

/// Panel styling for a popup menu, from the `menu.*` family. Shares its
/// context-free shape with [workbenchMenuButtonStyle] for the same reason.
@internal
MenuStyle workbenchMenuPanelStyle(WorkbenchTheme workbench) {
  final menuBorder = workbench.menuBorder;
  return MenuStyle(
    backgroundColor: WidgetStatePropertyAll(workbench.menuBackground),
    surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
    elevation: const WidgetStatePropertyAll(2),
    // `menu.border` is null outside high contrast — leave the side unset so
    // the panel keeps the shape's own `BorderSide.none`.
    side: menuBorder == null
        ? null
        : WidgetStatePropertyAll(BorderSide(color: menuBorder)),
    // `margin: 0 4px` on each row and `padding: 4px 0` on the panel, both
    // supplied here so a row's rounded fill stops short of the panel edge
    // and the end rows clear its corners.
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(
        horizontal: WorkbenchLayoutConstants.menuRowInset,
        vertical: WorkbenchLayoutConstants.menuPanelVerticalPadding,
      ),
    ),
    // `.monaco-menu { border-radius: var(--vscode-cornerRadius-large) }` —
    // the outer tier, in the base stylesheet rather than only under the
    // treatment, so every menu rounds.
    shape: const WidgetStatePropertyAll(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(WorkbenchLayoutConstants.cornerRadiusLarge),
        ),
      ),
    ),
  );
}

/// Opacity of a row's secondary glyphs — the submenu indicator and the
/// keybinding label — in menu.ts `.keybinding, .submenu-indicator
/// { opacity: 0.7 }`.
const double _menuSecondaryOpacity = 0.7;

/// Opacity of those glyphs on a disabled row, menu.ts
/// `.action-item.disabled .keybinding, .action-item.disabled
/// .submenu-indicator { opacity: 0.4 }`.
const double _menuDisabledSecondaryOpacity = 0.4;

/// The popup menu theme: the [workbenchMenuPanelStyle] panel and the submenu
/// indicator.
@internal
MenuThemeData workbenchMenuTheme(WorkbenchTheme workbench) {
  return MenuThemeData(
    style: workbenchMenuPanelStyle(workbench),
    // menu.ts appends `Codicon.menuSubmenu` — `chevron-right` in
    // codicons.ts — at 16px, in place of Material's filled arrow.
    submenuIcon: WidgetStateProperty.resolveWith(
      (states) => Opacity(
        opacity: states.contains(WidgetState.disabled)
            ? _menuDisabledSecondaryOpacity
            : _menuSecondaryOpacity,
        child: const Icon(
          Codicons.chevronRight,
          size: WorkbenchLayoutConstants.iconMd,
        ),
      ),
    ),
  );
}

/// Holds a popup's rows at upstream's minimum panel width,
/// `.monaco-menu { min-width: 160px }`
/// ([WorkbenchLayoutConstants.menuMinWidth]).
///
/// `MenuStyle.minimumSize` cannot carry it: a `SubmenuButton` opens its panel
/// with `crossAxisUnconstrained` left at true, which lifts the panel out of
/// the width constraint. The panel sizes to its widest child and stretches
/// the rest, so a minimum on each child, less the panel's row inset on both
/// sides, widens the whole panel.
@internal
List<Widget> workbenchMenuPanelChildren(List<Widget> children) => [
  for (final child in children)
    ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth:
            WorkbenchLayoutConstants.menuMinWidth -
            2 * WorkbenchLayoutConstants.menuRowInset,
      ),
      child: child,
    ),
];

/// Whether a popup row draws its `menu.selection*` state. VS Code highlights
/// the row under the pointer and the row keyboard focus has landed on, and
/// keeps that highlight while the row is pressed.
bool _isRowHighlighted(Set<WidgetState> states) =>
    states.contains(WidgetState.hovered) ||
    states.contains(WidgetState.focused) ||
    states.contains(WidgetState.pressed);

/// Styling for the in-window strip's top-level `SubmenuButton`s, which read
/// `menubar.*` rather than the `menu.*` family [workbenchMenuThemeData]
/// installs for the popup they open. Applied as a widget-level `style`, which
/// takes precedence over `MenuButtonTheme`.
ButtonStyle _menuBarButtonStyle(WorkbenchTheme workbench) {
  final foreground = workbench.menuBarForeground;
  return ButtonStyle(
    backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
    foregroundColor: WidgetStatePropertyAll(foreground),
    overlayColor: WidgetStatePropertyAll(workbench.menuBarHoverBackground),
    textStyle: WidgetStatePropertyAll(
      workbench.helperStyle.copyWith(color: foreground),
    ),
    iconColor: WidgetStatePropertyAll(foreground),
    side: const WidgetStatePropertyAll(BorderSide.none),
    shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
  );
}

/// Renders one command-bearing [WorkbenchMenuActionEntry] — a command,
/// checkbox, or radio — on the in-window Material path, mirroring the
/// enable state of the host's registered `Action<Intent>`. When no
/// matching action exists, or the action reports `isActionEnabled ==
/// false`, the row renders with a null callback, which paints it disabled.
///
/// Subscribes to the action via [Action.addActionListener] so that
/// hosts can toggle availability at runtime (e.g. register or
/// unregister a bottom-panel tab) and the menu re-renders without a
/// full parent rebuild.
class _EnableAwareMenuEntry extends StatefulWidget {
  const _EnableAwareMenuEntry({
    super.key,
    required this.entry,
    required this.dispatchContext,
  });

  final WorkbenchMenuActionEntry entry;
  final BuildContext dispatchContext;

  @override
  State<_EnableAwareMenuEntry> createState() => _EnableAwareMenuEntryState();
}

class _EnableAwareMenuEntryState extends State<_EnableAwareMenuEntry> {
  Action<Intent>? _action;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateActionSubscription();
  }

  @override
  void didUpdateWidget(_EnableAwareMenuEntry oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entry.intent.runtimeType != widget.entry.intent.runtimeType ||
        oldWidget.dispatchContext != widget.dispatchContext) {
      _updateActionSubscription();
    }
  }

  void _updateActionSubscription() {
    final resolved = Actions.maybeFind<Intent>(
      widget.dispatchContext,
      intent: widget.entry.intent,
    );
    if (identical(resolved, _action)) return;
    _action?.removeActionListener(_handleActionChanged);
    _action = resolved;
    _action?.addActionListener(_handleActionChanged);
  }

  void _handleActionChanged(Action<Intent> action) {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _action?.removeActionListener(_handleActionChanged);
    super.dispose();
  }

  void _invoke() =>
      Actions.maybeInvoke(widget.dispatchContext, widget.entry.intent);

  @override
  Widget build(BuildContext context) {
    final action = _action;
    final enabled = action != null && action.isEnabled(widget.entry.intent);
    final entry = widget.entry;
    return WorkbenchMenuRow(
      label: entry.label,
      shortcut: entry.shortcut,
      onPressed: enabled ? _invoke : null,
      checked: switch (entry) {
        WorkbenchMenuCheckbox(:final checked) => checked,
        WorkbenchMenuRadio(:final selected) => selected,
        WorkbenchViewMenuTab() => null,
      },
      inMutuallyExclusiveGroup: entry is WorkbenchMenuRadio,
    );
  }
}

/// Widget-level style for a shell submenu row. The label takes the shared
/// leading gutter every row reserves (`.action-label { padding: 0 2em }`),
/// and the chevron ends [WorkbenchLayoutConstants.menuSubmenuIndicatorEndInset]
/// short of the row's end.
@internal
const ButtonStyle workbenchMenuSubmenuRowStyle = ButtonStyle(
  padding: WidgetStatePropertyAll(
    EdgeInsetsDirectional.only(
      start: WorkbenchLayoutConstants.menuGutterWidth,
      end: WorkbenchLayoutConstants.menuSubmenuIndicatorEndInset,
    ),
  ),
);

/// A row draws its own gutter, label and keybinding, so the button adds no
/// padding of its own.
const ButtonStyle _menuRowStyle = ButtonStyle(
  padding: WidgetStatePropertyAll(EdgeInsets.zero),
);

/// One in-window popup command row, laid out as upstream's
/// `.action-menu-item` in
/// [`menu.ts`](https://github.com/microsoft/vscode/blob/1.148.0/src/vs/base/browser/ui/menu/menu.ts):
/// a [WorkbenchLayoutConstants.menuGutterWidth] leading gutter that holds the
/// `Codicon.menuSelection` check mark when the row is checked, the label, and
/// the keybinding one gutter in from the row's end.
///
/// Every row reserves the gutter, checked or not, so labels align down the
/// menu. A checkable row draws a codicon rather than a Material checkbox or
/// radio, and reports its state to assistive technology as upstream's
/// `aria-checked` does.
///
/// Library-internal: the View menu, the view-container overflow and the
/// split-button menu share it so every shell menu row reads the same.
@internal
class WorkbenchMenuRow extends StatefulWidget {
  const WorkbenchMenuRow({
    super.key,
    required this.label,
    this.onPressed,
    this.checked,
    this.inMutuallyExclusiveGroup = false,
    this.shortcut,
  });

  /// Text of the row.
  final String label;

  /// Runs when the row is chosen; null disables the row.
  final VoidCallback? onPressed;

  /// The row's checked state, or null for a row that is not checkable.
  final bool? checked;

  /// Whether the row is one member of a radio group.
  final bool inMutuallyExclusiveGroup;

  /// Keybinding shown at the row's end. Cosmetic: the host binds it.
  final MenuSerializableShortcut? shortcut;

  @override
  State<WorkbenchMenuRow> createState() => _WorkbenchMenuRowState();
}

class _WorkbenchMenuRowState extends State<WorkbenchMenuRow> {
  // The keybinding's opacity follows the row's hover, focus and disabled
  // states, which `MenuItemButton` reports only through this controller. The
  // button writes it while building, so only a descendant listens.
  final WidgetStatesController _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const gutter = WorkbenchLayoutConstants.menuGutterWidth;
    final shortcut = widget.shortcut;
    final checked = widget.checked;
    return MenuItemButton(
      statesController: _states,
      style: _menuRowStyle,
      onPressed: widget.onPressed,
      child: Semantics(
        checked: checked,
        inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup
            ? true
            : null,
        child: Row(
          children: [
            SizedBox(
              width: gutter,
              child: checked ?? false
                  ? const Center(
                      child: Icon(
                        Codicons.check,
                        size: WorkbenchLayoutConstants.menuCheckIconSize,
                      ),
                    )
                  : null,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: gutter),
                child: Text(widget.label),
              ),
            ),
            if (shortcut != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: gutter),
                child: ValueListenableBuilder<Set<WidgetState>>(
                  valueListenable: _states,
                  builder: (context, states, _) => Opacity(
                    opacity: _keybindingOpacity(states),
                    // The keybinding keeps the row colour on a disabled row,
                    // where only the label takes `disabledForeground`.
                    child: Text(
                      _keybindingLabel(shortcut),
                      style: TextStyle(color: IconTheme.of(context).color),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The keybinding's opacity: `.keybinding { opacity: 0.7 }`, lifted to full
/// under the pointer or keyboard focus (`.action-menu-item:hover .keybinding
/// { opacity: unset }`), and 0.4 on a disabled row.
double _keybindingOpacity(Set<WidgetState> states) {
  if (states.contains(WidgetState.disabled)) {
    return _menuDisabledSecondaryOpacity;
  }
  if (states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.focused)) {
    return _menuHighlightedSecondaryOpacity;
  }
  return _menuSecondaryOpacity;
}

/// Opacity of the keybinding on the highlighted row, where upstream unsets
/// the dim.
const double _menuHighlightedSecondaryOpacity = 1;

/// A keybinding's label as upstream's
/// [`keybindingLabels.ts`](https://github.com/microsoft/vscode/blob/1.148.0/src/vs/base/common/keybindingLabels.ts)
/// writes it: Ctrl, Shift, Alt, then the platform key, then the key. macOS
/// joins the glyphs with no separator (`⌃⇧⌥⌘`); Windows and Linux join the
/// words with "+", naming the meta key "Windows" and "Super".
String _keybindingLabel(MenuSerializableShortcut shortcut) {
  final serialized = shortcut.serializeForMenu();
  final (ctrl, shift, alt, meta, separator) = switch (defaultTargetPlatform) {
    TargetPlatform.macOS || TargetPlatform.iOS => ('⌃', '⇧', '⌥', '⌘', ''),
    TargetPlatform.windows => ('Ctrl', 'Shift', 'Alt', 'Windows', '+'),
    TargetPlatform.linux ||
    TargetPlatform.android ||
    TargetPlatform.fuchsia => ('Ctrl', 'Shift', 'Alt', 'Super', '+'),
  };
  final key = serialized.trigger?.keyLabel ?? serialized.character ?? '';
  return [
    if (serialized.control ?? false) ctrl,
    if (serialized.shift ?? false) shift,
    if (serialized.alt ?? false) alt,
    if (serialized.meta ?? false) meta,
    if (key.isNotEmpty) key,
  ].join(separator);
}

/// Keyboard shortcut wrapper for the one command the shell defaults:
/// Cmd/Ctrl+J to toggle the bottom panel.
///
/// Dispatches [ToggleBottomPanelIntent] via Flutter's `Shortcuts`
/// primitive; hosts register `Action<ToggleBottomPanelIntent>` at the
/// widget that owns the panel-visibility flag.
///
/// This widget ships only this single binding. A `WorkbenchLayout` with
/// editor tabs binds the editor-tab commands itself, because it owns the
/// state they act on (§spec:shortcuts). Hosts install any other workbench
/// shortcuts (tab-focus, command-palette, etc.) via a surrounding
/// `Shortcuts` widget with their own intent vocabulary.
/// Host-specific extras can also pass through [extraShortcuts], which
/// merges into the default map.
class WorkbenchShortcuts extends StatelessWidget {
  final Widget child;

  /// Extra app-defined shortcuts merged into the default map.
  final Map<ShortcutActivator, Intent>? extraShortcuts;

  const WorkbenchShortcuts({
    super.key,
    required this.child,
    this.extraShortcuts,
  });

  @override
  Widget build(BuildContext context) {
    final shortcuts = <ShortcutActivator, Intent>{
      // Bottom panel toggle: Cmd+J on macOS, Ctrl+J elsewhere. Both
      // activators live in the map so the binding fires regardless of
      // which platform the user is on.
      const SingleActivator(LogicalKeyboardKey.keyJ, meta: true):
          const ToggleBottomPanelIntent(),
      const SingleActivator(LogicalKeyboardKey.keyJ, control: true):
          const ToggleBottomPanelIntent(),
      ...?extraShortcuts,
    };

    return Shortcuts(
      shortcuts: shortcuts,
      child: Focus(autofocus: true, child: child),
    );
  }
}
