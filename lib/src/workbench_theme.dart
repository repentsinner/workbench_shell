import 'package:flutter/foundation.dart';
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:material_ui/material_ui.dart';

import 'notifications/notification.dart';
import 'theming/token_theme.dart';
import 'theming/vscode_color_map.dart';

/// Color and typography tokens for workbench layout chrome and
/// content primitives.
///
/// Carries the tokens needed by the shell widgets (activity bar,
/// sidebar container, resizers, status bar container) plus the
/// content primitives ([WorkbenchViewPane], form controls, etc.)
/// that sidebars and panels compose.
///
/// Install as a [ThemeExtension] on the app's [ThemeData]. Shell
/// widgets and primitives access it via [WorkbenchThemeExtension.of].
class WorkbenchTheme extends ThemeExtension<WorkbenchTheme> {
  // ---- Theme type and contrast (§spec:high-contrast) ----

  /// The VS Code theme type the tokens resolved for. A theme built by
  /// [WorkbenchTheme.fromVscodeColorMap] carries its map's type; a hand-built
  /// theme that names none is high contrast when it sets
  /// [contrastActiveBorder], and dark or light by the tone of its editor
  /// background. Ask [VscodeThemeType.isDark] for brightness alone.
  VscodeThemeType get themeType =>
      _themeType ?? _inferThemeType(surfaceTone, contrastActiveBorder);
  final VscodeThemeType? _themeType;

  /// Extra border around every part, separating it from its neighbours.
  /// VS Code `contrastBorder`, registered null outside high contrast and
  /// #6FC3DF (dark) or #0F4A85 (light) in it. Chrome borders whose
  /// high-contrast default is `contrastBorder` resolve to this.
  final Color? contrastBorder;

  /// Extra outline around active and hovered elements. VS Code
  /// `contrastActiveBorder`, registered null outside high contrast and
  /// `focusBorder` in it. The chrome draws outlines instead of fills
  /// whenever this is set, whatever the theme type (§spec:high-contrast).
  final Color? contrastActiveBorder;

  /// Whether the chrome draws outlines instead of fills: true whenever
  /// [contrastActiveBorder] is set. Upstream's theming participants switch
  /// on that token rather than on the theme type (§spec:high-contrast), and
  /// a surface that drops a translucent treatment in high contrast reads
  /// this.
  bool get drawsContrastOutlines => contrastActiveBorder != null;

  // ---- Activity bar ----
  final Color activityBarBackground;

  /// Activity bar right-edge separator. Null in modern themes
  /// (Dark+, Light+) whose VS Code registry default is null —
  /// widgets shall skip painting the separator entirely rather than
  /// falling back to a neighboring border color. Dark Modern and
  /// similar themes set this explicitly. See SPEC
  /// §spec:vscode-theme-format (null and alpha token semantics).
  final Color? activityBarBorder;

  final Color activityBarForeground;
  final Color activityBarInactiveForeground;

  /// The base activity bar's left-edge indicator on the active item. VS Code
  /// `activityBar.activeBorder`, registered as `activityBar.foreground` in
  /// dark and light themes and `contrastBorder` in high contrast. Optional
  /// on the constructor, falling back to [activityBarForeground].
  final Color activityBarActiveBorder;

  /// Fill behind the selected activity bar icon. VS Code
  /// `modernActivityBarItem.activeBackground`, which defaults through
  /// `modernTab.activeBackground` to `list.inactiveSelectionBackground`.
  /// Under the Modern UI treatment the selected item is a filled rounded
  /// background rather than a left-edge border (§spec:modern-ui-surfaces).
  final Color activityBarItemActiveBackground;

  /// Selected activity bar icon colour. VS Code
  /// `modernActivityBarItem.activeForeground`, defaulting through
  /// `modernTab.activeForeground` to `list.inactiveSelectionForeground` and
  /// then `foreground`.
  final Color activityBarItemActiveForeground;

  /// Fill behind a hovered, unselected activity bar icon. VS Code
  /// `modernActivityBarItem.hoverBackground`, defaulting through
  /// `modernTab.hoverBackground` to `list.hoverBackground`.
  final Color activityBarItemHoverBackground;

  /// Hovered, unselected activity bar icon colour. VS Code
  /// `modernActivityBarItem.hoverForeground`, defaulting through
  /// `modernTab.hoverForeground` to `list.hoverForeground` and then
  /// `foreground`.
  final Color activityBarItemHoverForeground;

  // ---- Framed container surfaces ("cards") ----

  /// Fill of a framed workbench card. VS Code `surface.background`, whose
  /// registry default is `sideBar.background` in dark and high-contrast
  /// themes and `editor.background` in light ones. Carries the primary side
  /// bar under the Modern UI treatment; the secondary side bar and the bottom
  /// panel keep their own part backgrounds, as upstream's CSS overrides them
  /// back (§spec:modern-ui-surfaces).
  final Color surfaceBackground;

  /// Hairline around a framed workbench card. VS Code `surface.border`,
  /// registered as `foreground` at 15% composited over [surfaceBackground].
  /// Every card in the treatment — side bars, bottom panel, editor and
  /// activity bar rail — draws this one stroke; `editor.border` and
  /// `modernActivityBar.border` both resolve to it upstream.
  final Color surfaceBorder;

  /// Ground the cards float above — what shows through the gutters between
  /// them and around the cluster. VS Code `titleBar.activeBackground`, per
  /// `src/vs/workbench/browser/media/floatingPanels.css`:
  /// `.monaco-workbench.floating-panels { background-color:
  /// var(--modern-ui-shell-background, var(--vscode-titleBar-activeBackground)) }`
  /// (§spec:modern-ui-surfaces). Distinct from [editorBackground]: a theme may
  /// set the two shades apart, and then the gutters and the status bar read as
  /// one band only if the backdrop follows the title bar.
  final Color workbenchBackdrop;

  // ---- Sidebar ----
  final Color sideBarBackground;

  /// Sidebar right-edge separator. Null in modern themes whose VS
  /// Code registry default is null — see [activityBarBorder].
  final Color? sideBarBorder;

  final Color sideBarForeground;

  /// Section-header band fill for stacked view-pane headers. VS Code
  /// `sideBarSectionHeader.background`, whose registry default is #808080
  /// at 20% in dark and light themes. A hand-built theme may pass null to
  /// paint no band. See SPEC §spec:view-stack.
  final Color? sideBarSectionHeaderBackground;

  /// Section-header top rule for stacked view-pane headers. VS Code
  /// `sideBarSectionHeader.border`, which chains to `contrastBorder` — null
  /// unless the theme sets one, and the base header then paints no rule.
  /// The Modern UI header falls back to [surfaceBorder] instead. See SPEC
  /// §spec:view-stack.
  final Color? sideBarSectionHeaderBorder;

  /// Drop-overlay fill painted over the target half of a view pane while a
  /// pane header is dragged to reorder (§spec:view-stack). VS Code
  /// `sideBar.dropBackground`, which defaults to `editorGroup.dropBackground`
  /// — a translucent fill so the pane shows through. Non-null: the overlay
  /// always renders during a valid drag, so this resolves to the canonical
  /// translucent default when the theme omits the key.
  final Color sideBarDropBackground;

  // ---- Editor area ----
  final Color editorBackground;

  // ---- Panel ----
  final Color panelBackground;

  /// Panel top-edge separator. Defaults to translucent grey
  /// (`#80808059`) in every modern VS Code theme so the seam blends
  /// with the surface beneath. Nullable so a theme can suppress the
  /// panel border outright.
  final Color? panelBorder;

  /// Hairline separating the centered editor from its margins
  /// (§spec:editing-modes). VS Code `editorGroup.border` (`#444444` dark /
  /// `#E7E7E7` light) — the SplitView separator the centered layout paints down
  /// each inner margin edge. Nullable so a theme can suppress it.
  final Color? editorGroupBorder;

  final Color panelTitleActiveForeground;
  final Color panelTitleInactiveForeground;

  // ---- Status bar ----
  final Color statusBarBackground;
  final Color statusBarBorder;
  final Color statusBarForeground;

  /// Hovered status bar item fill. VS Code `statusBarItem.hoverBackground`,
  /// whose registry default is 12% white in dark themes and 12% black in
  /// light ones, so the tint reads over any status bar colour
  /// (§spec:hover-canon). Optional on the constructor, falling back to
  /// [toolbarHoverBackground], so a hand-built theme needs no new argument.
  final Color statusBarItemHoverBackground;

  // ---- Editor tab strip (§spec:editor-tab-rendering) ----
  /// Fill behind the editor tab strip — VS Code
  /// `editorGroupHeader.tabsBackground`.
  final Color editorGroupHeaderTabsBackground;

  /// Rule under the editor tab strip — VS Code `editorGroupHeader.border`,
  /// which `editorGroupView.ts` falls back to `contrastBorder`. Null outside
  /// high contrast unless the theme sets either key; the strip then draws no
  /// rule.
  final Color? editorGroupHeaderBorder;

  final Color tabActiveBackground;
  final Color tabInactiveBackground;
  final Color tabActiveForeground;
  final Color tabInactiveForeground;

  /// Divider on each editor tab's trailing edge — VS Code `tab.border`.
  final Color tabBorder;

  /// Rule between two adjacent inactive connected tabs — VS Code
  /// `tab.divider`, registered as `tab.border` (§spec:modern-ui-surfaces).
  /// Optional on the constructor, falling back to [tabBorder].
  final Color tabDivider;

  /// Fill behind a connected tab strip, under every tab but the active one —
  /// VS Code `editorGroupHeader.connectedTabsBackground`, registered as
  /// `editorGroupHeader.tabsBackground` and made opaque over
  /// `editor.background` (`connectedEditorTabs.ts`). The panel's strip and
  /// the editor's read the same colour (§spec:modern-ui-surfaces). Optional on
  /// the constructor, falling back to [editorGroupHeaderTabsBackground].
  final Color connectedTabStripBackground;

  /// Outline of an active connected tab, its shoulders and the strip
  /// separator — VS Code `modernPanel.border`, registered as
  /// `surface.border` (§spec:modern-ui-surfaces). The registry default means
  /// `connectedPaneTabs.css`'s further `panel.border` fallback never
  /// applies. Optional on the constructor, falling back to [surfaceBorder].
  final Color modernPanelBorder;

  /// Fill behind a hovered inactive connected editor tab.
  /// `connectedEditorTabs.css` mixes 6% of `foreground` into the strip
  /// colour rather than reading a theme key (§spec:editor-tab-rendering).
  /// Optional on the constructor, derived the same way from [foreground] and
  /// [connectedTabStripBackground].
  Color get connectedEditorTabHoverBackground =>
      _connectedEditorTabHoverBackground ??
      connectedTabHoverOver(connectedTabStripBackground, foreground);
  final Color? _connectedEditorTabHoverBackground;

  /// 1px rule across the top of the active editor tab — VS Code
  /// `tab.activeBorderTop`. Null when the theme omits the key, which the
  /// registry leaves unset outside high contrast; the tab then draws no rule.
  final Color? tabActiveBorderTop;

  /// 1px rule across the bottom of the active editor tab — VS Code
  /// `tab.activeBorder`. Null when the theme omits the key, like
  /// [tabActiveBorderTop].
  final Color? tabActiveBorder;

  /// The 2px bar marking where a dragged editor tab will land — VS Code
  /// `tab.dragAndDropBorder`, registered as `tab.activeForeground`
  /// (§spec:editor-tab-interaction).
  final Color tabDragAndDropBorder;

  /// The editor tab strip's scrollbar slider — VS Code
  /// `scrollbarSlider.background` (§spec:editor-tab-overflow). The package
  /// themes no other scrollbar.
  final Color scrollbarSliderBackground;

  /// The slider while the pointer is over it —
  /// `scrollbarSlider.hoverBackground`.
  final Color scrollbarSliderHoverBackground;

  /// The slider while dragged — `scrollbarSlider.activeBackground`.
  final Color scrollbarSliderActiveBackground;

  // ---- Input / dropdown / button ----
  final Color inputBackground;
  final Color inputForeground;
  final Color inputBorder;
  final Color inputPlaceholderForeground;

  /// Select trigger fill. VS Code `dropdown.background` (`#3C3C3C` dark /
  /// white light). Drives the §spec:chrome-material-theming
  /// `DropdownMenu` trigger, and the `menu.*` family's own fallbacks.
  final Color dropdownBackground;

  /// Select label. VS Code `dropdown.foreground`, whose registry default
  /// is `#F0F0F0` in dark themes and [foreground] in light ones.
  final Color dropdownForeground;

  /// Select hairline. VS Code `dropdown.border`, whose registry default
  /// chains to `dropdown.background` in dark themes and is `#CECECE` in
  /// light ones — so a dark theme that omits it draws a hairline the
  /// same colour as the fill, exactly as upstream does.
  final Color dropdownBorder;

  /// Open-list fill. VS Code `dropdown.listBackground`, registered null
  /// outside high contrast: upstream paints the list with
  /// `asCssValueWithDefault(selectListBackground, background)`, so this
  /// resolves through [dropdownBackground] rather than through a Material
  /// surface. A theme that sets the token gets the colour it asked for;
  /// one that omits it gets the trigger fill.
  final Color dropdownListBackground;

  final Color buttonBackground;
  final Color buttonForeground;
  final Color buttonHoverBackground;

  /// Secondary-button fill. VS Code `button.secondaryBackground`,
  /// falling back to [listHoverBackground] (a neutral surface) when the
  /// theme omits it. Drives the §spec:chrome-material-theming [FilledButton.tonal] tier.
  final Color buttonSecondaryBackground;

  /// Secondary-button label. VS Code `button.secondaryForeground`,
  /// falling back to [foreground] when the theme omits it.
  final Color buttonSecondaryForeground;

  /// Button border. VS Code `button.border`, falling back to transparent
  /// when the theme omits it. Modern themes (Dark Modern, Dark 2026) give
  /// the secondary button a transparent `button.secondaryBackground` and
  /// rely on this border to make it visible at rest; older themes omit it
  /// and the secondary button is visible via its solid fill. Applied to
  /// both §spec:chrome-material-theming filled tiers.
  final Color buttonBorder;

  /// Split-button pipe. VS Code `button.separator`, whose registry default
  /// is `button.foreground` at 40% opacity. Paints the 1px rule between a
  /// [WorkbenchSplitButton]'s halves (§spec:split-button) — a colour
  /// distinct from [buttonBorder], which strokes the control's outline.
  final Color buttonSeparator;

  /// Secondary-button hairline. VS Code `button.secondaryBorder`, whose
  /// registry default is [foreground] at 15% outside high contrast. The
  /// secondary tier strokes this rather than [buttonBorder]
  /// (`button.css`: `.monaco-text-button.secondary`).
  final Color buttonSecondaryBorder;

  /// Secondary-button hover fill. VS Code
  /// `button.secondaryHoverBackground`, whose registry default lightens
  /// `list.hoverBackground` by 20% — the secondary counterpart to
  /// [buttonHoverBackground].
  final Color buttonSecondaryHoverBackground;

  /// Active-toggle fill. VS Code `inputOption.activeBackground` (the
  /// find/search toggle "on" state), a subtle accent tint; falls back to
  /// [focusBorder] at 40% (dark) or 20% (light). Marks the selected segment of the
  /// §spec:chrome-material-theming jog `SegmentedButton`s — an *active* colour, distinct from the
  /// primary-action fill and from a dimmed-disabled segment.
  final Color inputOptionActiveBackground;

  /// Active-toggle border. VS Code `inputOption.activeBorder`, a solid
  /// accent whose registry default is #007ACC. The prominent "selected" signal
  /// on the active segment, paired with [inputOptionActiveBackground].
  final Color inputOptionActiveBorder;

  /// Active-toggle glyph. VS Code `inputOption.activeForeground`, whose
  /// registry default is white in dark themes and black in light ones.
  /// Paired with [inputOptionActiveBackground] and [inputOptionActiveBorder]
  /// on a selected `IconButton`, the toggle the chrome themes
  /// (§spec:chrome-material-theming). Optional on the constructor, falling
  /// back to [foreground], so a hand-built theme needs no new argument.
  final Color inputOptionActiveForeground;

  /// Hovered unchecked toggle fill. VS Code `inputOption.hoverBackground`,
  /// the hover of the toggle whose checked state [inputOptionActiveBackground]
  /// paints. Drives a hovered unselected `SegmentedButton` segment under the
  /// chrome (§spec:hover-canon). Optional on the constructor, falling back to
  /// [toolbarHoverBackground], so a hand-built theme needs no new argument.
  final Color inputOptionHoverBackground;

  // ---- Foreground / accent ----
  final Color foreground;
  final Color descriptionForeground;
  final Color accentForeground;

  /// Hovered link label. VS Code `textLink.activeForeground`, the colour a
  /// link shifts to under the pointer; [accentForeground] is its resting
  /// `textLink.foreground`. Drives a hovered `TextButton` under the chrome
  /// (§spec:hover-canon). Optional on the constructor, falling back to
  /// [accentForeground], so a hand-built theme needs no new argument.
  final Color textLinkActiveForeground;

  /// Icon-button glyph color. VS Code `icon.foreground` — near-full
  /// contrast, deliberately distinct from [foreground] (body text) and
  /// [descriptionForeground] (secondary text). Drives bare `IconButton`s
  /// composed under the chrome (§spec:chrome-material-theming).
  final Color iconForeground;

  /// Hovered toolbar-action fill. VS Code `toolbar.hoverBackground`, which
  /// the workbench paints behind a hovered action-bar icon. Drives the
  /// hover state of an `IconButton` composed under the chrome
  /// (§spec:chrome-material-theming). Optional on the constructor, falling
  /// back to [listHoverBackground], so a hand-built theme needs no new
  /// argument.
  final Color toolbarHoverBackground;

  /// Dashed outline around a hovered toolbar action. VS Code
  /// `toolbar.hoverOutline`, registered null outside high contrast and
  /// `contrastActiveBorder` in it; workbench `style.css` draws it 1px dashed
  /// just inside the action's box.
  final Color? toolbarHoverOutline;

  // ---- Semantic status ----
  final Color errorForeground;
  final Color warningForeground;
  final Color successForeground;
  final Color infoForeground;

  // ---- List hover / selection ----
  final Color listHoverBackground;
  final Color listActiveSelectionBackground;

  // ---- Focus ring ----
  final Color focusBorder;

  // ---- Sash (resizer drag handle) ----
  final Color sashHoverBorder;

  /// Fill of the three dots that mark a seam between two parts under the
  /// Modern UI treatment. VS Code `modernSash.gripForeground`, whose registry
  /// default is [foreground] at 40% outside high contrast; `sashHandles.css`
  /// paints the dots with the token as is (§spec:modern-ui-surfaces).
  final Color sashGripForeground;

  // ---- Menu bar (Windows/Linux in-window fallback strip) ----
  //
  // macOS renders the View menu through `PlatformMenuBar` which
  // binds to `NSMenu`, so these tokens only affect the Windows/Linux
  // Material `MenuBar` strip. Kept distinct from activity/side bar
  // tokens so future theming work (e.g. a custom title bar) can
  // redirect the menu strip without disturbing adjacent chrome.
  final Color menuBarBackground;
  final Color menuBarForeground;
  final Color menuBarHoverBackground;
  final Color menuBarBorder;

  // ---- Popup menu (§spec:chrome-material-theming) ----
  //
  // VS Code registers a seven-token `menu.*` family for the popup a
  // menu bar opens, distinct from the `menubar.*` strip above. The
  // shell's own popups — the View menu and the view-container title
  // overflow (§spec:view-container-title) — read these; the strip
  // keeps `menuBar*`. Registry defaults are source-verified against
  // `src/vs/platform/theme/common/colors/menuColors.ts`.

  /// Popup panel fill. VS Code `menu.background`, defaulting to
  /// `dropdown.background` ([dropdownBackground]).
  final Color menuBackground;

  /// Popup row label. VS Code `menu.foreground`, defaulting to
  /// `dropdown.foreground`.
  final Color menuForeground;

  /// Popup panel hairline. Upstream's `defaultMenuStyles` paints
  /// `menu.border`, falling back to `editorWidget.border` (the widget
  /// foreground at 20%). A hand-built theme may pass null to draw no
  /// hairline.
  final Color? menuBorder;

  /// Highlighted-row fill. Upstream's `defaultMenuStyles` paints the
  /// row in `list.hoverBackground` ([listHoverBackground]); the
  /// registered `menu.selectionBackground` key is read by nothing, so
  /// the theme factory ignores it.
  final Color menuSelectionBackground;

  /// Highlighted-row label. Upstream paints `list.hoverForeground`,
  /// which is null by default, so the row keeps [menuForeground].
  final Color menuSelectionForeground;

  /// Highlighted-row outline. VS Code `menu.selectionBorder`, null
  /// outside high contrast — the row then draws no outline.
  final Color? menuSelectionBorder;

  /// Popup separator rule. VS Code `menu.separatorBackground`,
  /// defaulting to `transparent(foreground, 0.2)`.
  final Color menuSeparatorBackground;

  // ---- Pre-mixed opacity variants (semantic color modifiers, §spec:theming) ----
  final Color focusBorderSubtle;
  final Color focusBorderMuted;
  final Color focusBorderProminent;
  final Color descriptionBadgeBackground;
  final Color descriptionDisabledBackground;
  final Color descriptionMuted;
  final Color descriptionSecondary;
  final Color errorBorderMuted;
  final Color warningBackgroundSubtle;
  final Color warningBorderMuted;
  final Color infoBackgroundSubtle;
  final Color infoBorderMuted;
  final Color successBackgroundSubtle;
  final Color successBorderMuted;
  final Color sideBarBackgroundSubtle;
  final Color sideBarBackgroundMuted;
  final Color editorBackgroundOverlay;

  // ---- Chrome font (§spec:chrome-typography-canon) ----
  //
  // Defaults to `null` so Flutter resolves the platform's default UI
  // sans (matching VS Code's `-apple-system` / `Segoe UI` / `system-ui`
  // rules in `src/vs/workbench/browser/media/style.css`). Hosts pass a
  // brand override (e.g. `'Inter'`) on
  // [WorkbenchTheme.fromVscodeColorMap]; the override flows through
  // every chrome semantic text style.
  final String? chromeFontFamily;

  // ---- Editor font (§spec:editor-derived-surfaces) ----
  //
  // Anchor for log-line and host numeric surfaces (DRO readouts,
  // tabular values). VS Code uses `editor.fontFamily` /
  // `editor.fontSize` for these surfaces and they default to a
  // per-platform monospace via `EDITOR_FONT_DEFAULTS` in
  // `src/vs/editor/common/config/fontInfo.ts`. Hosts override
  // [editorFontFamily] / [editorFontSize] on the factory; the
  // override flows through [editorStyle] to every editor-derived
  // token without per-call-site changes.
  final String editorFontFamily;
  final double editorFontSize;
  final TextStyle editorStyle;

  // ---- Tab strip chrome (consumed by WorkbenchTabbedPanel) ----
  final Color tabBarLabelColor;
  final Color tabBarUnselectedLabelColor;
  final Color tabBarIndicatorColor;
  final Color tabBarDividerColor;

  // ---- Badges (consumed by PanelTabBadge and any future shell badge
  // surface). VS Code's `badge.background` / `badge.foreground`
  // (#4D4D4D / white dark, #C4C4C4 / #333333 light) are a separate
  // accent from the panel-tab underline — same colour in some themes,
  // different in others (Light Modern uses a saturated blue badge
  // against a near-black underline).
  final Color badgeBackground;
  final Color badgeForeground;

  // ---- Content primitive tokens (legacy slots retained for
  // back-compat with widgets that read them; see §spec:chrome-typography-canon table for the
  // canonical replacements). ----
  final TextStyle bodyStyle;
  final TextStyle helperStyle;

  /// Content-primitive border color (form inputs, action button
  /// outlines). Derived from [panelBorder], so follows
  /// its nullability: null when a theme explicitly suppresses panel
  /// borders. Consumers shall skip drawing or fall back to
  /// [Colors.transparent] when null.
  final Color? borderColor;

  final Color focusBorderColor;

  // ---- Semantic text styles (§spec:chrome-typography-canon) ----
  final TextStyle sectionTitle;

  /// [sectionTitle] before the Modern UI treatment: VS Code's base
  /// `paneview.css` `.pane-header` at 11px bold, which that stylesheet also
  /// renders `text-transform: uppercase`. Registered rather than derived so a
  /// host overriding one tier does not silently move the other
  /// (§spec:modern-ui-surfaces).
  final TextStyle baseSectionTitle;
  final TextStyle labelText;
  final TextStyle bodyText;
  final TextStyle captionText;
  final TextStyle smallText;
  final TextStyle buttonTextStyle;
  final TextStyle statusText;

  /// Primary status-bar item text style.
  ///
  /// Matches the size/weight of [helperStyle] but paints in
  /// [statusBarForeground] so text reads against the status bar's
  /// theme-defined background (`#007ACC` blue by default). Use from
  /// every status-bar leaf that needs a foreground — defaulting to
  /// [helperStyle] is a legibility regression because that style
  /// resolves to `descriptionForeground` (grey on blue).
  final TextStyle statusBarTextStyle;

  final TextStyle valueText;
  final TextStyle sidebarOrPanelHeading;

  /// [sidebarOrPanelHeading] before the Modern UI treatment: base `part.css`
  /// `.title-label h2` at 11px regular, uppercased by its part
  /// (§spec:modern-ui-surfaces).
  final TextStyle baseSidebarOrPanelHeading;

  /// A panel tab's label under the treatment — the composite bar's
  /// `.action-label`. Registered apart from [sidebarOrPanelHeading] because
  /// `tabs.css` gives it its own tier (§spec:chrome-typography-canon).
  final TextStyle panelTabLabel;

  /// An editor tab's label — `editortabscontrol.css` sets the editor part's
  /// title row in 13px regular (§spec:chrome-typography-canon). Registered
  /// apart from [panelTabLabel], which shares the literal today, so a host
  /// overriding one strip does not silently restyle the other.
  final TextStyle editorTabLabel;

  /// Fill behind the active panel tab under the treatment — VS Code
  /// `modernTab.activeBackground` (§spec:modern-ui-surfaces).
  final Color panelTabActiveBackground;

  /// Label colour on the active panel tab — `modernTab.activeForeground`.
  final Color panelTabActiveForeground;

  /// Fill behind a hovered inactive panel tab — `modernTab.hoverBackground`.
  final Color panelTabHoverBackground;

  /// Label colour on a hovered inactive panel tab —
  /// `modernTab.hoverForeground`.
  final Color panelTabHoverForeground;

  // ---- Pill editor tabs under the treatment (§spec:editor-tab-rendering) ----
  //
  // Upstream's theme registry chains each `modernEditorTab.*` key to the
  // `modernTab.*` key the panel tabs read and then to the list colours
  // ([`theme.ts`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/common/theme.ts)),
  // and a theme file's `tab.*` colours never reach the pills.

  /// Fill behind the active editor pill — VS Code
  /// `modernEditorTab.activeBackground`.
  final Color modernEditorTabActiveBackground;

  /// Label colour on the active editor pill —
  /// `modernEditorTab.activeForeground`.
  final Color modernEditorTabActiveForeground;

  /// Label colour on an inactive editor pill. Not a registered key:
  /// [`tabs.css`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/contrib/modernUI/browser/media/tabs.css)
  /// mixes `foreground` 50% with transparent.
  final Color modernEditorTabInactiveForeground;

  /// Fill behind a hovered inactive editor pill —
  /// `modernEditorTab.hoverBackground`.
  final Color modernEditorTabHoverBackground;

  /// Label colour on a hovered inactive editor pill —
  /// `modernEditorTab.hoverForeground`.
  final Color modernEditorTabHoverForeground;

  /// Fill behind the active editor pill while hovered —
  /// `modernEditorTab.activeHoverBackground`, registered as
  /// `modernEditorTab.hoverBackground`.
  final Color modernEditorTabActiveHoverBackground;
  final TextStyle loglineMessage;

  // ---- Syntax token theme ----
  final TokenTheme tokenTheme;

  // ---- Notification center (§spec:notification-center) ----
  //
  // Severity icons and accents reuse [infoForeground],
  // [warningForeground], [errorForeground], and [successForeground]
  // — the existing semantic-status tokens. The fields below cover
  // the chrome that isn't already on the theme: card background,
  // close button colour, action-button styling, and progress bar
  // track / fill.
  //
  // VS Code surfaces these through the `notifications.*` colour
  // namespace; each token resolves upstream's registered chain from
  // `src/vs/workbench/common/theme.ts`.

  /// Card background. VS Code `notifications.background`, defaulting to
  /// `editorWidget.background`.
  final Color notificationBackground;

  /// Card outline. VS Code `notificationToast.border` (the center's
  /// `notificationCenter.border` shares its chain), defaulting to
  /// `widget.border`, which is null outside high contrast — transparent
  /// then, so the card draws no outline.
  final Color notificationBorder;

  /// Card foreground (message text). VS Code `notifications.foreground`,
  /// defaulting to `editorWidget.foreground`.
  final Color notificationForeground;

  /// Close-button glyph colour. Upstream's toolbar glyphs inherit the
  /// card's `notifications.foreground`, so this matches
  /// [notificationForeground].
  final Color notificationCloseForeground;

  /// Action-button background. Upstream paints notification buttons
  /// with `defaultButtonStyles`, so this is [buttonBackground].
  final Color notificationActionBackground;

  /// Action-button foreground: [buttonForeground].
  final Color notificationActionForeground;

  /// Action-button hover background: [buttonHoverBackground].
  final Color notificationActionHoverBackground;

  /// Progress bar track (background of the bar): `notifications.border`
  /// (which defaults to `notificationCenterHeader.background`) at 30%
  /// alpha, so the track reads as a recessed channel.
  final Color notificationProgressTrack;

  /// Progress bar fill. VS Code `progressBar.background`, whose
  /// registry default is #0E70C0.
  final Color notificationProgressFill;

  // ---- Domain color resolver input (§spec:hct-tonal-resolution) ----
  /// HCT tone (0–100) of the canonical chrome surface ([editorBackground]).
  ///
  /// A host's domain theme reads this to pick a tone from a tonal
  /// palette that contrasts the active chrome. Dark
  /// chrome (low tone) selects high palette tones; light chrome
  /// selects low palette tones. See SPEC §spec:hct-tonal-resolution.
  final double surfaceTone;

  const WorkbenchTheme({
    required this.activityBarBackground,
    required this.activityBarBorder,
    required this.activityBarForeground,
    required this.activityBarInactiveForeground,
    required this.activityBarItemActiveBackground,
    required this.activityBarItemActiveForeground,
    required this.activityBarItemHoverBackground,
    required this.activityBarItemHoverForeground,
    required this.surfaceBackground,
    required this.surfaceBorder,
    required this.workbenchBackdrop,
    required this.sideBarBackground,
    required this.sideBarBorder,
    required this.sideBarForeground,
    required this.sideBarSectionHeaderBackground,
    required this.sideBarSectionHeaderBorder,
    required this.sideBarDropBackground,
    required this.editorBackground,
    required this.panelBackground,
    required this.panelBorder,
    required this.editorGroupBorder,
    required this.panelTitleActiveForeground,
    required this.panelTitleInactiveForeground,
    required this.statusBarBackground,
    required this.statusBarBorder,
    required this.statusBarForeground,
    required this.editorGroupHeaderTabsBackground,
    required this.tabActiveBackground,
    required this.tabInactiveBackground,
    required this.tabActiveForeground,
    required this.tabInactiveForeground,
    required this.tabBorder,
    required this.tabActiveBorderTop,
    required this.tabActiveBorder,
    required this.tabDragAndDropBorder,
    required this.scrollbarSliderBackground,
    required this.scrollbarSliderHoverBackground,
    required this.scrollbarSliderActiveBackground,
    required this.inputBackground,
    required this.inputForeground,
    required this.inputBorder,
    required this.inputPlaceholderForeground,
    required this.dropdownBackground,
    required this.dropdownForeground,
    required this.dropdownBorder,
    required this.dropdownListBackground,
    required this.buttonBackground,
    required this.buttonForeground,
    required this.buttonHoverBackground,
    required this.buttonSecondaryBackground,
    required this.buttonSecondaryForeground,
    required this.buttonBorder,
    required this.buttonSeparator,
    required this.buttonSecondaryBorder,
    required this.buttonSecondaryHoverBackground,
    required this.inputOptionActiveBackground,
    required this.inputOptionActiveBorder,
    required this.foreground,
    required this.descriptionForeground,
    required this.accentForeground,
    required this.iconForeground,
    required this.errorForeground,
    required this.warningForeground,
    required this.successForeground,
    required this.infoForeground,
    required this.listHoverBackground,
    required this.listActiveSelectionBackground,
    required this.focusBorder,
    required this.sashHoverBorder,
    required this.sashGripForeground,
    required this.menuBarBackground,
    required this.menuBarForeground,
    required this.menuBarHoverBackground,
    required this.menuBarBorder,
    required this.menuBackground,
    required this.menuForeground,
    required this.menuBorder,
    required this.menuSelectionBackground,
    required this.menuSelectionForeground,
    required this.menuSelectionBorder,
    required this.menuSeparatorBackground,
    required this.focusBorderSubtle,
    required this.focusBorderMuted,
    required this.focusBorderProminent,
    required this.descriptionBadgeBackground,
    required this.descriptionDisabledBackground,
    required this.descriptionMuted,
    required this.descriptionSecondary,
    required this.errorBorderMuted,
    required this.warningBackgroundSubtle,
    required this.warningBorderMuted,
    required this.infoBackgroundSubtle,
    required this.infoBorderMuted,
    required this.successBackgroundSubtle,
    required this.successBorderMuted,
    required this.sideBarBackgroundSubtle,
    required this.sideBarBackgroundMuted,
    required this.editorBackgroundOverlay,
    required this.chromeFontFamily,
    required this.editorFontFamily,
    required this.editorFontSize,
    required this.editorStyle,
    required this.tabBarLabelColor,
    required this.tabBarUnselectedLabelColor,
    required this.tabBarIndicatorColor,
    required this.tabBarDividerColor,
    required this.badgeBackground,
    required this.badgeForeground,
    required this.bodyStyle,
    required this.helperStyle,
    required this.borderColor,
    required this.focusBorderColor,
    required this.sectionTitle,
    required this.baseSectionTitle,
    required this.labelText,
    required this.bodyText,
    required this.captionText,
    required this.smallText,
    required this.buttonTextStyle,
    required this.statusText,
    required this.statusBarTextStyle,
    required this.valueText,
    required this.sidebarOrPanelHeading,
    required this.baseSidebarOrPanelHeading,
    required this.panelTabLabel,
    required this.editorTabLabel,
    required this.panelTabActiveBackground,
    required this.panelTabActiveForeground,
    required this.panelTabHoverBackground,
    required this.panelTabHoverForeground,
    required this.modernEditorTabActiveBackground,
    required this.modernEditorTabActiveForeground,
    required this.modernEditorTabInactiveForeground,
    required this.modernEditorTabHoverBackground,
    required this.modernEditorTabHoverForeground,
    required this.modernEditorTabActiveHoverBackground,
    required this.loglineMessage,
    required this.tokenTheme,
    required this.notificationBackground,
    required this.notificationBorder,
    required this.notificationForeground,
    required this.notificationCloseForeground,
    required this.notificationActionBackground,
    required this.notificationActionForeground,
    required this.notificationActionHoverBackground,
    required this.notificationProgressTrack,
    required this.notificationProgressFill,
    required this.surfaceTone,
    Color? inputOptionActiveForeground,
    Color? toolbarHoverBackground,
    Color? statusBarItemHoverBackground,
    Color? textLinkActiveForeground,
    Color? inputOptionHoverBackground,
    Color? tabDivider,
    Color? connectedTabStripBackground,
    Color? modernPanelBorder,
    this._connectedEditorTabHoverBackground,
    this._themeType,
    this.contrastBorder,
    this.contrastActiveBorder,
    Color? activityBarActiveBorder,
    this.editorGroupHeaderBorder,
    this.toolbarHoverOutline,
  }) : activityBarActiveBorder =
           activityBarActiveBorder ?? activityBarForeground,
       tabDivider = tabDivider ?? tabBorder,
       connectedTabStripBackground =
           connectedTabStripBackground ?? editorGroupHeaderTabsBackground,
       modernPanelBorder =
           modernPanelBorder ?? surfaceBorder,
       inputOptionActiveForeground = inputOptionActiveForeground ?? foreground,
       toolbarHoverBackground = toolbarHoverBackground ?? listHoverBackground,
       statusBarItemHoverBackground =
           statusBarItemHoverBackground ??
           toolbarHoverBackground ??
           listHoverBackground,
       textLinkActiveForeground = textLinkActiveForeground ?? accentForeground,
       inputOptionHoverBackground =
           inputOptionHoverBackground ??
           toolbarHoverBackground ??
           listHoverBackground;

  /// Compute the HCT tone (0–100) for [color] using
  /// `package:material_color_utilities`.
  ///
  /// Used to derive [surfaceTone] from the chrome's primary
  /// background color. Exposed as a static so callers that build a
  /// [WorkbenchTheme] manually can
  /// reuse it without re-deriving the formula.
  static double hctToneFor(Color color) => Hct.fromInt(color.toARGB32()).tone;

  /// HCT tone at or above which a hand-built theme's editor background
  /// reads as light: the midpoint of the 0–100 tone scale.
  static const double _lightSurfaceToneFloor = 50;

  static VscodeThemeType _inferThemeType(
    double surfaceTone,
    Color? contrastActiveBorder,
  ) {
    final dark = surfaceTone < _lightSurfaceToneFloor;
    if (contrastActiveBorder != null) {
      return dark
          ? VscodeThemeType.highContrastDark
          : VscodeThemeType.highContrastLight;
    }
    return dark ? VscodeThemeType.dark : VscodeThemeType.light;
  }

  /// Share of `foreground` `connectedEditorTabs.css` mixes into the strip for
  /// a hovered inactive tab: `color-mix(in srgb, foreground 6%, strip)`.
  static const double _connectedTabHoverForegroundShare = 0.06;

  /// The connected strip's hover fill: [foreground] mixed into [strip] at
  /// upstream's 6% share (§spec:editor-tab-rendering).
  static Color connectedTabHoverOver(Color strip, Color foreground) =>
      Color.lerp(strip, foreground, _connectedTabHoverForegroundShare)!;

  /// Share of `foreground` in an inactive editor pill's label: `tabs.css`
  /// sets `color-mix(in srgb, var(--vscode-foreground) 50%, transparent)`.
  static const double _modernEditorTabInactiveForegroundShare = 0.5;

  /// Build a [WorkbenchTheme] from a parsed VS Code color theme.
  ///
  /// Resolves every chrome token with sensible fallbacks so themes
  /// that omit tokens still produce a valid workbench theme. Each fallback
  /// is VS Code's registry default for the map's [VscodeColorMap.themeType],
  /// so a high-contrast theme resolves high-contrast defaults
  /// (§spec:high-contrast).
  ///
  /// [chromeFontFamily] overrides the default platform UI sans used
  /// across chrome semantic text styles (sidebar headings, panel tab
  /// labels, status bar items, body text, buttons). Null delegates to
  /// Flutter's platform-default UI font, matching VS Code's
  /// `-apple-system` / `Segoe UI` / `system-ui` resolution rules
  /// (§spec:chrome-typography-canon).
  ///
  /// [editorFontFamily] overrides the per-platform monospace used by
  /// editor-derived surfaces ([editorStyle], [loglineMessage],
  /// [valueText]). Null resolves to VS Code's `EDITOR_FONT_DEFAULTS`
  /// primary family per host platform (§spec:editor-derived-surfaces).
  ///
  /// [editorFontSize] overrides the editor font size. Null resolves
  /// to VS Code's per-platform default (12 on macOS, 14 elsewhere).
  factory WorkbenchTheme.fromVscodeColorMap(
    VscodeColorMap map, {
    String? chromeFontFamily,
    String? editorFontFamily,
    double? editorFontSize,
  }) {
    // Every default resolves from the registry row for the map's theme type
    // — colorUtils.ts `ColorDefaults {dark, light, hcDark, hcLight}`, which
    // `resolveDefaultColor` indexes by `theme.type`. Values are sourced from
    // src/vs/workbench/common/theme.ts and
    // src/vs/platform/theme/common/colors/*.ts (§spec:high-contrast).
    final type = map.themeType;
    T pick<T>(T dark, T light, T hcDark, T hcLight) {
      switch (type) {
        case VscodeThemeType.dark:
          return dark;
        case VscodeThemeType.light:
          return light;
        case VscodeThemeType.highContrastDark:
          return hcDark;
        case VscodeThemeType.highContrastLight:
          return hcLight;
      }
    }

    const transparent = Color(0x00000000);
    const black = Color(0xFF000000);
    const white = Color(0xFFFFFFFF);
    // baseColors.ts: the high-contrast light accent several registry rows
    // share (contrastBorder, button.background, badge.background, ...).
    const hcLightBlue = Color(0xFF0F4A85);
    // theme.ts: the high-contrast light red of the active tab, panel title and
    // focused activity bar rules; baseColors.ts gives errorForeground the same.
    const hcLightRed = Color(0xFFB5200D);

    // VS Code `baseColors.ts` registers `foreground` dark #CCCCCC /
    // light #616161 / hcDark #FFFFFF / hcLight #292929.
    final fg = map.resolve(
      'foreground',
      pick(
        const Color(0xFFCCCCCC),
        const Color(0xFF616161),
        white,
        const Color(0xFF292929),
      ),
    );
    // VS Code `baseColors.ts`: light is the literal #717171, and every other
    // type takes `transparent(foreground, 0.7)`.
    final secondaryFg = map.resolve(
      'descriptionForeground',
      pick(
        fg.withValues(alpha: 0.7),
        const Color(0xFF717171),
        fg.withValues(alpha: 0.7),
        fg.withValues(alpha: 0.7),
      ),
    );
    // baseColors.ts registers focusBorder #007FD4 / #0090F1 / #F38518 /
    // #006BBD.
    final accentFg = map.resolve(
      'focusBorder',
      pick(
        const Color(0xFF007FD4),
        const Color(0xFF0090F1),
        const Color(0xFFF38518),
        const Color(0xFF006BBD),
      ),
    );
    // baseColors.ts: contrastBorder is null outside high contrast and
    // #6FC3DF / #0F4A85 in it; contrastActiveBorder is null outside high
    // contrast and focusBorder in it. A theme may set either in any type.
    final Color? contrastBorder =
        map['contrastBorder'] ??
        pick<Color?>(null, null, const Color(0xFF6FC3DF), hcLightBlue);
    final Color? contrastActiveBorder =
        map['contrastActiveBorder'] ??
        pick<Color?>(null, null, accentFg, accentFg);
    // The high-contrast branch of a non-null slot whose registry default is
    // contrastBorder or contrastActiveBorder. Both resolve in high contrast,
    // so the transparent stand-in is never painted there.
    final hcBorder = contrastBorder ?? transparent;
    final hcActiveBorder = contrastActiveBorder ?? transparent;
    // editorColors.ts: editor.foreground #BBBBBB / #333333 / white /
    // `foreground`. Several hcLight rows chain to it.
    final editorFg = map.resolve(
      'editor.foreground',
      pick(const Color(0xFFBBBBBB), const Color(0xFF333333), white, fg),
    );
    // theme.ts: #FFFFFF except hcLight, which takes editor.foreground.
    final statusBarFg = map.resolve(
      'statusBar.foreground',
      pick(white, white, white, editorFg),
    );
    // theme.ts: Color.fromHex('#808080').transparent(0.35) → 0x59808080 in
    // dark and light; contrastBorder in high contrast.
    final Color? panelBorder =
        map['panel.border'] ??
        pick<Color?>(
          const Color(0x59808080),
          const Color(0x59808080),
          contrastBorder,
          contrastBorder,
        );
    final tabBorder = map.resolve(
      'tab.border',
      pick(
        const Color(0xFF252526),
        const Color(0xFFF3F3F3),
        hcBorder,
        hcBorder,
      ),
    );
    // theme.ts registers null in high contrast; editorGroupView.ts then paints
    // the title container `transparent`.
    final editorGroupHeaderTabsBackground = map.resolve(
      'editorGroupHeader.tabsBackground',
      pick(
        const Color(0xFF252526),
        const Color(0xFFF3F3F3),
        transparent,
        transparent,
      ),
    );
    // VS Code editorGroup.border: #444444 / #E7E7E7 / contrastBorder.
    final Color? editorGroupBorder =
        map['editorGroup.border'] ??
        pick<Color?>(
          const Color(0xFF444444),
          const Color(0xFFE7E7E7),
          contrastBorder,
          contrastBorder,
        );
    final sideBarBg = map.resolve(
      'sideBar.background',
      pick(const Color(0xFF252526), const Color(0xFFF3F3F3), black, white),
    );
    final editorBg = map.resolve(
      'editor.background',
      pick(const Color(0xFF1E1E1E), white, black, white),
    );
    // Semantic status colours, from baseColors.ts (errorForeground),
    // editorColors.ts (editorWarning/editorInfo) and the testing
    // contribution's theme.ts (testing.iconPassed).
    final errorFg = map.resolve(
      'errorForeground',
      pick(
        const Color(0xFFF48771),
        const Color(0xFFA1260D),
        const Color(0xFFF48771),
        hcLightRed,
      ),
    );
    final warningFg = map.resolve(
      'editorWarning.foreground',
      pick(
        const Color(0xFFCCA700),
        const Color(0xFFBF8803),
        const Color(0xFFFFD370),
        const Color(0xFF895503),
      ),
    );
    final successFg = map.resolve(
      'testing.iconPassed',
      pick(
        const Color(0xFF73C991),
        const Color(0xFF73C991),
        const Color(0xFF73C991),
        const Color(0xFF007100),
      ),
    );
    final infoFg = map.resolve(
      'editorInfo.foreground',
      pick(
        const Color(0xFF59A4F9),
        const Color(0xFF0063D3),
        const Color(0xFF59A4F9),
        const Color(0xFF0063D3),
      ),
    );
    // Shared so [listHoverBackground] and the §spec:chrome-material-theming
    // [buttonSecondaryBackground] fallback resolve from one value
    // (VS Code: button.secondaryBackground defaults to list.hoverBackground).
    // listColors.ts keeps a 10% fill in high contrast.
    final listHoverBg = map.resolve(
      'list.hoverBackground',
      pick(
        const Color(0xFF2A2D2E),
        const Color(0xFFF0F0F0),
        white.withValues(alpha: 0.1),
        hcLightBlue.withValues(alpha: 0.1),
      ),
    );
    // Shared so the split-button pipe resolves through the label colour the
    // registry chains it to (inputColors.ts: button.separator defaults to
    // transparent(button.foreground, .4)).
    final buttonFg = map.resolve('button.foreground', white);
    // Shared by the button tier and the notification action buttons, which
    // upstream renders with `defaultButtonStyles`. inputColors.ts:
    // button.hoverBackground lightens button.background by 20% in dark
    // themes, darkens it by 20% in light ones, and keeps it in high contrast.
    final buttonBg = map.resolve(
      'button.background',
      pick(
        const Color(0xFF0E639C),
        const Color(0xFF007ACC),
        black,
        hcLightBlue,
      ),
    );
    final buttonHoverBg = map.resolve(
      'button.hoverBackground',
      pick(_lighten(buttonBg, 0.2), _darken(buttonBg, 0.2), buttonBg, buttonBg),
    );
    // editorColors.ts: editorWidget.foreground defaults to foreground, and
    // editorWidget.border to transparent(editorWidget.foreground, 0.2), or
    // contrastBorder in high contrast. notifications.* chain to the former;
    // the popup menu's border to the latter.
    final editorWidgetFg = map.resolve('editorWidget.foreground', fg);
    final Color? editorWidgetBorder =
        map['editorWidget.border'] ??
        pick<Color?>(
          editorWidgetFg.withValues(alpha: editorWidgetFg.a * 0.2),
          editorWidgetFg.withValues(alpha: editorWidgetFg.a * 0.2),
          contrastBorder,
          contrastBorder,
        );
    // Notification surfaces (theme.ts). notifications.background defaults
    // to editorWidget.background, notifications.border to
    // notificationCenterHeader.background, which lightens the background by
    // 30% (dark), darkens it by 5% (light), and keeps it in high contrast.
    final notificationBg = map.resolve(
      'notifications.background',
      map.resolve(
        'editorWidget.background',
        pick(
          const Color(0xFF252526),
          const Color(0xFFF3F3F3),
          const Color(0xFF0C141F),
          white,
        ),
      ),
    );
    final notificationFg = map.resolve(
      'notifications.foreground',
      editorWidgetFg,
    );
    final notificationsBorder = map.resolve(
      'notifications.border',
      map.resolve(
        'notificationCenterHeader.background',
        pick(
          _lighten(notificationBg, 0.3),
          _darken(notificationBg, 0.05),
          notificationBg,
          notificationBg,
        ),
      ),
    );
    // theme.ts: panelTitle.activeForeground is #E7E7E7 / #424242 / white /
    // editor.foreground; the inactive label is it at 60% (dark) or 75%
    // (light) and the same opaque colour in high contrast.
    final panelTitleActiveFg = map.resolve(
      'panelTitle.activeForeground',
      pick(const Color(0xFFE7E7E7), const Color(0xFF424242), white, editorFg),
    );
    final panelTitleInactiveFg = map.resolve(
      'panelTitle.inactiveForeground',
      pick(
        panelTitleActiveFg.withValues(alpha: panelTitleActiveFg.a * 0.6),
        panelTitleActiveFg.withValues(alpha: panelTitleActiveFg.a * 0.75),
        white,
        editorFg,
      ),
    );
    // editorColors.ts registers null in high contrast, where the toolbar
    // outlines a hovered action instead (toolbar.hoverOutline).
    final toolbarHoverBg = map.resolve(
      'toolbar.hoverBackground',
      pick(
        const Color(0x505A5D5E),
        const Color(0x50B8B8B8),
        transparent,
        transparent,
      ),
    );
    // Shared so the popup menu family resolves through the same values
    // VS Code's `menu.*` registry defaults name (menuColors.ts:
    // menu.background → dropdown.background, menu.foreground →
    // dropdown.foreground).
    final dropdownBg = map.resolve(
      'dropdown.background',
      pick(const Color(0xFF3C3C3C), white, black, white),
    );
    // inputColors.ts: dropdown.foreground is #F0F0F0 / `foreground` / white /
    // `foreground`. Shared with menu.foreground, whose registry default
    // chains here.
    final dropdownFg = map.resolve(
      'dropdown.foreground',
      pick(const Color(0xFFF0F0F0), fg, white, fg),
    );
    final menuFg = map.resolve('menu.foreground', dropdownFg);
    // Shared so tab.inactiveForeground resolves through the active label
    // colour the registry chains it to (theme.ts).
    final tabActiveFg = map.resolve(
      'tab.activeForeground',
      pick(white, const Color(0xFF333333), white, const Color(0xFF292929)),
    );
    // listColors.ts: null in high-contrast dark, which paints no fill.
    final listActiveSelectionBg = map.resolve(
      'list.activeSelectionBackground',
      pick(
        const Color(0xFF04395E),
        const Color(0xFF0060C0),
        transparent,
        hcLightBlue.withValues(alpha: 0.1),
      ),
    );

    // Framed container surfaces ("cards", §spec:modern-ui-surfaces). theme.ts
    // registers surface.background as editor.background in light themes and
    // sideBar.background in every other type, and surface.border as
    // `opaque(transparent(foreground, 0.15), surface.background)`, or
    // contrastBorder in high contrast.
    final surfaceBg = map.resolve(
      'surface.background',
      pick(sideBarBg, editorBg, sideBarBg, sideBarBg),
    );
    final opaqueSurfaceBorder = Color.alphaBlend(
      fg.withValues(alpha: fg.a * 0.15),
      surfaceBg,
    );
    final surfaceBorder = map.resolve(
      'surface.border',
      pick(opaqueSurfaceBorder, opaqueSurfaceBorder, hcBorder, hcBorder),
    );
    // The title bar's active fill. Two surfaces read it — the workbench
    // backdrop the cards float above (`floatingPanels.css`) and the
    // Windows/Linux menu bar strip — so it resolves once here rather than
    // twice below, where the two could drift apart.
    // Connected tabs (§spec:modern-ui-surfaces). connectedEditorTabs.ts
    // flattens the strip colour over editor.background, so a translucent
    // theme value still hides the card behind it.
    final connectedTabStrip = Color.alphaBlend(
      map.resolve(
        'editorGroupHeader.connectedTabsBackground',
        editorGroupHeaderTabsBackground,
      ),
      editorBg,
    );
    final titleBarActiveBg = map.resolve(
      'titleBar.activeBackground',
      pick(const Color(0xFF3C3C3C), const Color(0xFFDDDDDD), black, white),
    );
    // The `modernTab.*` family, falling back to the list colours. The panel
    // tabs read it directly, and the editor pills and the activity bar items
    // through their own `modernEditorTab.*` and `modernActivityBarItem.*`
    // keys, so every surface resolves one chain. A theme that styles only its
    // tabs still gets a coherent rail.
    final modernTabActiveBg = map.resolve(
      'modernTab.activeBackground',
      // listColors.ts: null in high-contrast dark, which paints no fill.
      map.resolve(
        'list.inactiveSelectionBackground',
        pick(
          const Color(0xFF37373D),
          const Color(0xFFE4E6F1),
          transparent,
          hcLightBlue.withValues(alpha: 0.1),
        ),
      ),
    );
    final modernTabActiveFg = map.resolve(
      'modernTab.activeForeground',
      map.resolve('list.inactiveSelectionForeground', fg),
    );
    final modernTabHoverBg = map.resolve(
      'modernTab.hoverBackground',
      map.resolve('list.hoverBackground', listHoverBg),
    );
    final modernTabHoverFg = map.resolve(
      'modernTab.hoverForeground',
      map.resolve('list.hoverForeground', fg),
    );
    final modernEditorTabHoverBg = map.resolve(
      'modernEditorTab.hoverBackground',
      modernTabHoverBg,
    );
    final textLinkDefault = pick(
      const Color(0xFF3794FF),
      const Color(0xFF006AB1),
      const Color(0xFF21A6FF),
      hcLightBlue,
    );
    // theme.ts: white, except hcLight, which takes editor.foreground.
    final activityBarFg = map.resolve(
      'activityBar.foreground',
      pick(white, white, white, editorFg),
    );
    // Chrome typography: chrome surfaces honour [chromeFontFamily]
    // (null → platform UI sans). The local helper carries the chrome
    // family so a single decision propagates across every chrome
    // token literal in the factory body.
    TextStyle t(double size, FontWeight weight, {Color? color}) => TextStyle(
      fontFamily: chromeFontFamily,
      color: color ?? fg,
      fontSize: size,
      fontWeight: weight,
    );

    // Editor typography: resolve [editorFontFamily] / [editorFontSize]
    // against VS Code's EDITOR_FONT_DEFAULTS table when the host
    // hasn't overridden either. Tokens whose role is editor-derived
    // monospace (loglineMessage, valueText) derive from [editorStyle]
    // via [TextStyle.copyWith] so the family resolution lives in one
    // place (§spec:editor-derived-surfaces).
    final resolvedEditorFamily =
        editorFontFamily ?? _platformEditorFontFamily();
    final resolvedEditorSize = editorFontSize ?? _platformEditorFontSize();
    final editorStyle = TextStyle(
      fontFamily: resolvedEditorFamily,
      color: fg,
      fontSize: resolvedEditorSize,
      fontWeight: FontWeight.w400,
    );

    return WorkbenchTheme(
      // Activity bar
      activityBarBackground: map.resolve(
        'activityBar.background',
        pick(const Color(0xFF333333), const Color(0xFF2C2C2C), black, white),
      ),
      // Null when the theme omits it outside high contrast — VS Code's
      // ACTIVITY_BAR_BORDER registry default is null in dark/light themes and
      // contrastBorder in high contrast. Widgets skip painting the separator
      // when null (see SPEC §spec:vscode-theme-format).
      activityBarBorder:
          map['activityBar.border'] ??
          pick<Color?>(null, null, contrastBorder, contrastBorder),
      activityBarForeground: activityBarFg,
      // VS Code: transparent(activityBar.foreground, 0.4) in dark and light;
      // white / editor.foreground in high contrast.
      activityBarInactiveForeground: map.resolve(
        'activityBar.inactiveForeground',
        pick(
          activityBarFg.withValues(alpha: 0.4),
          activityBarFg.withValues(alpha: 0.4),
          white,
          editorFg,
        ),
      ),
      // theme.ts: activityBar.foreground in dark and light, contrastBorder in
      // high contrast.
      activityBarActiveBorder: map.resolve(
        'activityBar.activeBorder',
        pick(activityBarFg, activityBarFg, hcBorder, hcBorder),
      ),
      // Filled rounded indicator behind the selected/hovered icon
      // (§spec:modern-ui-surfaces).
      activityBarItemActiveBackground: map.resolve(
        'modernActivityBarItem.activeBackground',
        modernTabActiveBg,
      ),
      activityBarItemActiveForeground: map.resolve(
        'modernActivityBarItem.activeForeground',
        modernTabActiveFg,
      ),
      activityBarItemHoverBackground: map.resolve(
        'modernActivityBarItem.hoverBackground',
        modernTabHoverBg,
      ),
      activityBarItemHoverForeground: map.resolve(
        'modernActivityBarItem.hoverForeground',
        modernTabHoverFg,
      ),
      // Filled rounded indicator behind the selected/hovered panel tab
      // (§spec:modern-ui-surfaces). `tabs.css` paints the composite bar's
      // `active-item-indicator` from the same `modernTab.*` family the rail
      // chains through, so the two surfaces cannot drift.
      panelTabActiveBackground: modernTabActiveBg,
      panelTabActiveForeground: modernTabActiveFg,
      panelTabHoverBackground: modernTabHoverBg,
      panelTabHoverForeground: modernTabHoverFg,
      // Pill editor tabs (§spec:editor-tab-rendering), from theme.ts.
      modernEditorTabActiveBackground: map.resolve(
        'modernEditorTab.activeBackground',
        modernTabActiveBg,
      ),
      modernEditorTabActiveForeground: map.resolve(
        'modernEditorTab.activeForeground',
        modernTabActiveFg,
      ),
      // tabs.css: color-mix(in srgb, foreground 50%, transparent), which keeps
      // the colour and scales its alpha by the mix share.
      modernEditorTabInactiveForeground: fg.withValues(
        alpha: fg.a * _modernEditorTabInactiveForegroundShare,
      ),
      modernEditorTabHoverBackground: modernEditorTabHoverBg,
      modernEditorTabHoverForeground: map.resolve(
        'modernEditorTab.hoverForeground',
        modernTabHoverFg,
      ),
      modernEditorTabActiveHoverBackground: map.resolve(
        'modernEditorTab.activeHoverBackground',
        modernEditorTabHoverBg,
      ),
      // Framed container surfaces
      surfaceBackground: surfaceBg,
      surfaceBorder: surfaceBorder,
      workbenchBackdrop: titleBarActiveBg,
      // Sidebar
      sideBarBackground: sideBarBg,
      // Null by the same registry semantics as activityBar.border.
      sideBarBorder:
          map['sideBar.border'] ??
          pick<Color?>(null, null, contrastBorder, contrastBorder),
      sideBarForeground: map.resolve('sideBar.foreground', fg),
      // Section-header band + rule for stacked view panes (§spec:view-stack).
      // theme.ts registers the band as #808080 at 20% in dark and light and
      // null in high contrast, and the rule as contrastBorder, which is null
      // outside high contrast unless the theme sets it.
      sideBarSectionHeaderBackground:
          map['sideBarSectionHeader.background'] ??
          pick<Color?>(
            const Color(0xFF808080).withValues(alpha: 0.2),
            const Color(0xFF808080).withValues(alpha: 0.2),
            null,
            null,
          ),
      sideBarSectionHeaderBorder:
          map['sideBarSectionHeader.border'] ?? contrastBorder,
      // Pane-reorder drop overlay (§spec:view-stack). VS Code defaults
      // sideBar.dropBackground to editorGroup.dropBackground, which theme.ts
      // registers as #53595D at 50% (dark), #2677CB at 18% (light), null
      // (hcDark) and #0F4A85 at 50% (hcLight).
      sideBarDropBackground:
          map['sideBar.dropBackground'] ??
          map['editorGroup.dropBackground'] ??
          pick(
            const Color(0xFF53595D).withValues(alpha: 0.5),
            const Color(0xFF2677CB).withValues(alpha: 0.18),
            transparent,
            hcLightBlue.withValues(alpha: 0.5),
          ),
      // Editor
      editorBackground: editorBg,
      // Panel
      panelBackground: map.resolve('panel.background', editorBg),
      panelBorder: panelBorder,
      editorGroupBorder: editorGroupBorder,
      panelTitleActiveForeground: panelTitleActiveFg,
      panelTitleInactiveForeground: panelTitleInactiveFg,
      // Status bar
      // theme.ts: #007ACC in dark and light, null in high contrast, where
      // the bar shows the workbench beneath it — the editor background.
      statusBarBackground: map.resolve(
        'statusBar.background',
        pick(
          const Color(0xFF007ACC),
          const Color(0xFF007ACC),
          editorBg,
          editorBg,
        ),
      ),
      // VS Code registry: null for dark/light, contrastBorder for HC.
      // Transparent fallback so the BorderSide draws but is invisible.
      statusBarBorder: map.resolve(
        'statusBar.border',
        pick(transparent, transparent, hcBorder, hcBorder),
      ),
      statusBarForeground: statusBarFg,
      statusBarItemHoverBackground: map.resolve(
        'statusBarItem.hoverBackground',
        pick(const Color(0x1FFFFFFF), const Color(0x1F000000), black, white),
      ),
      // Editor tab strip (§spec:editor-tab-rendering), from theme.ts.
      editorGroupHeaderTabsBackground: editorGroupHeaderTabsBackground,
      // editorGroupView.ts: `editorGroupHeader.border || contrastBorder`.
      editorGroupHeaderBorder:
          map['editorGroupHeader.border'] ?? contrastBorder,
      // Connected tabs (§spec:modern-ui-surfaces).
      connectedTabStripBackground: connectedTabStrip,
      connectedEditorTabHoverBackground: connectedTabHoverOver(
        connectedTabStrip,
        fg,
      ),
      modernPanelBorder: map.resolve('modernPanel.border', surfaceBorder),
      // VS Code: tab.activeBackground inherits from editor.background.
      tabActiveBackground: map.resolve('tab.activeBackground', editorBg),
      // theme.ts: null in high contrast, which paints no fill.
      tabInactiveBackground: map.resolve(
        'tab.inactiveBackground',
        pick(
          const Color(0xFF2D2D2D),
          const Color(0xFFECECEC),
          transparent,
          transparent,
        ),
      ),
      tabActiveForeground: tabActiveFg,
      // VS Code: transparent(tab.activeForeground, 0.5) dark / 0.7 light;
      // white / #292929 in high contrast.
      tabInactiveForeground: map.resolve(
        'tab.inactiveForeground',
        pick(
          tabActiveFg.withValues(alpha: 0.5),
          tabActiveFg.withValues(alpha: 0.7),
          white,
          const Color(0xFF292929),
        ),
      ),
      tabBorder: tabBorder,
      tabDivider: map.resolve('tab.divider', tabBorder),
      // Null by the registry except tab.activeBorderTop in high-contrast
      // light (#B5200D), so a theme that omits either key otherwise draws no
      // rule on the active tab.
      tabActiveBorderTop:
          map['tab.activeBorderTop'] ??
          pick<Color?>(null, null, null, hcLightRed),
      tabActiveBorder: map['tab.activeBorder'],
      // VS Code: tab.dragAndDropBorder inherits from tab.activeForeground
      // outside high contrast and contrastActiveBorder in it.
      tabDragAndDropBorder: map.resolve(
        'tab.dragAndDropBorder',
        pick(tabActiveFg, tabActiveFg, hcActiveBorder, hcActiveBorder),
      ),
      // Editor tab strip scrollbar (§spec:editor-tab-overflow), from
      // miscColors.ts.
      scrollbarSliderBackground: map.resolve(
        'scrollbarSlider.background',
        pick(
          const Color(0xFF797979).withValues(alpha: 0.4),
          const Color(0xFF646464).withValues(alpha: 0.4),
          hcBorder.withValues(alpha: hcBorder.a * 0.6),
          hcBorder.withValues(alpha: hcBorder.a * 0.4),
        ),
      ),
      scrollbarSliderHoverBackground: map.resolve(
        'scrollbarSlider.hoverBackground',
        pick(
          const Color(0xFF646464).withValues(alpha: 0.7),
          const Color(0xFF646464).withValues(alpha: 0.7),
          hcBorder.withValues(alpha: hcBorder.a * 0.8),
          hcBorder.withValues(alpha: hcBorder.a * 0.8),
        ),
      ),
      scrollbarSliderActiveBackground: map.resolve(
        'scrollbarSlider.activeBackground',
        pick(
          const Color(0xFFBFBFBF).withValues(alpha: 0.4),
          const Color(0xFF000000).withValues(alpha: 0.6),
          hcBorder,
          hcBorder,
        ),
      ),
      // Inputs / buttons
      inputBackground: map.resolve(
        'input.background',
        pick(const Color(0xFF3C3C3C), white, black, white),
      ),
      inputForeground: map.resolve('input.foreground', fg),
      // VS Code registry: null for dark/light, contrastBorder for HC.
      inputBorder: map.resolve(
        'input.border',
        pick(transparent, transparent, hcBorder, hcBorder),
      ),
      // inputColors.ts: transparent(foreground, 0.5) in dark and light, 0.7
      // in high contrast.
      inputPlaceholderForeground: map.resolve(
        'input.placeholderForeground',
        fg.withValues(alpha: fg.a * pick(0.5, 0.5, 0.7, 0.7)),
      ),
      // Select family (§spec:chrome-material-theming). inputColors.ts:
      // dropdown.border chains to dropdown.background in dark themes, is
      // #CECECE in light ones and contrastBorder in high contrast;
      // dropdown.listBackground registers null outside high contrast (black /
      // white in it) and selectBoxCustom.ts paints the open list
      // with `asCssValueWithDefault(selectListBackground, background)`, so
      // it resolves through the trigger fill rather than a Material
      // surface.
      dropdownBackground: dropdownBg,
      dropdownForeground: dropdownFg,
      dropdownBorder: map.resolve(
        'dropdown.border',
        pick(dropdownBg, const Color(0xFFCECECE), hcBorder, hcBorder),
      ),
      dropdownListBackground: map.resolve(
        'dropdown.listBackground',
        pick(dropdownBg, dropdownBg, black, white),
      ),
      buttonBackground: buttonBg,
      buttonForeground: buttonFg,
      buttonHoverBackground: buttonHoverBg,
      // §spec:chrome-material-theming secondary tier. VS Code registry:
      // secondaryBackground defaults to list.hoverBackground (null / white in
      // high contrast), secondaryForeground to foreground (white in hcDark).
      buttonSecondaryBackground: map.resolve(
        'button.secondaryBackground',
        pick(listHoverBg, listHoverBg, transparent, white),
      ),
      buttonSecondaryForeground: map.resolve(
        'button.secondaryForeground',
        pick(fg, fg, white, fg),
      ),
      // §spec:chrome-material-theming button border. inputColors.ts chains
      // button.border to contrastBorder, null unless the theme sets it;
      // transparent when absent, so the button draws no border.
      buttonBorder:
          map['button.border'] ?? contrastBorder ?? const Color(0x00000000),
      // §spec:split-button token family. inputColors.ts: button.separator
      // defaults to transparent(button.foreground, .4) and
      // button.secondaryBorder to transparent(foreground, 0.15), both
      // contrastBorder in high contrast; button.secondaryHoverBackground to
      // lighten(list.hoverBackground, 0.2), null in high contrast.
      buttonSeparator: map.resolve(
        'button.separator',
        pick(
          buttonFg.withValues(alpha: buttonFg.a * 0.4),
          buttonFg.withValues(alpha: buttonFg.a * 0.4),
          hcBorder,
          hcBorder,
        ),
      ),
      buttonSecondaryBorder: map.resolve(
        'button.secondaryBorder',
        pick(
          fg.withValues(alpha: fg.a * 0.15),
          fg.withValues(alpha: fg.a * 0.15),
          hcBorder,
          hcBorder,
        ),
      ),
      buttonSecondaryHoverBackground: map.resolve(
        'button.secondaryHoverBackground',
        pick(
          _lighten(listHoverBg, 0.2),
          _lighten(listHoverBg, 0.2),
          transparent,
          transparent,
        ),
      ),
      // §spec:chrome-material-theming active-toggle (SegmentedButton selected segment). VS Code's
      // find/search toggle "on" state: a subtle accent tint plus a solid
      // accent border. inputColors.ts: the tint is focusBorder at 40% (dark)
      // or 20% (light) and transparent in high contrast, and the border
      // #007ACC outside high contrast and contrastBorder in it.
      inputOptionActiveBackground: map.resolve(
        'inputOption.activeBackground',
        pick(
          accentFg.withValues(alpha: accentFg.a * 0.4),
          accentFg.withValues(alpha: accentFg.a * 0.2),
          transparent,
          transparent,
        ),
      ),
      inputOptionActiveBorder: map.resolve(
        'inputOption.activeBorder',
        pick(
          const Color(0xFF007ACC),
          const Color(0xFF007ACC),
          hcBorder,
          hcBorder,
        ),
      ),
      inputOptionActiveForeground: map.resolve(
        'inputOption.activeForeground',
        pick(white, black, fg, fg),
      ),
      inputOptionHoverBackground: map.resolve(
        'inputOption.hoverBackground',
        pick(
          const Color(0x805A5D5E),
          const Color(0x50B8B8B8),
          transparent,
          transparent,
        ),
      ),
      // Foregrounds / accent
      foreground: fg,
      descriptionForeground: secondaryFg,
      // baseColors.ts: textLink.foreground and textLink.activeForeground are
      // #3794FF / #006AB1 / #21A6FF / #0F4A85.
      accentForeground: map.resolve('textLink.foreground', textLinkDefault),
      textLinkActiveForeground: map.resolve(
        'textLink.activeForeground',
        textLinkDefault,
      ),
      iconForeground: map.resolve(
        'icon.foreground',
        pick(
          const Color(0xFFC5C5C5),
          const Color(0xFF424242),
          white,
          const Color(0xFF292929),
        ),
      ),
      toolbarHoverBackground: toolbarHoverBg,
      // Semantic status
      errorForeground: errorFg,
      warningForeground: warningFg,
      successForeground: successFg,
      infoForeground: infoFg,
      // List
      listHoverBackground: listHoverBg,
      listActiveSelectionBackground: listActiveSelectionBg,
      // Focus / sash
      focusBorder: accentFg,
      sashHoverBorder: map.resolve('sash.hoverBorder', accentFg),
      // theme.ts: transparent(foreground, 0.4) outside high contrast and
      // opaque foreground in it.
      sashGripForeground: map.resolve(
        'modernSash.gripForeground',
        pick(
          fg.withValues(alpha: fg.a * 0.4),
          fg.withValues(alpha: fg.a * 0.4),
          fg,
          fg,
        ),
      ),
      // Menu bar (Windows/Linux in-window strip).
      // VS Code stops at `titleBar.activeBackground` for the strip
      // itself; individual menu items read `menubar.*` and `menu.*`.
      menuBarBackground: titleBarActiveBg,
      menuBarForeground: map.resolve(
        'titleBar.activeForeground',
        pick(
          const Color(0xFFCCCCCC),
          const Color(0xFF333333),
          white,
          const Color(0xFF292929),
        ),
      ),
      // theme.ts: menubar.selectionBackground defaults to
      // toolbar.hoverBackground in dark and light themes and null in high
      // contrast.
      menuBarHoverBackground: map.resolve(
        'menubar.selectionBackground',
        pick(toolbarHoverBg, toolbarHoverBg, transparent, transparent),
      ),
      // theme.ts: titleBar.border is null outside high contrast, so the
      // strip draws no seam unless the theme sets one; contrastBorder in it.
      menuBarBorder: map.resolve(
        'titleBar.border',
        pick(transparent, transparent, hcBorder, hcBorder),
      ),
      // Popup menu (§spec:chrome-material-theming). The chains follow
      // `defaultMenuStyles` (defaultStyles.ts), which the menu bar and
      // context menus paint with: the panel border is
      // `menu.border ?? editorWidget.border`, and the highlighted row takes
      // list.hoverBackground / list.hoverForeground. The registered
      // menu.selectionBackground / menu.selectionForeground keys are read
      // by nothing upstream, so a theme that sets them changes nothing.
      // list.hoverForeground is null by default; the row then keeps its
      // label colour. menu.selectionBorder is null outside high contrast and
      // contrastActiveBorder in it; menu.separatorBackground is
      // contrastBorder in high contrast.
      menuBackground: map.resolve('menu.background', dropdownBg),
      menuForeground: menuFg,
      menuBorder: map['menu.border'] ?? editorWidgetBorder,
      menuSelectionBackground: listHoverBg,
      menuSelectionForeground: map.resolve('list.hoverForeground', menuFg),
      menuSelectionBorder:
          map['menu.selectionBorder'] ??
          pick<Color?>(null, null, contrastActiveBorder, contrastActiveBorder),
      menuSeparatorBackground: map.resolve(
        'menu.separatorBackground',
        pick(
          fg.withValues(alpha: 0.2),
          fg.withValues(alpha: 0.2),
          hcBorder,
          hcBorder,
        ),
      ),
      // Pre-mixed modifiers
      focusBorderSubtle: accentFg.withValues(alpha: 0.1),
      focusBorderMuted: accentFg.withValues(alpha: 0.3),
      focusBorderProminent: accentFg.withValues(alpha: 0.8),
      descriptionBadgeBackground: secondaryFg.withValues(alpha: 0.2),
      descriptionDisabledBackground: secondaryFg.withValues(alpha: 0.3),
      descriptionMuted: secondaryFg.withValues(alpha: 0.5),
      descriptionSecondary: secondaryFg.withValues(alpha: 0.7),
      errorBorderMuted: errorFg.withValues(alpha: 0.3),
      warningBackgroundSubtle: warningFg.withValues(alpha: 0.1),
      warningBorderMuted: warningFg.withValues(alpha: 0.3),
      infoBackgroundSubtle: infoFg.withValues(alpha: 0.1),
      infoBorderMuted: infoFg.withValues(alpha: 0.3),
      successBackgroundSubtle: successFg.withValues(alpha: 0.1),
      successBorderMuted: successFg.withValues(alpha: 0.3),
      sideBarBackgroundSubtle: sideBarBg.withValues(alpha: 0.3),
      sideBarBackgroundMuted: sideBarBg.withValues(alpha: 0.5),
      editorBackgroundOverlay: editorBg.withValues(alpha: 0.85),
      // Font / tab strip chrome
      chromeFontFamily: chromeFontFamily,
      editorFontFamily: resolvedEditorFamily,
      editorFontSize: resolvedEditorSize,
      editorStyle: editorStyle,
      tabBarLabelColor: panelTitleActiveFg,
      tabBarUnselectedLabelColor: panelTitleInactiveFg,
      // theme.ts: panelTitle.activeBorder is panelTitle.activeForeground in
      // dark and light, contrastBorder in hcDark and #B5200D in hcLight.
      tabBarIndicatorColor: map.resolve(
        'panelTitle.activeBorder',
        pick(panelTitleActiveFg, panelTitleActiveFg, hcBorder, hcLightRed),
      ),
      tabBarDividerColor: const Color(0x00000000),
      // Badge accent (panel-tab count). miscColors.ts registers
      // badge.background #4D4D4D / #C4C4C4 / black / #0F4A85 and
      // badge.foreground white / #333333 / white / white. The activity bar's
      // own activityBarBadge.* keys are a separate accent upstream and do not
      // feed this one.
      badgeBackground: map.resolve(
        'badge.background',
        pick(
          const Color(0xFF4D4D4D),
          const Color(0xFFC4C4C4),
          black,
          hcLightBlue,
        ),
      ),
      badgeForeground: map.resolve(
        'badge.foreground',
        pick(white, const Color(0xFF333333), white, white),
      ),
      // Legacy content-primitive tokens (kept for widgets that read
      // them; canonical replacements live in the §spec:chrome-typography-canon block below).
      bodyStyle: t(12, FontWeight.w400),
      borderColor: panelBorder,
      focusBorderColor: accentFg,
      // Chrome typography canon (§spec:chrome-typography-canon) — every literal is sourced
      // from VS Code's workbench CSS. See SPEC §spec:chrome-typography-canon table for the
      // upstream file and selector per token.
      //
      // sidebar / panel part title ("Explorer", "Settings") —
      // fontRamp.css `.part > .title > .title-label h2`, label1 semiBold.
      sidebarOrPanelHeading: t(12, FontWeight.w600),
      // The same title before the treatment — part.css `.title-label h2`,
      // uppercased by `.part > .title` (§spec:modern-ui-surfaces).
      baseSidebarOrPanelHeading: t(11, FontWeight.w400),
      // panel tab label — the composite bar's `.action-label`. `tabs.css`
      // gives it `fontSize.body1` regular, and it loads after `fontRamp.css`
      // at equal specificity, so it wins the label1 the ramp would otherwise
      // set (§spec:chrome-typography-canon).
      panelTabLabel: t(13, FontWeight.w400),
      // editor tab label — editortabscontrol.css sets the editor title row
      // in 13px regular (§spec:chrome-typography-canon).
      editorTabLabel: t(13, FontWeight.w400),
      // pane header / WorkbenchViewPane title — fontRamp.css
      // `.pane-header .title`, label1 semiBold.
      sectionTitle: t(12, FontWeight.w600),
      // The same header before the treatment — paneview.css `.pane-header`
      // (11 / bold), uppercased by its own `text-transform`.
      baseSectionTitle: t(11, FontWeight.w700),
      // workbench body content — part.css `.part > .content`.
      bodyText: t(13, FontWeight.w400),
      // settings label / form label — settingsEditor2.css
      // `.setting-item-category`.
      labelText: t(13, FontWeight.w600),
      // status bar item — statusbarpart.css. Same metrics as
      // [helperStyle]; paints in [statusBarForeground] so the text
      // reads against the blue status bar background.
      statusText: t(12, FontWeight.w400),
      statusBarTextStyle: t(12, FontWeight.w400, color: statusBarFg),
      // button (default) — button.css.
      buttonTextStyle: TextStyle(
        fontFamily: chromeFontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w400,
      ),
      // description / caption — inherits body, painted in
      // descriptionForeground (12 / w400).
      captionText: t(12, FontWeight.w400, color: secondaryFg),
      helperStyle: t(12, FontWeight.w400, color: secondaryFg),
      // badge tier — paneCompositePart.css `.badge .badge-content`
      // (10 / normal), which fontRamp.css keeps at label3 under the
      // treatment. Internal token the panel-tab badge pill paints in and
      // the host analogue for dense numeric indicators.
      smallText: t(10, FontWeight.w400, color: secondaryFg),
      // Editor-derived surfaces (§spec:editor-derived-surfaces) — DRO numerics and log lines
      // anchor on [editorStyle] so the host's editor-font override
      // flows through without per-call-site changes. DRO retains
      // w600 for tabular numeric emphasis; log lines stay at w400.
      valueText: editorStyle.copyWith(fontWeight: FontWeight.w600),
      loglineMessage: editorStyle,
      // Syntax token theme
      tokenTheme: map.resolvedTokenTheme,
      // Notification center (§spec:notification-center), from theme.ts.
      // The card outline is notificationToast.border (the center's
      // notificationCenter.border shares its chain), which defaults to
      // widget.border, null outside high contrast: no outline unless the
      // theme sets one. Both are contrastBorder in high contrast. The close
      // glyph inherits the card's
      // notifications.foreground, and the action buttons paint with
      // `defaultButtonStyles`.
      notificationBackground: notificationBg,
      notificationBorder:
          map['notificationToast.border'] ??
          pick(
            map['widget.border'] ?? transparent,
            map['widget.border'] ?? transparent,
            hcBorder,
            hcBorder,
          ),
      notificationForeground: notificationFg,
      notificationCloseForeground: notificationFg,
      notificationActionBackground: buttonBg,
      notificationActionForeground: buttonFg,
      notificationActionHoverBackground: buttonHoverBg,
      notificationProgressTrack: notificationsBorder.withValues(alpha: 0.3),
      // miscColors.ts: progressBar.background is #0E70C0 in dark and light
      // and contrastBorder in high contrast.
      notificationProgressFill: map.resolve(
        'progressBar.background',
        pick(
          const Color(0xFF0E70C0),
          const Color(0xFF0E70C0),
          hcBorder,
          hcBorder,
        ),
      ),
      // HCT tone of the canonical chrome surface (editor background).
      // A host's domain theme reads this to pick contrasting palette
      // tones — see SPEC §spec:hct-tonal-resolution.
      surfaceTone: hctToneFor(editorBg),
      themeType: type,
      contrastBorder: contrastBorder,
      contrastActiveBorder: contrastActiveBorder,
      // editorColors.ts: null outside high contrast, contrastActiveBorder in
      // it.
      toolbarHoverOutline:
          map['toolbar.hoverOutline'] ??
          pick<Color?>(null, null, contrastActiveBorder, contrastActiveBorder),
    );
  }

  @override
  WorkbenchTheme copyWith({
    Color? activityBarBackground,
    Color? activityBarBorder,
    Color? activityBarForeground,
    Color? activityBarInactiveForeground,
    Color? activityBarItemActiveBackground,
    Color? activityBarItemActiveForeground,
    Color? activityBarItemHoverBackground,
    Color? activityBarItemHoverForeground,
    Color? surfaceBackground,
    Color? surfaceBorder,
    Color? workbenchBackdrop,
    Color? sideBarBackground,
    Color? sideBarBorder,
    Color? sideBarForeground,
    Color? sideBarSectionHeaderBackground,
    Color? sideBarSectionHeaderBorder,
    Color? sideBarDropBackground,
    Color? editorBackground,
    Color? panelBackground,
    Color? panelBorder,
    Color? editorGroupBorder,
    Color? panelTitleActiveForeground,
    Color? panelTitleInactiveForeground,
    Color? statusBarBackground,
    Color? statusBarBorder,
    Color? statusBarForeground,
    Color? statusBarItemHoverBackground,
    Color? editorGroupHeaderTabsBackground,
    Color? tabActiveBackground,
    Color? tabInactiveBackground,
    Color? tabActiveForeground,
    Color? tabInactiveForeground,
    Color? tabBorder,
    Color? tabDivider,
    Color? connectedTabStripBackground,
    Color? modernPanelBorder,
    Color? connectedEditorTabHoverBackground,
    Color? tabActiveBorderTop,
    Color? tabActiveBorder,
    Color? tabDragAndDropBorder,
    Color? scrollbarSliderBackground,
    Color? scrollbarSliderHoverBackground,
    Color? scrollbarSliderActiveBackground,
    Color? inputBackground,
    Color? inputForeground,
    Color? inputBorder,
    Color? inputPlaceholderForeground,
    Color? dropdownBackground,
    Color? dropdownForeground,
    Color? dropdownBorder,
    Color? dropdownListBackground,
    Color? buttonBackground,
    Color? buttonForeground,
    Color? buttonHoverBackground,
    Color? buttonSecondaryBackground,
    Color? buttonSecondaryForeground,
    Color? buttonBorder,
    Color? buttonSeparator,
    Color? buttonSecondaryBorder,
    Color? buttonSecondaryHoverBackground,
    Color? inputOptionActiveBackground,
    Color? inputOptionActiveBorder,
    Color? inputOptionActiveForeground,
    Color? inputOptionHoverBackground,
    Color? foreground,
    Color? descriptionForeground,
    Color? accentForeground,
    Color? textLinkActiveForeground,
    Color? iconForeground,
    Color? toolbarHoverBackground,
    Color? errorForeground,
    Color? warningForeground,
    Color? successForeground,
    Color? infoForeground,
    Color? listHoverBackground,
    Color? listActiveSelectionBackground,
    Color? focusBorder,
    Color? sashHoverBorder,
    Color? sashGripForeground,
    Color? menuBarBackground,
    Color? menuBarForeground,
    Color? menuBarHoverBackground,
    Color? menuBarBorder,
    Color? menuBackground,
    Color? menuForeground,
    Color? menuBorder,
    Color? menuSelectionBackground,
    Color? menuSelectionForeground,
    Color? menuSelectionBorder,
    Color? menuSeparatorBackground,
    Color? focusBorderSubtle,
    Color? focusBorderMuted,
    Color? focusBorderProminent,
    Color? descriptionBadgeBackground,
    Color? descriptionDisabledBackground,
    Color? descriptionMuted,
    Color? descriptionSecondary,
    Color? errorBorderMuted,
    Color? warningBackgroundSubtle,
    Color? warningBorderMuted,
    Color? infoBackgroundSubtle,
    Color? infoBorderMuted,
    Color? successBackgroundSubtle,
    Color? successBorderMuted,
    Color? sideBarBackgroundSubtle,
    Color? sideBarBackgroundMuted,
    Color? editorBackgroundOverlay,
    String? chromeFontFamily,
    String? editorFontFamily,
    double? editorFontSize,
    TextStyle? editorStyle,
    Color? tabBarLabelColor,
    Color? tabBarUnselectedLabelColor,
    Color? tabBarIndicatorColor,
    Color? tabBarDividerColor,
    Color? badgeBackground,
    Color? badgeForeground,
    TextStyle? bodyStyle,
    TextStyle? helperStyle,
    Color? borderColor,
    Color? focusBorderColor,
    TextStyle? sectionTitle,
    TextStyle? baseSectionTitle,
    TextStyle? labelText,
    TextStyle? bodyText,
    TextStyle? captionText,
    TextStyle? smallText,
    TextStyle? buttonTextStyle,
    TextStyle? statusText,
    TextStyle? statusBarTextStyle,
    TextStyle? valueText,
    TextStyle? sidebarOrPanelHeading,
    TextStyle? panelTabLabel,
    TextStyle? editorTabLabel,
    Color? panelTabActiveBackground,
    Color? panelTabActiveForeground,
    Color? panelTabHoverBackground,
    Color? panelTabHoverForeground,
    Color? modernEditorTabActiveBackground,
    Color? modernEditorTabActiveForeground,
    Color? modernEditorTabInactiveForeground,
    Color? modernEditorTabHoverBackground,
    Color? modernEditorTabHoverForeground,
    Color? modernEditorTabActiveHoverBackground,
    TextStyle? baseSidebarOrPanelHeading,
    TextStyle? loglineMessage,
    TokenTheme? tokenTheme,
    Color? notificationBackground,
    Color? notificationBorder,
    Color? notificationForeground,
    Color? notificationCloseForeground,
    Color? notificationActionBackground,
    Color? notificationActionForeground,
    Color? notificationActionHoverBackground,
    Color? notificationProgressTrack,
    Color? notificationProgressFill,
    double? surfaceTone,
    VscodeThemeType? themeType,
    Color? contrastBorder,
    Color? contrastActiveBorder,
    Color? activityBarActiveBorder,
    Color? editorGroupHeaderBorder,
    Color? toolbarHoverOutline,
  }) {
    return WorkbenchTheme(
      activityBarBackground:
          activityBarBackground ?? this.activityBarBackground,
      activityBarBorder: activityBarBorder ?? this.activityBarBorder,
      activityBarForeground:
          activityBarForeground ?? this.activityBarForeground,
      activityBarInactiveForeground:
          activityBarInactiveForeground ?? this.activityBarInactiveForeground,
      activityBarItemActiveBackground:
          activityBarItemActiveBackground ??
          this.activityBarItemActiveBackground,
      activityBarItemActiveForeground:
          activityBarItemActiveForeground ??
          this.activityBarItemActiveForeground,
      activityBarItemHoverBackground:
          activityBarItemHoverBackground ?? this.activityBarItemHoverBackground,
      activityBarItemHoverForeground:
          activityBarItemHoverForeground ?? this.activityBarItemHoverForeground,
      surfaceBackground: surfaceBackground ?? this.surfaceBackground,
      surfaceBorder: surfaceBorder ?? this.surfaceBorder,
      workbenchBackdrop: workbenchBackdrop ?? this.workbenchBackdrop,
      sideBarBackground: sideBarBackground ?? this.sideBarBackground,
      sideBarBorder: sideBarBorder ?? this.sideBarBorder,
      sideBarForeground: sideBarForeground ?? this.sideBarForeground,
      sideBarSectionHeaderBackground:
          sideBarSectionHeaderBackground ?? this.sideBarSectionHeaderBackground,
      sideBarDropBackground:
          sideBarDropBackground ?? this.sideBarDropBackground,
      sideBarSectionHeaderBorder:
          sideBarSectionHeaderBorder ?? this.sideBarSectionHeaderBorder,
      editorBackground: editorBackground ?? this.editorBackground,
      panelBackground: panelBackground ?? this.panelBackground,
      panelBorder: panelBorder ?? this.panelBorder,
      editorGroupBorder: editorGroupBorder ?? this.editorGroupBorder,
      panelTitleActiveForeground:
          panelTitleActiveForeground ?? this.panelTitleActiveForeground,
      panelTitleInactiveForeground:
          panelTitleInactiveForeground ?? this.panelTitleInactiveForeground,
      statusBarBackground: statusBarBackground ?? this.statusBarBackground,
      statusBarBorder: statusBarBorder ?? this.statusBarBorder,
      statusBarForeground: statusBarForeground ?? this.statusBarForeground,
      statusBarItemHoverBackground:
          statusBarItemHoverBackground ?? this.statusBarItemHoverBackground,
      editorGroupHeaderTabsBackground:
          editorGroupHeaderTabsBackground ??
          this.editorGroupHeaderTabsBackground,
      tabActiveBackground: tabActiveBackground ?? this.tabActiveBackground,
      tabInactiveBackground:
          tabInactiveBackground ?? this.tabInactiveBackground,
      tabActiveForeground: tabActiveForeground ?? this.tabActiveForeground,
      tabInactiveForeground:
          tabInactiveForeground ?? this.tabInactiveForeground,
      tabBorder: tabBorder ?? this.tabBorder,
      tabDivider: tabDivider ?? this.tabDivider,
      connectedTabStripBackground:
          connectedTabStripBackground ?? this.connectedTabStripBackground,
      modernPanelBorder: modernPanelBorder ?? this.modernPanelBorder,
      connectedEditorTabHoverBackground:
          connectedEditorTabHoverBackground ??
          this.connectedEditorTabHoverBackground,
      tabActiveBorderTop: tabActiveBorderTop ?? this.tabActiveBorderTop,
      tabActiveBorder: tabActiveBorder ?? this.tabActiveBorder,
      tabDragAndDropBorder: tabDragAndDropBorder ?? this.tabDragAndDropBorder,
      scrollbarSliderBackground:
          scrollbarSliderBackground ?? this.scrollbarSliderBackground,
      scrollbarSliderHoverBackground:
          scrollbarSliderHoverBackground ?? this.scrollbarSliderHoverBackground,
      scrollbarSliderActiveBackground:
          scrollbarSliderActiveBackground ??
          this.scrollbarSliderActiveBackground,
      inputBackground: inputBackground ?? this.inputBackground,
      inputForeground: inputForeground ?? this.inputForeground,
      inputBorder: inputBorder ?? this.inputBorder,
      inputPlaceholderForeground:
          inputPlaceholderForeground ?? this.inputPlaceholderForeground,
      dropdownBackground: dropdownBackground ?? this.dropdownBackground,
      dropdownForeground: dropdownForeground ?? this.dropdownForeground,
      dropdownBorder: dropdownBorder ?? this.dropdownBorder,
      dropdownListBackground:
          dropdownListBackground ?? this.dropdownListBackground,
      buttonBackground: buttonBackground ?? this.buttonBackground,
      buttonForeground: buttonForeground ?? this.buttonForeground,
      buttonHoverBackground:
          buttonHoverBackground ?? this.buttonHoverBackground,
      buttonSecondaryBackground:
          buttonSecondaryBackground ?? this.buttonSecondaryBackground,
      buttonSecondaryForeground:
          buttonSecondaryForeground ?? this.buttonSecondaryForeground,
      buttonBorder: buttonBorder ?? this.buttonBorder,
      buttonSeparator: buttonSeparator ?? this.buttonSeparator,
      buttonSecondaryBorder:
          buttonSecondaryBorder ?? this.buttonSecondaryBorder,
      buttonSecondaryHoverBackground:
          buttonSecondaryHoverBackground ?? this.buttonSecondaryHoverBackground,
      inputOptionActiveBackground:
          inputOptionActiveBackground ?? this.inputOptionActiveBackground,
      inputOptionActiveBorder:
          inputOptionActiveBorder ?? this.inputOptionActiveBorder,
      inputOptionActiveForeground:
          inputOptionActiveForeground ?? this.inputOptionActiveForeground,
      inputOptionHoverBackground:
          inputOptionHoverBackground ?? this.inputOptionHoverBackground,
      foreground: foreground ?? this.foreground,
      descriptionForeground:
          descriptionForeground ?? this.descriptionForeground,
      accentForeground: accentForeground ?? this.accentForeground,
      textLinkActiveForeground:
          textLinkActiveForeground ?? this.textLinkActiveForeground,
      iconForeground: iconForeground ?? this.iconForeground,
      toolbarHoverBackground:
          toolbarHoverBackground ?? this.toolbarHoverBackground,
      errorForeground: errorForeground ?? this.errorForeground,
      warningForeground: warningForeground ?? this.warningForeground,
      successForeground: successForeground ?? this.successForeground,
      infoForeground: infoForeground ?? this.infoForeground,
      listHoverBackground: listHoverBackground ?? this.listHoverBackground,
      listActiveSelectionBackground:
          listActiveSelectionBackground ?? this.listActiveSelectionBackground,
      focusBorder: focusBorder ?? this.focusBorder,
      sashHoverBorder: sashHoverBorder ?? this.sashHoverBorder,
      sashGripForeground: sashGripForeground ?? this.sashGripForeground,
      menuBarBackground: menuBarBackground ?? this.menuBarBackground,
      menuBarForeground: menuBarForeground ?? this.menuBarForeground,
      menuBarHoverBackground:
          menuBarHoverBackground ?? this.menuBarHoverBackground,
      menuBarBorder: menuBarBorder ?? this.menuBarBorder,
      menuBackground: menuBackground ?? this.menuBackground,
      menuForeground: menuForeground ?? this.menuForeground,
      menuBorder: menuBorder ?? this.menuBorder,
      menuSelectionBackground:
          menuSelectionBackground ?? this.menuSelectionBackground,
      menuSelectionForeground:
          menuSelectionForeground ?? this.menuSelectionForeground,
      menuSelectionBorder: menuSelectionBorder ?? this.menuSelectionBorder,
      menuSeparatorBackground:
          menuSeparatorBackground ?? this.menuSeparatorBackground,
      focusBorderSubtle: focusBorderSubtle ?? this.focusBorderSubtle,
      focusBorderMuted: focusBorderMuted ?? this.focusBorderMuted,
      focusBorderProminent: focusBorderProminent ?? this.focusBorderProminent,
      descriptionBadgeBackground:
          descriptionBadgeBackground ?? this.descriptionBadgeBackground,
      descriptionDisabledBackground:
          descriptionDisabledBackground ?? this.descriptionDisabledBackground,
      descriptionMuted: descriptionMuted ?? this.descriptionMuted,
      descriptionSecondary: descriptionSecondary ?? this.descriptionSecondary,
      errorBorderMuted: errorBorderMuted ?? this.errorBorderMuted,
      warningBackgroundSubtle:
          warningBackgroundSubtle ?? this.warningBackgroundSubtle,
      warningBorderMuted: warningBorderMuted ?? this.warningBorderMuted,
      infoBackgroundSubtle: infoBackgroundSubtle ?? this.infoBackgroundSubtle,
      infoBorderMuted: infoBorderMuted ?? this.infoBorderMuted,
      successBackgroundSubtle:
          successBackgroundSubtle ?? this.successBackgroundSubtle,
      successBorderMuted: successBorderMuted ?? this.successBorderMuted,
      sideBarBackgroundSubtle:
          sideBarBackgroundSubtle ?? this.sideBarBackgroundSubtle,
      sideBarBackgroundMuted:
          sideBarBackgroundMuted ?? this.sideBarBackgroundMuted,
      editorBackgroundOverlay:
          editorBackgroundOverlay ?? this.editorBackgroundOverlay,
      chromeFontFamily: chromeFontFamily ?? this.chromeFontFamily,
      editorFontFamily: editorFontFamily ?? this.editorFontFamily,
      editorFontSize: editorFontSize ?? this.editorFontSize,
      editorStyle: editorStyle ?? this.editorStyle,
      tabBarLabelColor: tabBarLabelColor ?? this.tabBarLabelColor,
      tabBarUnselectedLabelColor:
          tabBarUnselectedLabelColor ?? this.tabBarUnselectedLabelColor,
      tabBarIndicatorColor: tabBarIndicatorColor ?? this.tabBarIndicatorColor,
      tabBarDividerColor: tabBarDividerColor ?? this.tabBarDividerColor,
      badgeBackground: badgeBackground ?? this.badgeBackground,
      badgeForeground: badgeForeground ?? this.badgeForeground,
      bodyStyle: bodyStyle ?? this.bodyStyle,
      helperStyle: helperStyle ?? this.helperStyle,
      borderColor: borderColor ?? this.borderColor,
      focusBorderColor: focusBorderColor ?? this.focusBorderColor,
      sectionTitle: sectionTitle ?? this.sectionTitle,
      baseSectionTitle: baseSectionTitle ?? this.baseSectionTitle,
      labelText: labelText ?? this.labelText,
      bodyText: bodyText ?? this.bodyText,
      captionText: captionText ?? this.captionText,
      smallText: smallText ?? this.smallText,
      buttonTextStyle: buttonTextStyle ?? this.buttonTextStyle,
      statusText: statusText ?? this.statusText,
      statusBarTextStyle: statusBarTextStyle ?? this.statusBarTextStyle,
      valueText: valueText ?? this.valueText,
      sidebarOrPanelHeading:
          sidebarOrPanelHeading ?? this.sidebarOrPanelHeading,
      panelTabLabel: panelTabLabel ?? this.panelTabLabel,
      editorTabLabel: editorTabLabel ?? this.editorTabLabel,
      panelTabActiveBackground:
          panelTabActiveBackground ?? this.panelTabActiveBackground,
      panelTabActiveForeground:
          panelTabActiveForeground ?? this.panelTabActiveForeground,
      panelTabHoverBackground:
          panelTabHoverBackground ?? this.panelTabHoverBackground,
      panelTabHoverForeground:
          panelTabHoverForeground ?? this.panelTabHoverForeground,
      modernEditorTabActiveBackground:
          modernEditorTabActiveBackground ??
          this.modernEditorTabActiveBackground,
      modernEditorTabActiveForeground:
          modernEditorTabActiveForeground ??
          this.modernEditorTabActiveForeground,
      modernEditorTabInactiveForeground:
          modernEditorTabInactiveForeground ??
          this.modernEditorTabInactiveForeground,
      modernEditorTabHoverBackground:
          modernEditorTabHoverBackground ?? this.modernEditorTabHoverBackground,
      modernEditorTabHoverForeground:
          modernEditorTabHoverForeground ?? this.modernEditorTabHoverForeground,
      modernEditorTabActiveHoverBackground:
          modernEditorTabActiveHoverBackground ??
          this.modernEditorTabActiveHoverBackground,
      baseSidebarOrPanelHeading:
          baseSidebarOrPanelHeading ?? this.baseSidebarOrPanelHeading,
      loglineMessage: loglineMessage ?? this.loglineMessage,
      tokenTheme: tokenTheme ?? this.tokenTheme,
      notificationBackground:
          notificationBackground ?? this.notificationBackground,
      notificationBorder: notificationBorder ?? this.notificationBorder,
      notificationForeground:
          notificationForeground ?? this.notificationForeground,
      notificationCloseForeground:
          notificationCloseForeground ?? this.notificationCloseForeground,
      notificationActionBackground:
          notificationActionBackground ?? this.notificationActionBackground,
      notificationActionForeground:
          notificationActionForeground ?? this.notificationActionForeground,
      notificationActionHoverBackground:
          notificationActionHoverBackground ??
          this.notificationActionHoverBackground,
      notificationProgressTrack:
          notificationProgressTrack ?? this.notificationProgressTrack,
      notificationProgressFill:
          notificationProgressFill ?? this.notificationProgressFill,
      surfaceTone: surfaceTone ?? this.surfaceTone,
      themeType: themeType ?? this.themeType,
      contrastBorder: contrastBorder ?? this.contrastBorder,
      contrastActiveBorder: contrastActiveBorder ?? this.contrastActiveBorder,
      activityBarActiveBorder:
          activityBarActiveBorder ?? this.activityBarActiveBorder,
      editorGroupHeaderBorder:
          editorGroupHeaderBorder ?? this.editorGroupHeaderBorder,
      toolbarHoverOutline: toolbarHoverOutline ?? this.toolbarHoverOutline,
    );
  }

  @override
  WorkbenchTheme lerp(covariant WorkbenchTheme? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    // Nullable lerp: null endpoints interpolate through transparent so
    // an animated swap from a null border to a concrete one fades in
    // instead of snapping.
    Color? cn(Color? a, Color? b) {
      if (a == null && b == null) return null;
      return Color.lerp(a, b, t);
    }

    TextStyle ts(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return WorkbenchTheme(
      activityBarBackground: c(
        activityBarBackground,
        other.activityBarBackground,
      ),
      activityBarBorder: cn(activityBarBorder, other.activityBarBorder),
      activityBarForeground: c(
        activityBarForeground,
        other.activityBarForeground,
      ),
      activityBarInactiveForeground: c(
        activityBarInactiveForeground,
        other.activityBarInactiveForeground,
      ),
      activityBarItemActiveBackground: c(
        activityBarItemActiveBackground,
        other.activityBarItemActiveBackground,
      ),
      activityBarItemActiveForeground: c(
        activityBarItemActiveForeground,
        other.activityBarItemActiveForeground,
      ),
      activityBarItemHoverBackground: c(
        activityBarItemHoverBackground,
        other.activityBarItemHoverBackground,
      ),
      activityBarItemHoverForeground: c(
        activityBarItemHoverForeground,
        other.activityBarItemHoverForeground,
      ),
      surfaceBackground: c(surfaceBackground, other.surfaceBackground),
      surfaceBorder: c(surfaceBorder, other.surfaceBorder),
      workbenchBackdrop: c(workbenchBackdrop, other.workbenchBackdrop),
      sideBarBackground: c(sideBarBackground, other.sideBarBackground),
      sideBarBorder: cn(sideBarBorder, other.sideBarBorder),
      sideBarForeground: c(sideBarForeground, other.sideBarForeground),
      sideBarSectionHeaderBackground: cn(
        sideBarSectionHeaderBackground,
        other.sideBarSectionHeaderBackground,
      ),
      sideBarSectionHeaderBorder: cn(
        sideBarSectionHeaderBorder,
        other.sideBarSectionHeaderBorder,
      ),
      sideBarDropBackground: c(
        sideBarDropBackground,
        other.sideBarDropBackground,
      ),
      editorBackground: c(editorBackground, other.editorBackground),
      panelBackground: c(panelBackground, other.panelBackground),
      panelBorder: cn(panelBorder, other.panelBorder),
      editorGroupBorder: cn(editorGroupBorder, other.editorGroupBorder),
      panelTitleActiveForeground: c(
        panelTitleActiveForeground,
        other.panelTitleActiveForeground,
      ),
      panelTitleInactiveForeground: c(
        panelTitleInactiveForeground,
        other.panelTitleInactiveForeground,
      ),
      statusBarBackground: c(statusBarBackground, other.statusBarBackground),
      statusBarBorder: c(statusBarBorder, other.statusBarBorder),
      statusBarForeground: c(statusBarForeground, other.statusBarForeground),
      statusBarItemHoverBackground: c(
        statusBarItemHoverBackground,
        other.statusBarItemHoverBackground,
      ),
      editorGroupHeaderTabsBackground: c(
        editorGroupHeaderTabsBackground,
        other.editorGroupHeaderTabsBackground,
      ),
      tabActiveBackground: c(tabActiveBackground, other.tabActiveBackground),
      tabInactiveBackground: c(
        tabInactiveBackground,
        other.tabInactiveBackground,
      ),
      tabActiveForeground: c(tabActiveForeground, other.tabActiveForeground),
      tabInactiveForeground: c(
        tabInactiveForeground,
        other.tabInactiveForeground,
      ),
      tabBorder: c(tabBorder, other.tabBorder),
      tabDivider: c(tabDivider, other.tabDivider),
      connectedTabStripBackground: c(
        connectedTabStripBackground,
        other.connectedTabStripBackground,
      ),
      modernPanelBorder: c(modernPanelBorder, other.modernPanelBorder),
      connectedEditorTabHoverBackground: c(
        connectedEditorTabHoverBackground,
        other.connectedEditorTabHoverBackground,
      ),
      tabActiveBorderTop: cn(tabActiveBorderTop, other.tabActiveBorderTop),
      tabActiveBorder: cn(tabActiveBorder, other.tabActiveBorder),
      tabDragAndDropBorder: c(tabDragAndDropBorder, other.tabDragAndDropBorder),
      scrollbarSliderBackground: c(
        scrollbarSliderBackground,
        other.scrollbarSliderBackground,
      ),
      scrollbarSliderHoverBackground: c(
        scrollbarSliderHoverBackground,
        other.scrollbarSliderHoverBackground,
      ),
      scrollbarSliderActiveBackground: c(
        scrollbarSliderActiveBackground,
        other.scrollbarSliderActiveBackground,
      ),
      inputBackground: c(inputBackground, other.inputBackground),
      inputForeground: c(inputForeground, other.inputForeground),
      inputBorder: c(inputBorder, other.inputBorder),
      inputPlaceholderForeground: c(
        inputPlaceholderForeground,
        other.inputPlaceholderForeground,
      ),
      dropdownBackground: c(dropdownBackground, other.dropdownBackground),
      dropdownForeground: c(dropdownForeground, other.dropdownForeground),
      dropdownBorder: c(dropdownBorder, other.dropdownBorder),
      dropdownListBackground: c(
        dropdownListBackground,
        other.dropdownListBackground,
      ),
      buttonBackground: c(buttonBackground, other.buttonBackground),
      buttonForeground: c(buttonForeground, other.buttonForeground),
      buttonHoverBackground: c(
        buttonHoverBackground,
        other.buttonHoverBackground,
      ),
      buttonSecondaryBackground: c(
        buttonSecondaryBackground,
        other.buttonSecondaryBackground,
      ),
      buttonSecondaryForeground: c(
        buttonSecondaryForeground,
        other.buttonSecondaryForeground,
      ),
      buttonBorder: c(buttonBorder, other.buttonBorder),
      buttonSeparator: c(buttonSeparator, other.buttonSeparator),
      buttonSecondaryBorder: c(
        buttonSecondaryBorder,
        other.buttonSecondaryBorder,
      ),
      buttonSecondaryHoverBackground: c(
        buttonSecondaryHoverBackground,
        other.buttonSecondaryHoverBackground,
      ),
      inputOptionActiveBackground: c(
        inputOptionActiveBackground,
        other.inputOptionActiveBackground,
      ),
      inputOptionActiveBorder: c(
        inputOptionActiveBorder,
        other.inputOptionActiveBorder,
      ),
      inputOptionActiveForeground: c(
        inputOptionActiveForeground,
        other.inputOptionActiveForeground,
      ),
      inputOptionHoverBackground: c(
        inputOptionHoverBackground,
        other.inputOptionHoverBackground,
      ),
      foreground: c(foreground, other.foreground),
      descriptionForeground: c(
        descriptionForeground,
        other.descriptionForeground,
      ),
      accentForeground: c(accentForeground, other.accentForeground),
      textLinkActiveForeground: c(
        textLinkActiveForeground,
        other.textLinkActiveForeground,
      ),
      iconForeground: c(iconForeground, other.iconForeground),
      toolbarHoverBackground: c(
        toolbarHoverBackground,
        other.toolbarHoverBackground,
      ),
      errorForeground: c(errorForeground, other.errorForeground),
      warningForeground: c(warningForeground, other.warningForeground),
      successForeground: c(successForeground, other.successForeground),
      infoForeground: c(infoForeground, other.infoForeground),
      listHoverBackground: c(listHoverBackground, other.listHoverBackground),
      listActiveSelectionBackground: c(
        listActiveSelectionBackground,
        other.listActiveSelectionBackground,
      ),
      focusBorder: c(focusBorder, other.focusBorder),
      sashHoverBorder: c(sashHoverBorder, other.sashHoverBorder),
      sashGripForeground: c(sashGripForeground, other.sashGripForeground),
      menuBarBackground: c(menuBarBackground, other.menuBarBackground),
      menuBarForeground: c(menuBarForeground, other.menuBarForeground),
      menuBarHoverBackground: c(
        menuBarHoverBackground,
        other.menuBarHoverBackground,
      ),
      menuBarBorder: c(menuBarBorder, other.menuBarBorder),
      menuBackground: c(menuBackground, other.menuBackground),
      menuForeground: c(menuForeground, other.menuForeground),
      menuBorder: cn(menuBorder, other.menuBorder),
      menuSelectionBackground: c(
        menuSelectionBackground,
        other.menuSelectionBackground,
      ),
      menuSelectionForeground: c(
        menuSelectionForeground,
        other.menuSelectionForeground,
      ),
      menuSelectionBorder: cn(menuSelectionBorder, other.menuSelectionBorder),
      menuSeparatorBackground: c(
        menuSeparatorBackground,
        other.menuSeparatorBackground,
      ),
      focusBorderSubtle: c(focusBorderSubtle, other.focusBorderSubtle),
      focusBorderMuted: c(focusBorderMuted, other.focusBorderMuted),
      focusBorderProminent: c(focusBorderProminent, other.focusBorderProminent),
      descriptionBadgeBackground: c(
        descriptionBadgeBackground,
        other.descriptionBadgeBackground,
      ),
      descriptionDisabledBackground: c(
        descriptionDisabledBackground,
        other.descriptionDisabledBackground,
      ),
      descriptionMuted: c(descriptionMuted, other.descriptionMuted),
      descriptionSecondary: c(descriptionSecondary, other.descriptionSecondary),
      errorBorderMuted: c(errorBorderMuted, other.errorBorderMuted),
      warningBackgroundSubtle: c(
        warningBackgroundSubtle,
        other.warningBackgroundSubtle,
      ),
      warningBorderMuted: c(warningBorderMuted, other.warningBorderMuted),
      infoBackgroundSubtle: c(infoBackgroundSubtle, other.infoBackgroundSubtle),
      infoBorderMuted: c(infoBorderMuted, other.infoBorderMuted),
      successBackgroundSubtle: c(
        successBackgroundSubtle,
        other.successBackgroundSubtle,
      ),
      successBorderMuted: c(successBorderMuted, other.successBorderMuted),
      sideBarBackgroundSubtle: c(
        sideBarBackgroundSubtle,
        other.sideBarBackgroundSubtle,
      ),
      sideBarBackgroundMuted: c(
        sideBarBackgroundMuted,
        other.sideBarBackgroundMuted,
      ),
      editorBackgroundOverlay: c(
        editorBackgroundOverlay,
        other.editorBackgroundOverlay,
      ),
      chromeFontFamily: t < 0.5 ? chromeFontFamily : other.chromeFontFamily,
      editorFontFamily: t < 0.5 ? editorFontFamily : other.editorFontFamily,
      editorFontSize:
          editorFontSize + (other.editorFontSize - editorFontSize) * t,
      editorStyle: ts(editorStyle, other.editorStyle),
      tabBarLabelColor: c(tabBarLabelColor, other.tabBarLabelColor),
      tabBarUnselectedLabelColor: c(
        tabBarUnselectedLabelColor,
        other.tabBarUnselectedLabelColor,
      ),
      tabBarIndicatorColor: c(tabBarIndicatorColor, other.tabBarIndicatorColor),
      tabBarDividerColor: c(tabBarDividerColor, other.tabBarDividerColor),
      badgeBackground: c(badgeBackground, other.badgeBackground),
      badgeForeground: c(badgeForeground, other.badgeForeground),
      bodyStyle: ts(bodyStyle, other.bodyStyle),
      helperStyle: ts(helperStyle, other.helperStyle),
      borderColor: cn(borderColor, other.borderColor),
      focusBorderColor: c(focusBorderColor, other.focusBorderColor),
      sectionTitle: ts(sectionTitle, other.sectionTitle),
      baseSectionTitle: ts(baseSectionTitle, other.baseSectionTitle),
      labelText: ts(labelText, other.labelText),
      bodyText: ts(bodyText, other.bodyText),
      captionText: ts(captionText, other.captionText),
      smallText: ts(smallText, other.smallText),
      buttonTextStyle: ts(buttonTextStyle, other.buttonTextStyle),
      statusText: ts(statusText, other.statusText),
      statusBarTextStyle: ts(statusBarTextStyle, other.statusBarTextStyle),
      valueText: ts(valueText, other.valueText),
      sidebarOrPanelHeading: ts(
        sidebarOrPanelHeading,
        other.sidebarOrPanelHeading,
      ),
      panelTabLabel: ts(panelTabLabel, other.panelTabLabel),
      editorTabLabel: ts(editorTabLabel, other.editorTabLabel),
      panelTabActiveBackground: c(
        panelTabActiveBackground,
        other.panelTabActiveBackground,
      ),
      panelTabActiveForeground: c(
        panelTabActiveForeground,
        other.panelTabActiveForeground,
      ),
      panelTabHoverBackground: c(
        panelTabHoverBackground,
        other.panelTabHoverBackground,
      ),
      panelTabHoverForeground: c(
        panelTabHoverForeground,
        other.panelTabHoverForeground,
      ),
      modernEditorTabActiveBackground: c(
        modernEditorTabActiveBackground,
        other.modernEditorTabActiveBackground,
      ),
      modernEditorTabActiveForeground: c(
        modernEditorTabActiveForeground,
        other.modernEditorTabActiveForeground,
      ),
      modernEditorTabInactiveForeground: c(
        modernEditorTabInactiveForeground,
        other.modernEditorTabInactiveForeground,
      ),
      modernEditorTabHoverBackground: c(
        modernEditorTabHoverBackground,
        other.modernEditorTabHoverBackground,
      ),
      modernEditorTabHoverForeground: c(
        modernEditorTabHoverForeground,
        other.modernEditorTabHoverForeground,
      ),
      modernEditorTabActiveHoverBackground: c(
        modernEditorTabActiveHoverBackground,
        other.modernEditorTabActiveHoverBackground,
      ),
      baseSidebarOrPanelHeading: ts(
        baseSidebarOrPanelHeading,
        other.baseSidebarOrPanelHeading,
      ),
      loglineMessage: ts(loglineMessage, other.loglineMessage),
      tokenTheme: t < 0.5 ? tokenTheme : other.tokenTheme,
      notificationBackground: c(
        notificationBackground,
        other.notificationBackground,
      ),
      notificationBorder: c(notificationBorder, other.notificationBorder),
      notificationForeground: c(
        notificationForeground,
        other.notificationForeground,
      ),
      notificationCloseForeground: c(
        notificationCloseForeground,
        other.notificationCloseForeground,
      ),
      notificationActionBackground: c(
        notificationActionBackground,
        other.notificationActionBackground,
      ),
      notificationActionForeground: c(
        notificationActionForeground,
        other.notificationActionForeground,
      ),
      notificationActionHoverBackground: c(
        notificationActionHoverBackground,
        other.notificationActionHoverBackground,
      ),
      notificationProgressTrack: c(
        notificationProgressTrack,
        other.notificationProgressTrack,
      ),
      notificationProgressFill: c(
        notificationProgressFill,
        other.notificationProgressFill,
      ),
      surfaceTone: surfaceTone + (other.surfaceTone - surfaceTone) * t,
      themeType: t < 0.5 ? themeType : other.themeType,
      contrastBorder: cn(contrastBorder, other.contrastBorder),
      contrastActiveBorder: cn(
        contrastActiveBorder,
        other.contrastActiveBorder,
      ),
      activityBarActiveBorder: c(
        activityBarActiveBorder,
        other.activityBarActiveBorder,
      ),
      editorGroupHeaderBorder: cn(
        editorGroupHeaderBorder,
        other.editorGroupHeaderBorder,
      ),
      toolbarHoverOutline: cn(toolbarHoverOutline, other.toolbarHoverOutline),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WorkbenchTheme &&
          activityBarBackground == other.activityBarBackground &&
          activityBarBorder == other.activityBarBorder &&
          activityBarForeground == other.activityBarForeground &&
          activityBarInactiveForeground ==
              other.activityBarInactiveForeground &&
          activityBarItemActiveBackground ==
              other.activityBarItemActiveBackground &&
          activityBarItemActiveForeground ==
              other.activityBarItemActiveForeground &&
          activityBarItemHoverBackground ==
              other.activityBarItemHoverBackground &&
          activityBarItemHoverForeground ==
              other.activityBarItemHoverForeground &&
          surfaceBackground == other.surfaceBackground &&
          surfaceBorder == other.surfaceBorder &&
          workbenchBackdrop == other.workbenchBackdrop &&
          sideBarBackground == other.sideBarBackground &&
          sideBarBorder == other.sideBarBorder &&
          sideBarForeground == other.sideBarForeground &&
          sideBarSectionHeaderBackground ==
              other.sideBarSectionHeaderBackground &&
          sideBarSectionHeaderBorder == other.sideBarSectionHeaderBorder &&
          sideBarDropBackground == other.sideBarDropBackground &&
          editorBackground == other.editorBackground &&
          panelBackground == other.panelBackground &&
          panelBorder == other.panelBorder &&
          editorGroupBorder == other.editorGroupBorder &&
          panelTitleActiveForeground == other.panelTitleActiveForeground &&
          panelTitleInactiveForeground == other.panelTitleInactiveForeground &&
          statusBarBackground == other.statusBarBackground &&
          statusBarBorder == other.statusBarBorder &&
          statusBarForeground == other.statusBarForeground &&
          statusBarItemHoverBackground == other.statusBarItemHoverBackground &&
          editorGroupHeaderTabsBackground ==
              other.editorGroupHeaderTabsBackground &&
          tabActiveBackground == other.tabActiveBackground &&
          tabInactiveBackground == other.tabInactiveBackground &&
          tabActiveForeground == other.tabActiveForeground &&
          tabInactiveForeground == other.tabInactiveForeground &&
          tabBorder == other.tabBorder &&
          tabDivider == other.tabDivider &&
          connectedTabStripBackground == other.connectedTabStripBackground &&
          modernPanelBorder == other.modernPanelBorder &&
          connectedEditorTabHoverBackground ==
              other.connectedEditorTabHoverBackground &&
          tabActiveBorderTop == other.tabActiveBorderTop &&
          tabActiveBorder == other.tabActiveBorder &&
          tabDragAndDropBorder == other.tabDragAndDropBorder &&
          scrollbarSliderBackground == other.scrollbarSliderBackground &&
          scrollbarSliderHoverBackground ==
              other.scrollbarSliderHoverBackground &&
          scrollbarSliderActiveBackground ==
              other.scrollbarSliderActiveBackground &&
          inputBackground == other.inputBackground &&
          inputForeground == other.inputForeground &&
          inputBorder == other.inputBorder &&
          inputPlaceholderForeground == other.inputPlaceholderForeground &&
          dropdownBackground == other.dropdownBackground &&
          dropdownForeground == other.dropdownForeground &&
          dropdownBorder == other.dropdownBorder &&
          dropdownListBackground == other.dropdownListBackground &&
          buttonBackground == other.buttonBackground &&
          buttonForeground == other.buttonForeground &&
          buttonHoverBackground == other.buttonHoverBackground &&
          buttonSecondaryBackground == other.buttonSecondaryBackground &&
          buttonSecondaryForeground == other.buttonSecondaryForeground &&
          buttonBorder == other.buttonBorder &&
          buttonSeparator == other.buttonSeparator &&
          buttonSecondaryBorder == other.buttonSecondaryBorder &&
          buttonSecondaryHoverBackground ==
              other.buttonSecondaryHoverBackground &&
          inputOptionActiveBackground == other.inputOptionActiveBackground &&
          inputOptionActiveBorder == other.inputOptionActiveBorder &&
          inputOptionActiveForeground == other.inputOptionActiveForeground &&
          inputOptionHoverBackground == other.inputOptionHoverBackground &&
          foreground == other.foreground &&
          descriptionForeground == other.descriptionForeground &&
          accentForeground == other.accentForeground &&
          textLinkActiveForeground == other.textLinkActiveForeground &&
          iconForeground == other.iconForeground &&
          toolbarHoverBackground == other.toolbarHoverBackground &&
          errorForeground == other.errorForeground &&
          warningForeground == other.warningForeground &&
          successForeground == other.successForeground &&
          infoForeground == other.infoForeground &&
          listHoverBackground == other.listHoverBackground &&
          listActiveSelectionBackground ==
              other.listActiveSelectionBackground &&
          focusBorder == other.focusBorder &&
          sashHoverBorder == other.sashHoverBorder &&
          sashGripForeground == other.sashGripForeground &&
          menuBarBackground == other.menuBarBackground &&
          menuBarForeground == other.menuBarForeground &&
          menuBarHoverBackground == other.menuBarHoverBackground &&
          menuBarBorder == other.menuBarBorder &&
          menuBackground == other.menuBackground &&
          menuForeground == other.menuForeground &&
          menuBorder == other.menuBorder &&
          menuSelectionBackground == other.menuSelectionBackground &&
          menuSelectionForeground == other.menuSelectionForeground &&
          menuSelectionBorder == other.menuSelectionBorder &&
          menuSeparatorBackground == other.menuSeparatorBackground &&
          focusBorderSubtle == other.focusBorderSubtle &&
          focusBorderMuted == other.focusBorderMuted &&
          focusBorderProminent == other.focusBorderProminent &&
          descriptionBadgeBackground == other.descriptionBadgeBackground &&
          descriptionDisabledBackground ==
              other.descriptionDisabledBackground &&
          descriptionMuted == other.descriptionMuted &&
          descriptionSecondary == other.descriptionSecondary &&
          errorBorderMuted == other.errorBorderMuted &&
          warningBackgroundSubtle == other.warningBackgroundSubtle &&
          warningBorderMuted == other.warningBorderMuted &&
          infoBackgroundSubtle == other.infoBackgroundSubtle &&
          infoBorderMuted == other.infoBorderMuted &&
          successBackgroundSubtle == other.successBackgroundSubtle &&
          successBorderMuted == other.successBorderMuted &&
          sideBarBackgroundSubtle == other.sideBarBackgroundSubtle &&
          sideBarBackgroundMuted == other.sideBarBackgroundMuted &&
          editorBackgroundOverlay == other.editorBackgroundOverlay &&
          chromeFontFamily == other.chromeFontFamily &&
          editorFontFamily == other.editorFontFamily &&
          editorFontSize == other.editorFontSize &&
          editorStyle == other.editorStyle &&
          tabBarLabelColor == other.tabBarLabelColor &&
          tabBarUnselectedLabelColor == other.tabBarUnselectedLabelColor &&
          tabBarIndicatorColor == other.tabBarIndicatorColor &&
          tabBarDividerColor == other.tabBarDividerColor &&
          badgeBackground == other.badgeBackground &&
          badgeForeground == other.badgeForeground &&
          bodyStyle == other.bodyStyle &&
          helperStyle == other.helperStyle &&
          borderColor == other.borderColor &&
          focusBorderColor == other.focusBorderColor &&
          sectionTitle == other.sectionTitle &&
          baseSectionTitle == other.baseSectionTitle &&
          labelText == other.labelText &&
          bodyText == other.bodyText &&
          captionText == other.captionText &&
          smallText == other.smallText &&
          buttonTextStyle == other.buttonTextStyle &&
          statusText == other.statusText &&
          statusBarTextStyle == other.statusBarTextStyle &&
          valueText == other.valueText &&
          sidebarOrPanelHeading == other.sidebarOrPanelHeading &&
          panelTabLabel == other.panelTabLabel &&
          editorTabLabel == other.editorTabLabel &&
          panelTabActiveBackground == other.panelTabActiveBackground &&
          panelTabActiveForeground == other.panelTabActiveForeground &&
          panelTabHoverBackground == other.panelTabHoverBackground &&
          panelTabHoverForeground == other.panelTabHoverForeground &&
          modernEditorTabActiveBackground ==
              other.modernEditorTabActiveBackground &&
          modernEditorTabActiveForeground ==
              other.modernEditorTabActiveForeground &&
          modernEditorTabInactiveForeground ==
              other.modernEditorTabInactiveForeground &&
          modernEditorTabHoverBackground ==
              other.modernEditorTabHoverBackground &&
          modernEditorTabHoverForeground ==
              other.modernEditorTabHoverForeground &&
          modernEditorTabActiveHoverBackground ==
              other.modernEditorTabActiveHoverBackground &&
          baseSidebarOrPanelHeading == other.baseSidebarOrPanelHeading &&
          loglineMessage == other.loglineMessage &&
          tokenTheme == other.tokenTheme &&
          notificationBackground == other.notificationBackground &&
          notificationBorder == other.notificationBorder &&
          notificationForeground == other.notificationForeground &&
          notificationCloseForeground == other.notificationCloseForeground &&
          notificationActionBackground == other.notificationActionBackground &&
          notificationActionForeground == other.notificationActionForeground &&
          notificationActionHoverBackground ==
              other.notificationActionHoverBackground &&
          notificationProgressTrack == other.notificationProgressTrack &&
          notificationProgressFill == other.notificationProgressFill &&
          surfaceTone == other.surfaceTone &&
          themeType == other.themeType &&
          contrastBorder == other.contrastBorder &&
          contrastActiveBorder == other.contrastActiveBorder &&
          activityBarActiveBorder == other.activityBarActiveBorder &&
          editorGroupHeaderBorder == other.editorGroupHeaderBorder &&
          toolbarHoverOutline == other.toolbarHoverOutline;

  @override
  int get hashCode => Object.hashAll(<Object?>[
    activityBarBackground,
    activityBarBorder,
    activityBarForeground,
    activityBarInactiveForeground,
    activityBarItemActiveBackground,
    activityBarItemActiveForeground,
    activityBarItemHoverBackground,
    activityBarItemHoverForeground,
    surfaceBackground,
    surfaceBorder,
    workbenchBackdrop,
    sideBarBackground,
    sideBarBorder,
    sideBarForeground,
    sideBarSectionHeaderBackground,
    sideBarSectionHeaderBorder,
    sideBarDropBackground,
    editorBackground,
    panelBackground,
    panelBorder,
    editorGroupBorder,
    panelTitleActiveForeground,
    panelTitleInactiveForeground,
    statusBarBackground,
    statusBarBorder,
    statusBarForeground,
    statusBarItemHoverBackground,
    editorGroupHeaderTabsBackground,
    tabActiveBackground,
    tabInactiveBackground,
    tabActiveForeground,
    tabInactiveForeground,
    tabBorder,
    tabDivider,
    connectedTabStripBackground,
    modernPanelBorder,
    connectedEditorTabHoverBackground,
    tabActiveBorderTop,
    tabActiveBorder,
    tabDragAndDropBorder,
    scrollbarSliderBackground,
    scrollbarSliderHoverBackground,
    scrollbarSliderActiveBackground,
    inputBackground,
    inputForeground,
    inputBorder,
    inputPlaceholderForeground,
    dropdownBackground,
    dropdownForeground,
    dropdownBorder,
    dropdownListBackground,
    buttonBackground,
    buttonForeground,
    buttonHoverBackground,
    buttonSecondaryBackground,
    buttonSecondaryForeground,
    buttonBorder,
    buttonSeparator,
    buttonSecondaryBorder,
    buttonSecondaryHoverBackground,
    inputOptionActiveBackground,
    inputOptionActiveBorder,
    inputOptionActiveForeground,
    inputOptionHoverBackground,
    foreground,
    descriptionForeground,
    accentForeground,
    textLinkActiveForeground,
    iconForeground,
    toolbarHoverBackground,
    errorForeground,
    warningForeground,
    successForeground,
    infoForeground,
    listHoverBackground,
    listActiveSelectionBackground,
    focusBorder,
    sashHoverBorder,
    sashGripForeground,
    menuBarBackground,
    menuBarForeground,
    menuBarHoverBackground,
    menuBarBorder,
    menuBackground,
    menuForeground,
    menuBorder,
    menuSelectionBackground,
    menuSelectionForeground,
    menuSelectionBorder,
    menuSeparatorBackground,
    focusBorderSubtle,
    focusBorderMuted,
    focusBorderProminent,
    descriptionBadgeBackground,
    descriptionDisabledBackground,
    descriptionMuted,
    descriptionSecondary,
    errorBorderMuted,
    warningBackgroundSubtle,
    warningBorderMuted,
    infoBackgroundSubtle,
    infoBorderMuted,
    successBackgroundSubtle,
    successBorderMuted,
    sideBarBackgroundSubtle,
    sideBarBackgroundMuted,
    editorBackgroundOverlay,
    chromeFontFamily,
    editorFontFamily,
    editorFontSize,
    editorStyle,
    tabBarLabelColor,
    tabBarUnselectedLabelColor,
    tabBarIndicatorColor,
    tabBarDividerColor,
    badgeBackground,
    badgeForeground,
    bodyStyle,
    helperStyle,
    borderColor,
    focusBorderColor,
    sectionTitle,
    baseSectionTitle,
    labelText,
    bodyText,
    captionText,
    smallText,
    buttonTextStyle,
    statusText,
    statusBarTextStyle,
    valueText,
    sidebarOrPanelHeading,
    panelTabLabel,
    editorTabLabel,
    panelTabActiveBackground,
    panelTabActiveForeground,
    panelTabHoverBackground,
    panelTabHoverForeground,
    modernEditorTabActiveBackground,
    modernEditorTabActiveForeground,
    modernEditorTabInactiveForeground,
    modernEditorTabHoverBackground,
    modernEditorTabHoverForeground,
    modernEditorTabActiveHoverBackground,
    baseSidebarOrPanelHeading,
    loglineMessage,
    tokenTheme,
    notificationBackground,
    notificationBorder,
    notificationForeground,
    notificationCloseForeground,
    notificationActionBackground,
    notificationActionForeground,
    notificationActionHoverBackground,
    notificationProgressTrack,
    notificationProgressFill,
    surfaceTone,
    themeType,
    contrastBorder,
    contrastActiveBorder,
    activityBarActiveBorder,
    editorGroupHeaderBorder,
    toolbarHoverOutline,
  ]);
}

/// VS Code's `EDITOR_FONT_DEFAULTS` primary family per platform —
/// mirrors `DEFAULT_MAC_FONT_FAMILY`, `DEFAULT_WINDOWS_FONT_FAMILY`,
/// and `DEFAULT_LINUX_FONT_FAMILY` in
/// `src/vs/editor/common/config/fontInfo.ts`. The CSS `font-family`
/// list includes secondary fallbacks (`Monaco`, `'Courier New'`,
/// `monospace`); Flutter's `TextStyle.fontFamily` takes a single name
/// and falls back to the platform monospace if the primary is missing,
/// which matches the upstream intent.
/// VS Code's `Color.lighten` (`vs/base/common/color.ts`): scales HSL
/// lightness by `1 + factor`, clamped to the channel. Reproduced here so
/// `button.secondaryHoverBackground` resolves through its registry chain —
/// `lighten(list.hoverBackground, 0.2)` — rather than through a literal that
/// would stop tracking a theme's own hover surface.
Color _lighten(Color color, double factor) {
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withLightness(clampDouble(hsl.lightness * (1 + factor), 0, 1))
      .toColor();
}

Color _darken(Color color, double factor) {
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withLightness(clampDouble(hsl.lightness * (1 - factor), 0, 1))
      .toColor();
}

String _platformEditorFontFamily() {
  switch (defaultTargetPlatform) {
    case TargetPlatform.macOS:
    case TargetPlatform.iOS:
      return 'Menlo';
    case TargetPlatform.windows:
      return 'Consolas';
    case TargetPlatform.linux:
    case TargetPlatform.android:
    case TargetPlatform.fuchsia:
      return 'Droid Sans Mono';
  }
}

/// VS Code's `isMacintosh ? 12 : 14` size selector for the editor.
/// Mirrored from `EDITOR_FONT_DEFAULTS.fontSize` in
/// `src/vs/editor/common/config/fontInfo.ts`.
double _platformEditorFontSize() {
  switch (defaultTargetPlatform) {
    case TargetPlatform.macOS:
    case TargetPlatform.iOS:
      return 12;
    case TargetPlatform.windows:
    case TargetPlatform.linux:
    case TargetPlatform.android:
    case TargetPlatform.fuchsia:
      return 14;
  }
}

/// Convenience accessor for [WorkbenchTheme] from [BuildContext].
extension WorkbenchThemeExtension on BuildContext {
  /// The [WorkbenchTheme] from the nearest [Theme] ancestor.
  WorkbenchTheme get workbenchTheme =>
      Theme.of(this).extension<WorkbenchTheme>()!;
}

/// Helper for content-primitive widgets that need a concrete
/// [Color] regardless of whether the theme suppresses the chrome
/// panel border. When [WorkbenchTheme.panelBorder] is null the
/// helper falls through to [Colors.transparent] — content primitives
/// outside the workbench chrome still lay out identically, they
/// just render edgelessly.
extension WorkbenchThemeContentBorder on WorkbenchTheme {
  /// Non-null panel-border color, substituting transparent when the
  /// theme suppresses the border. Use from content-primitive widgets
  /// (jog controls, cards, sidebar chips) whose structural width must
  /// not change when the theme omits the border.
  Color get panelBorderOrTransparent => panelBorder ?? Colors.transparent;
}

/// Severity-keyed accents for notification cards. Reuses the
/// existing semantic-status tokens
/// ([WorkbenchTheme.infoForeground], etc.) so notification chrome
/// stays consistent with other severity-aware surfaces (gutter
/// icons, problems panel, etc.).
extension WorkbenchThemeNotificationSeverity on WorkbenchTheme {
  /// Foreground/icon color for [severity].
  Color severityForeground(NotificationSeverity severity) {
    switch (severity) {
      case NotificationSeverity.info:
        return infoForeground;
      case NotificationSeverity.success:
        return successForeground;
      case NotificationSeverity.warning:
        return warningForeground;
      case NotificationSeverity.error:
        return errorForeground;
      case NotificationSeverity.progress:
        // Progress cards reuse the determinate progress bar's fill
        // colour for their accent stripe so the stripe and the
        // progress indicator inside the card visually agree.
        return notificationProgressFill;
    }
  }
}
