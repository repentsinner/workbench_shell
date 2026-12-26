import 'package:material_ui/material_ui.dart';

import '../layout_constants.dart';
import '../workbench_hover.dart';
import '../workbench_theme.dart';
import '../workbench_view_menu.dart';
import 'hover_style.dart';

/// Compose the workbench chrome's Material theming onto a host's
/// [base] [ThemeData].
///
/// `workbench_shell` does not merely expose chrome tokens — it
/// **applies** them. This helper returns a [ThemeData] that carries:
///
/// - the [chrome] [WorkbenchTheme] as a [ThemeExtension], replacing any
///   stale [WorkbenchTheme] already on [base] while keeping every other
///   host extension (e.g. a domain theme) intact;
/// - VS Code's three flat button tiers, all de-pilled to
///   [WorkbenchLayoutConstants.buttonShape] (4px rectangle) and sized to
///   VS Code's compact [WorkbenchLayoutConstants.buttonHeight]:
///   - [FilledButton] (primary): fill `button.background`, label
///     `button.foreground`, via the `primary` / `onPrimary` roles;
///   - [FilledButton.tonal] (secondary): fill `button.secondaryBackground`,
///     label `button.secondaryForeground`, via the `secondaryContainer` /
///     `onSecondaryContainer` roles;
///   - [TextButton] (text / link): label the link accent.
/// - [OutlinedButton] and [ElevatedButton] rendered as the secondary tier,
///   at the same flat compact sizing, so no Material button a host places
///   falls back to Material 3's pill.
/// - a [SegmentedButtonThemeData] for the single-select jog selectors
///   (mode toggle, distance ladders, percent), inheriting the same 4px
///   shape and compact height with a **neutral** selected-segment fill
///   (`button.secondaryBackground`) that reads as "chosen" without
///   competing with the primary-action blue (§spec:layout-constants-canon).
/// - an [IconButtonThemeData] for bare [IconButton]s, glyph color from
///   the `iconForeground` token (VS Code `icon.foreground`) at the same
///   flat compact sizing (§spec:chrome-material-theming). A selected
///   [IconButton] (`isSelected: true`) is VS Code's toggle, painted from
///   the `inputOption.active*` fill, glyph and border tokens.
/// - the menu and select family — [MenuThemeData], [MenuButtonThemeData],
///   [MenuBarThemeData] and [DropdownMenuThemeData] — so a host's stock
///   [MenuAnchor] and [DropdownMenu] read the `menu.*` and `dropdown.*`
///   token families without per-widget wiring.
/// - an [InputDecorationThemeData] that paints a stock [TextField] or
///   [TextFormField] as VS Code's input box from the `input.*` tokens, with
///   a `focusBorder` hairline on focus. The [DropdownMenu] trigger keeps its
///   own `dropdown.*` decoration.
///
/// The button tiers are flat — elevation pinned to 0 across every state. The
/// helper keeps [FilledButton]'s hover/pressed state-layer *overlay* (the
/// color highlight) but drops its 1dp hover *elevation*: that elevation
/// renders the button through a PhysicalShape, which paints a transparent
/// resting fill as opaque black, flashing black on the un-hover
/// animation in themes whose secondary fill is transparent. Flat-always
/// removes the flash and matches VS Code, which never elevates buttons.
/// Hover colour is left to FilledButton — not a pixel-perfect VS Code
/// hover recreation. The border is transparent in themes that
/// omit `button.border`; modern themes (Dark Modern, Dark 2026) set a
/// transparent secondary fill and rely on the border to keep the
/// secondary tier visible.
///
/// Resting fills are driven through **color-scheme roles**, not an
/// explicit `backgroundColor` on a button theme. A single shared
/// [FilledButtonThemeData] styles both [FilledButton] and its
/// `.tonal` variant, so an explicit `backgroundColor` there would
/// collapse the two tiers to one fill. Instead the helper points the
/// `primary` role at `button.background` (which [FilledButton] reads)
/// and the `secondaryContainer` role at `button.secondaryBackground`
/// (which [FilledButton.tonal] reads), so the variants render distinct
/// fills from one composable call. The shared theme carries only shape
/// and size — properties both tiers share.
///
/// The helper **composes onto** [base] rather than replacing it: the
/// host keeps its own brightness and domain widget themes while
/// inheriting VS Code chrome. It does repurpose the `primary` /
/// `onPrimary` color-scheme roles to the button accent, so other
/// primary-driven Material controls (switches, sliders, focus rings)
/// adopt the VS Code accent — the coherent mapping for a VS Code chrome.
/// A host obtains VS Code Material theming with one call instead of
/// hand-wiring each widget theme. See SPEC §spec:chrome-material-theming.
///
/// Extensible by design: the button family, the menu and select family and
/// text input are the Material surfaces the chrome owns. Further surfaces join
/// them here without changing call sites, each themed whole rather than in
/// part (§spec:chrome-material-theming).
ThemeData applyWorkbenchChrome(ThemeData base, WorkbenchTheme chrome) {
  // Drop any prior WorkbenchTheme, keep all other host extensions,
  // then install the supplied chrome theme.
  final extensions = [
    ...base.extensions.values.where((e) => e is! WorkbenchTheme),
    chrome,
  ];

  // Compact, flat sizing shared by every button tier — VS Code height
  // and shape, without Material's 48px touch target.
  const buttonShape = WorkbenchLayoutConstants.buttonShape;
  const buttonMinSize = Size(0, WorkbenchLayoutConstants.buttonHeight);
  const buttonPadding = WorkbenchLayoutConstants.buttonPadding;

  // The popup panel the shell's own menus paint (§spec:menu-model). The
  // select's open list derives from it below, so both popup surfaces share
  // one elevation, shape and surface tint and differ only in the token
  // family they fill from.
  final menuPanelStyle = workbenchMenuPanelStyle(chrome);

  // Select trigger hairline. `dropdown.border` chains to
  // `dropdown.background` in dark themes, so an unstyled dark theme draws
  // a hairline the colour of the fill — invisible, exactly as upstream
  // renders it. VS Code draws no distinct focus border on the select
  // trigger (`selectBox.css` styles only radius and cursor; the focus ring
  // lives on the open list's rows), so every state takes one side.
  //
  // The corner radius is the controls tier VS Code gives the select
  // (`selectBox.css`: `--vscode-cornerRadius-small`), which
  // [OutlineInputBorder] already defaults to; a test pins the two together
  // so a change to the tier cannot drift this border away from it.
  OutlineInputBorder hairline(Color color) =>
      OutlineInputBorder(borderSide: BorderSide(color: color));
  final dropdownBorder = hairline(chrome.dropdownBorder);

  // Text input hairlines. VS Code always draws a 1px `input.border` around
  // `.monaco-inputbox`, transparent when the theme leaves it unset, and on
  // focus the workbench outlines it 1px `focusBorder` inset over that
  // hairline (`style.css` `.synthetic-focus`), so the focused border
  // replaces the resting one at the same width, at the select's radius.
  final inputBorder = hairline(chrome.inputBorder);
  final inputFocusedBorder = hairline(chrome.focusBorder);
  final inputPlaceholderStyle = TextStyle(
    color: chrome.inputPlaceholderForeground,
  );

  // Material's third and fourth button variants, rendered as the secondary
  // tier (see the outlined and elevated themes below). One style serves
  // both: `ElevatedButton.styleFrom` adds to its `elevation` on hover,
  // focus and press, so elevation is pinned with a constant rather than a
  // base, for the reason the filled tiers stay flat. styleFrom still derives
  // the state-layer overlay and the disabled colours.
  final secondaryTierStyle = ElevatedButton.styleFrom(
    backgroundColor: chrome.buttonSecondaryBackground,
    foregroundColor: chrome.buttonSecondaryForeground,
    shape: buttonShape,
    side: BorderSide(color: chrome.buttonBorder),
    textStyle: chrome.buttonTextStyle,
    minimumSize: buttonMinSize,
    padding: buttonPadding,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  ).copyWith(elevation: const WidgetStatePropertyAll(0));

  // IconButton's flat compact base. The hover layer derives the press and
  // focus overlay from `iconForeground`, even though the selected-state
  // resolver below replaces the glyph colour.
  final iconButtonBase = IconButton.styleFrom(
    foregroundColor: chrome.iconForeground,
    shape: buttonShape,
    minimumSize: buttonMinSize,
    padding: buttonPadding,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );
  // TextButton's link-tier base. Its derived disabled colour and press
  // overlay survive the hover overrides below.
  final textButtonBase = TextButton.styleFrom(
    foregroundColor: chrome.accentForeground,
    shape: buttonShape,
    textStyle: chrome.buttonTextStyle,
    minimumSize: buttonMinSize,
    padding: buttonPadding,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );
  final iconButtonHover = toolbarHoverStyle(
    chrome,
    foreground: chrome.iconForeground,
  );

  return base.copyWith(
    extensions: extensions,
    // Drive both filled tiers through color-scheme roles: FilledButton
    // reads primary/onPrimary, FilledButton.tonal reads
    // secondaryContainer/onSecondaryContainer. A shared
    // FilledButtonThemeData cannot give them different fills, so an
    // explicit backgroundColor would collapse the two tiers.
    colorScheme: base.colorScheme.copyWith(
      primary: chrome.buttonBackground,
      onPrimary: chrome.buttonForeground,
      secondaryContainer: chrome.buttonSecondaryBackground,
      onSecondaryContainer: chrome.buttonSecondaryForeground,
    ),
    // Filled tiers: shape, compact size, and the VS Code button border.
    // Fill comes from the color-scheme roles above; the hover/pressed
    // state-layer overlay is left to FilledButton. The border is
    // transparent in themes without `button.border`; in modern themes
    // (Dark Modern, Dark 2026) it is what keeps the secondary tier —
    // transparent-filled at rest — visible.
    //
    // Upstream strokes the secondary tier from `button.secondaryBorder` and
    // hovers it to `button.secondaryHoverBackground` (§spec:split-button).
    // Flutter routes [FilledButton] and [FilledButton.tonal] through one
    // [FilledButtonTheme] — the variant is private, and a state resolver sees
    // only [WidgetState] — so a single theme cannot give the two tiers
    // different strokes or hover fills. Only the fill and label split, via the
    // colour-scheme roles each variant reads. The tonal hover therefore stays
    // Material's overlay, composited from `onSecondaryContainer`
    // (`button.secondaryForeground`) over `secondaryContainer`
    // (`button.secondaryBackground`) — both chrome-set, so no unset role
    // leaks. `WorkbenchSplitButton` renders its own tiers and takes the
    // `button.secondary*` pair directly.
    //
    // Elevation is pinned to 0 across all states. FilledButton's default
    // 1dp hover elevation renders the button through a PhysicalShape,
    // which paints a transparent fill (modern themes' resting secondary
    // background) as opaque black — a black flash on the un-hover
    // elevation animation. Flat-always removes it, and VS Code buttons
    // never elevate regardless.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        shape: buttonShape,
        side: BorderSide(color: chrome.buttonBorder),
        textStyle: chrome.buttonTextStyle,
        minimumSize: buttonMinSize,
        padding: buttonPadding,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    ),
    // Material's third and fourth variants, rendered as the secondary tier.
    // VS Code has two button tiers, so these map onto the quieter one
    // rather than inventing a tier upstream lacks; left unthemed they
    // render Material 3's pill beside flat chrome (§spec:chrome-material-theming).
    // Each has a theme of its own, unlike the tonal tier, so the fill and
    // label are set directly, from the one shared style.
    outlinedButtonTheme: OutlinedButtonThemeData(style: secondaryTierStyle),
    elevatedButtonTheme: ElevatedButtonThemeData(style: secondaryTierStyle),
    // Text / link tier: link accent label, 4px corners, compact size. A
    // hovered label shifts to `textLink.activeForeground`, as a hovered
    // VS Code link does, with no state layer behind it (§spec:hover-canon).
    // Disabled and pressed states keep styleFrom's derived colours, so a
    // disabled link never takes the live hover colour.
    textButtonTheme: TextButtonThemeData(
      style: textButtonBase.copyWith(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.hovered) &&
                  !states.contains(WidgetState.disabled)
              ? chrome.textLinkActiveForeground
              : textButtonBase.foregroundColor?.resolve(states),
        ),
        overlayColor: withoutHoverLayer(textButtonBase.overlayColor),
      ),
    ),
    // Single-select segmented control. It shares the button tiers' 4px
    // shape, compact height and text style, so dense selectors stay aligned
    // with the rest of the chrome (§spec:layout-constants-canon).
    //
    // The selected segment takes VS Code's checked-toggle treatment, a
    // subtle accent tint plus a solid accent border (`inputOption.active*`),
    // which reads as "chosen" without competing with the primary-action
    // fill. A hovered unselected segment fills `inputOption.hoverBackground`,
    // the same toggle's hover; a hovered selected one keeps its active
    // treatment. Hover draws no state layer, and a press keeps the overlay
    // styleFrom derives from the label colour (§spec:hover-canon). Disabled
    // segments dim their label (descriptionForeground) so they read as
    // unavailable, not merely unselected (§spec:chrome-material-theming).
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? chrome.inputOptionActiveBackground
              : states.contains(WidgetState.hovered)
              ? chrome.inputOptionHoverBackground
              : null,
        ),
        overlayColor: withoutHoverLayer(
          SegmentedButton.styleFrom(
            foregroundColor: chrome.foreground,
          ).overlayColor,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? chrome.descriptionForeground
              : chrome.foreground,
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? BorderSide(color: chrome.inputOptionActiveBorder)
              : BorderSide(color: chrome.panelBorderOrTransparent),
        ),
        shape: const WidgetStatePropertyAll(buttonShape),
        textStyle: WidgetStatePropertyAll(chrome.buttonTextStyle),
        minimumSize: const WidgetStatePropertyAll(buttonMinSize),
        // A dense selector packs 5–6 segments across a side bar. Flutter's
        // default segment padding is sized for a handful of wide segments
        // and squeezes a 6-up cell below its label width, wrapping a
        // three-character label to two lines. A tight horizontal pad
        // keeps short labels single-line; the equal-width distribution and
        // [buttonMinSize] still give every segment a comfortable tap target.
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(
            horizontal: WorkbenchLayoutConstants.spacingSize40,
          ),
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    ),
    // Bare IconButton — glyph color from the dedicated iconForeground
    // token (VS Code icon.foreground), at the shared flat compact sizing.
    // Without this, an IconButton placed under the chrome falls back to
    // the host base ThemeData's onSurfaceVariant — a role the chrome
    // leaves unset, rendering the glyph near-invisible against the chrome
    // background (§spec:chrome-material-theming). Hover is a
    // `toolbar.hoverBackground` fill with no state layer, as VS Code paints
    // a hovered action-bar icon; a press keeps Material's overlay.
    //
    // A selected IconButton (`isSelected: true`) is VS Code's toggle —
    // the find widget's Match Case / Whole Word / Regex control. Upstream's
    // `Toggle` paints its checked state from the three `inputOption.active*`
    // tokens and keeps a transparent 1px stroke when unchecked, so the
    // glyph does not shift as the state flips. These resolvers outrank
    // Material 3's selected defaults (a `primary` glyph), which would
    // otherwise read as a second accent (§spec:chrome-material-theming).
    iconButtonTheme: IconButtonThemeData(
      style: iconButtonBase.copyWith(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? null
              : states.contains(WidgetState.selected)
              ? chrome.inputOptionActiveForeground
              : chrome.iconForeground,
        ),
        // A checked toggle keeps its fill on hover, because upstream sets
        // that fill inline where its :hover rule cannot reach.
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? chrome.inputOptionActiveBackground
              : iconButtonHover.backgroundColor?.resolve(states),
        ),
        overlayColor: iconButtonHover.overlayColor,
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? chrome.inputOptionActiveBorder
                : const Color(0x00000000),
          ),
        ),
      ),
    ),
    // Popup menu panel and rows, from the `menu.*` family. These are the
    // same builders the shell's own popups use through
    // `workbenchMenuThemeData`, so a host's bare [MenuAnchor] and the View
    // menu render identically. Both paths intentionally drive one pair of
    // builders: `workbenchMenuThemeData` themes the shell's own subtree
    // whether or not the host called this helper, and this helper reaches
    // the host's own menus, which that subtree never wraps.
    menuTheme: MenuThemeData(style: menuPanelStyle),
    menuButtonTheme: MenuButtonThemeData(
      style: workbenchMenuButtonStyle(chrome),
    ),
    // A host's own bare [MenuBar] strip. Flutter exposes no
    // `SubmenuButtonTheme`: a menu bar's top-level [SubmenuButton]s resolve
    // through [MenuButtonTheme], the same theme that carries popup-row
    // styling, so installing rows globally already lands `menu.*` on the
    // strip's buttons. Leaving the strip's own panel at Material's surface
    // would then be exactly the partial coverage the parity invariant
    // forbids (§spec:chrome-material-theming), so the chrome paints it from
    // the `menubar.*` family it belongs to. The shell's own strip goes one
    // better and overrides its buttons with a widget-level style, which a
    // host can do too; a theme alone cannot separate the two roles.
    menuBarTheme: MenuBarThemeData(style: workbenchMenuBarStyle(chrome)),
    // The separator a menu draws between groups. Flutter's menus take a
    // plain [Divider] as a child and offer no menu-scoped divider theme,
    // so the menu family's separator token can only be reached globally.
    // Left unset, every divider under the chrome — inside a menu or not —
    // resolves `outlineVariant`, a role the chrome overrides nothing of.
    // The shell's own popups already paint `menu.separatorBackground`
    // through `workbenchMenuThemeData`; this gives a host's menus the same
    // hairline (§spec:chrome-material-theming).
    dividerTheme: DividerThemeData(color: chrome.menuSeparatorBackground),
    // Host tooltips (§spec:hovers) take the hover the shell shows on its own
    // chrome: the `editorHoverWidget.*` fill, hairline and text at the
    // compact metrics, above the target, after the platform's
    // `workbench.hover.delay`. A [ThemeData] carries no surface treatment, so
    // the corners take the Modern UI radius, the treatment the layout
    // defaults to. Flutter's tooltip already shows the next tooltip without
    // its delay while one is open.
    tooltipTheme: TooltipThemeData(
      decoration: WorkbenchHoverBox.decorationFor(chrome, true),
      textStyle: WorkbenchHoverBox.textStyleFor(chrome),
      padding: WorkbenchLayoutConstants.hoverPadding,
      margin: EdgeInsets.zero,
      verticalOffset: 0,
      preferBelow: false,
      waitDuration: WorkbenchLayoutConstants.hoverDelayFor(base.platform),
    ),
    // Text input (§spec:chrome-material-theming): a stock [TextField] or
    // [TextFormField] reads as VS Code's input box — `input.*` fill,
    // placeholder and hairline, dense single-line height and no floating
    // label. [DropdownMenu] applies its own decoration theme below before
    // the field applies this one, and that theme sets every field this one
    // does, so the select trigger keeps the `dropdown.*` family.
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: chrome.inputBackground,
      // Flat: no Material hover or focus tint over the VS Code fill.
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
      isDense: true,
      floatingLabelBehavior: FloatingLabelBehavior.never,
      constraints: const BoxConstraints(
        minHeight: WorkbenchLayoutConstants.buttonHeight,
      ),
      contentPadding: WorkbenchLayoutConstants.inputBoxPadding,
      border: inputBorder,
      enabledBorder: inputBorder,
      disabledBorder: inputBorder,
      focusedBorder: inputFocusedBorder,
      hintStyle: inputPlaceholderStyle,
      // A label that never floats stands in the box as a placeholder.
      labelStyle: inputPlaceholderStyle,
    ),
    // Body text takes the chrome's `foreground`. A text field draws its text
    // in `bodyLarge`, which otherwise resolves a base `ThemeData` colour the
    // chrome leaves unset (§spec:chrome-material-theming).
    textTheme: base.textTheme.copyWith(
      bodyLarge: base.textTheme.bodyLarge?.copyWith(color: chrome.foreground),
    ),
    // Select (§spec:chrome-material-theming). The trigger is a text field:
    // its fill, hairline and height come from a decoration theme scoped to
    // [DropdownMenu] rather than from `ThemeData.inputDecorationTheme`,
    // which would repaint every text field in the host app with the select
    // family.
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: chrome.helperStyle.copyWith(color: chrome.dropdownForeground),
      // A disabled select dims its label the way a disabled segment does,
      // rather than reading `onSurface` — a role the chrome leaves unset.
      disabledColor: chrome.descriptionForeground,
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: chrome.dropdownBackground,
        // Flat: no Material hover or focus tint over the VS Code fill.
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        isDense: true,
        constraints: const BoxConstraints(
          minHeight: WorkbenchLayoutConstants.buttonHeight,
        ),
        contentPadding: WorkbenchLayoutConstants.selectBoxPadding,
        // The trailing chevron sits in Material's 48px icon slot, inside a
        // 4px pad [DropdownMenu] adds of its own — together taller than
        // every other chrome control, and the tallest thing in the field,
        // so it alone sets the trigger's height. Pin the slot to the
        // chrome's button box in both directions: the maximum is what
        // brings the trigger down to [WorkbenchLayoutConstants.buttonHeight],
        // and the chevron centres in it at its natural size.
        prefixIconConstraints: _dropdownIconSlot,
        suffixIconConstraints: _dropdownIconSlot,
        border: dropdownBorder,
        enabledBorder: dropdownBorder,
        focusedBorder: dropdownBorder,
        disabledBorder: dropdownBorder,
        hintStyle: chrome.helperStyle.copyWith(
          color: chrome.descriptionForeground,
        ),
        labelStyle: chrome.helperStyle.copyWith(
          color: chrome.dropdownForeground,
        ),
      ),
      // The open list. `dropdown.listBackground` registers null outside
      // high contrast and upstream paints the list with that token
      // defaulted to the trigger fill, so the token already resolves
      // through `dropdown.background` — the list never falls through to
      // Material's surface. Rows come from the [MenuButtonTheme] above, so
      // the select's list and a popup menu share one row height.
      menuStyle: menuPanelStyle.copyWith(
        backgroundColor: WidgetStatePropertyAll(chrome.dropdownListBackground),
        side: WidgetStatePropertyAll(BorderSide(color: chrome.dropdownBorder)),
      ),
    ),
  );
}

/// The icon slot a [DropdownMenu]'s leading and trailing glyphs sit in —
/// the chrome's button box rather than Material's 48px touch target.
const BoxConstraints _dropdownIconSlot = BoxConstraints(
  minWidth: WorkbenchLayoutConstants.buttonHeight,
  minHeight: WorkbenchLayoutConstants.buttonHeight,
  maxHeight: WorkbenchLayoutConstants.buttonHeight,
);
