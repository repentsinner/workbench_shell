import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meta/meta.dart';

import 'layout_constants.dart';
import 'workbench_view_container.dart';
import 'workbench_view_menu.dart';

/// A built-in context menu command (§spec:context-menus): the shell both
/// supplies the entry and handles it, so no host registers an action for it.
///
/// [WorkbenchContextMenuRegion] registers the one action this intent needs, so
/// a built-in entry renders, dispatches and disables through the same
/// `Action`-backed path as a host entry (§spec:action-dispatch).
@internal
class ShellMenuCommandIntent extends Intent {
  /// Runs when the entry is chosen.
  final VoidCallback onInvoke;

  /// Whether the entry is enabled. A disabled entry renders with Material's
  /// disabled chrome and cannot be chosen.
  final bool enabled;

  const ShellMenuCommandIntent(this.onInvoke, {this.enabled = true});
}

class _ShellMenuCommandAction extends Action<ShellMenuCommandIntent> {
  @override
  bool isEnabled(ShellMenuCommandIntent intent) => intent.enabled;

  @override
  Object? invoke(ShellMenuCommandIntent intent) {
    intent.onInvoke();
    return null;
  }
}

/// Opens a context menu of [entries] over [child] (§spec:context-menus).
///
/// A secondary click opens the menu at the pointer. The keyboard context-menu
/// key and Shift+F10 open it while focus rests inside [child], anchored below
/// the focused element, as upstream's context view anchors to an element.
///
/// The menu is the in-window Material menu the Windows and Linux menu bar
/// draws (§spec:menu-bar), on every platform, themed through
/// [workbenchMenuThemeData] and built by [buildMaterialMenuChildren], so a
/// context menu and the View menu render, dispatch and disable alike.
///
/// Internal: each chrome surface supplies its built-in and host entries; the
/// region is not public API.
@internal
class WorkbenchContextMenuRegion extends StatefulWidget {
  /// The menu's entries. An empty list opens nothing.
  final List<WorkbenchMenuEntry> entries;

  final Widget child;

  const WorkbenchContextMenuRegion({
    super.key,
    required this.entries,
    required this.child,
  });

  @override
  State<WorkbenchContextMenuRegion> createState() =>
      _WorkbenchContextMenuRegionState();
}

class _WorkbenchContextMenuRegionState
    extends State<WorkbenchContextMenuRegion> {
  /// The region's box, which a keyboard anchor and the pointer are measured
  /// against, and the context the entries dispatch from: it sits under the
  /// region's own [Actions], so built-in entries find their action.
  final GlobalKey _regionKey = GlobalKey();

  /// The open menu's overlay entry, or null while no menu is open.
  OverlayEntry? _popup;

  static final Map<Type, Action<Intent>> _actions = {
    ShellMenuCommandIntent: _ShellMenuCommandAction(),
  };

  @override
  void didUpdateWidget(covariant WorkbenchContextMenuRegion oldWidget) {
    super.didUpdateWidget(oldWidget);
    // An open menu shows the entries' live state, as the View menu does. The
    // region rebuilds inside a build, where marking the overlay dirty throws,
    // so the menu catches up once the frame is done.
    if (_popup == null) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _popup?.markNeedsBuild(),
    );
  }

  @override
  void dispose() {
    _removePopup();
    super.dispose();
  }

  void _removePopup() {
    _popup
      ?..remove()
      ..dispose();
    _popup = null;
  }

  /// Open the menu with its top-left corner at global [position].
  ///
  /// The menu's anchor is a zero-size box in the overlay at [position] rather
  /// than a wrapper around [WorkbenchContextMenuRegion.child]: a `MenuAnchor`
  /// around the child would insert its overlay portal between the surface and
  /// its semantics, splitting a tab from its tab bar.
  void _openAt(Offset position) {
    final dispatchContext = _regionKey.currentContext;
    if (widget.entries.isEmpty || dispatchContext == null) return;
    _removePopup();
    final overlay = Overlay.of(context);
    final overlayBox = overlay.context.findRenderObject()! as RenderBox;
    final local = overlayBox.globalToLocal(position);
    final themes = InheritedTheme.capture(
      from: dispatchContext,
      to: overlay.context,
    );
    final menuTheme = workbenchMenuThemeData(dispatchContext);
    _popup = OverlayEntry(
      builder: (_) => Positioned(
        left: local.dx,
        top: local.dy,
        child: themes.wrap(
          Theme(
            data: menuTheme,
            child: _ContextMenuPopup(
              menuChildren: buildMaterialMenuChildren(
                dispatchContext,
                widget.entries,
              ),
              onClose: _onPopupClosed,
            ),
          ),
        ),
      ),
    );
    overlay.insert(_popup!);
  }

  /// Remove the closed menu's entry once the frame that closed it is done,
  /// since the close can arrive while the overlay is building.
  void _onPopupClosed() {
    final closed = _popup;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (identical(_popup, closed)) _removePopup();
    });
  }

  /// Upstream treats the pointer as a small block and places the menu below
  /// and beside it, so the row under the pointer is not chosen on release
  /// (`contextview.ts` `getAnchorRect`).
  void _openAtPointer(TapUpDetails details) {
    const block = WorkbenchLayoutConstants.contextMenuPointerAnchorSize;
    _openAt(details.globalPosition + const Offset(0, block));
  }

  /// Open below the focused element's leading edge, upstream's default
  /// element anchor (`AnchorPosition.BELOW`, `AnchorAlignment.LEFT`).
  void _openAtFocus() {
    final focused = FocusManager.instance.primaryFocus;
    if (focused == null || focused.context == null) return;
    _openAt(focused.rect.bottomLeft);
  }

  @override
  Widget build(BuildContext context) {
    return Actions(
      actions: _actions,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.contextMenu): _openAtFocus,
          const SingleActivator(LogicalKeyboardKey.f10, shift: true):
              _openAtFocus,
        },
        child: GestureDetector(
          key: _regionKey,
          behavior: HitTestBehavior.translucent,
          // A secondary click has no semantic action of its own; the keys
          // serve assistive technology, and a tap handler here would split
          // the surface's semantics node in two.
          excludeFromSemantics: true,
          onSecondaryTapUp: _openAtPointer,
          child: widget.child,
        ),
      ),
    );
  }
}

/// The menu itself: a [MenuAnchor] on a zero-size anchor that opens as soon
/// as it is laid out and reports its close.
class _ContextMenuPopup extends StatefulWidget {
  final List<Widget> menuChildren;
  final VoidCallback onClose;

  const _ContextMenuPopup({required this.menuChildren, required this.onClose});

  @override
  State<_ContextMenuPopup> createState() => _ContextMenuPopupState();
}

class _ContextMenuPopupState extends State<_ContextMenuPopup> {
  final MenuController _controller = MenuController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.open();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      controller: _controller,
      onClose: widget.onClose,
      menuChildren: widget.menuChildren,
      child: const SizedBox.shrink(),
    );
  }
}

/// Supplies the pane-header context menu of each view in the containers below
/// it (§spec:context-menus).
///
/// `WorkbenchLayout` owns view visibility (§spec:view-container-title), so it
/// builds the Hide and per-view entries; a [WorkbenchViewContainer] reads them
/// here rather than through a public property.
@internal
class ViewPaneMenuScope extends InheritedWidget {
  /// The full menu for [view]'s header: built-ins, then the host's entries.
  final List<WorkbenchMenuEntry> Function(WorkbenchViewDescriptor view)
  entriesFor;

  const ViewPaneMenuScope({
    super.key,
    required this.entriesFor,
    required super.child,
  });

  static ViewPaneMenuScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ViewPaneMenuScope>();

  @override
  bool updateShouldNotify(ViewPaneMenuScope oldWidget) =>
      entriesFor != oldWidget.entriesFor;
}
