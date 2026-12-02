import 'package:flutter/painting.dart';

/// Geometry constants for the VS Code-style workbench layout.
///
/// Layout dimensions, not theme colors. Constant regardless of
/// which color theme is active.
class WorkbenchLayoutConstants {
  WorkbenchLayoutConstants._();

  // ==================== STRUCTURAL GEOMETRY ====================

  /// Activity bar layout allocation at the default density. VS Code's
  /// `ActivitybarPart.minimumWidth` is `baseWidth + floatingHorizontalGutter`,
  /// which under the Modern UI treatment is [activityBarRailWidth] +
  /// [activityBarLane] + [floatingCardPerimeter] — the rail card plus the
  /// cluster's perimeter gutter (§spec:modern-ui-surfaces). The rail frames
  /// itself inside this allocation, so the row measures the same 48px it
  /// always did. This is the default density's allocation, which is the value
  /// upstream states; a narrower lane or gutter derives its own via
  /// [railWidthForLane].
  static const double activityBarWidth = 48.0;

  /// Sidebar default width.
  static const double sidebarDefaultWidth = 300.0;

  /// Sidebar minimum width. VS Code `sidebarPart.ts` `minimumWidth = 170`.
  static const double sidebarMinWidth = 170.0;

  /// Sidebar maximum width.
  static const double sidebarMaxWidth = 600.0;

  /// Bottom panel default height.
  @Deprecated(
    'The panel defaults to panelDefaultHeightRatio of the height it shares '
    'with the editor. Unused by the layout.',
  )
  static const double panelDefaultHeight = 200.0;

  /// The share of the editor-and-panel height a panel with no seed opens at,
  /// and returns to on a double-click. VS Code `layout.ts` sets
  /// `PANEL_SIZE.defaultValue` to `mainContainerDimension.height / 3`.
  static const double panelDefaultHeightRatio = 1 / 3;

  /// Bottom panel minimum height. VS Code `panelPart.ts`
  /// `minimumHeight = 77`.
  static const double panelMinHeight = 77.0;

  /// Bottom panel maximum height.
  @Deprecated(
    'The panel grows until the editor reaches editorMinHeight. Unused by the '
    'layout.',
  )
  static const double panelMaxHeight = 400.0;

  /// The least height the editor keeps beside a growing bottom panel. VS Code
  /// `editor.ts` `DEFAULT_EDITOR_MIN_DIMENSIONS` height; VS Code's
  /// `panelPart.ts` sets no maximum of the panel's own.
  static const double editorMinHeight = 70.0;

  /// Status bar content height. VS Code `statusbarPart.ts`
  /// `StatusbarPart.HEIGHT = 22`, applied by `statusbarpart.css` as
  /// `height: 22px`.
  static const double statusBarHeight = 22.0;

  /// Skirt the Modern UI treatment adds below the status bar's content, so the
  /// bar clears the window edge the way the cards clear it with their
  /// perimeter gutter (§spec:modern-ui-surfaces). VS Code `statusbarPart.ts`
  /// `FLOATING_BOTTOM_PADDING = 6`, which `minimumHeight` adds to
  /// [statusBarHeight] — a metric the treatment sets in code rather than CSS,
  /// and in the part rather than the Modern UI contribution.
  static const double statusBarFloatingSkirt = 6.0;

  /// The same skirt at compact density. VS Code `statusbarPart.ts`
  /// `COMPACT_DENSITY_FLOATING_BOTTOM_PADDING = 4`.
  static const double compactStatusBarFloatingSkirt = 4.0;

  /// Centered-layout default margin ratio per side (§spec:editing-modes). VS
  /// Code's `centeredViewLayout.ts` `defaultState` uses `leftMarginRatio =
  /// rightMarginRatio = 0.1909` — the golden-ratio split that leaves the editor
  /// ~61.8% of the width, with proportional margins that scale with the window.
  /// The margins are draggable; this is the reset value.
  static const double centeredLayoutMarginRatio = 0.1909;

  /// Smallest centered editor width (§spec:editing-modes). Below this the
  /// column is too narrow to center usefully, so the editor fills it and the
  /// margins/hairlines are suppressed (VS Code's `centeredLayoutAutoResize`).
  static const double centeredLayoutMinEditorWidth = 400.0;

  // ==================== SPACING RAMP ====================
  //
  // VS Code registers a fixed spacing ramp for padding, margins and gaps in
  // [`baseSizes.ts`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/platform/theme/common/sizes/baseSizes.ts)
  // (§spec:design-size-ladders). Each numeric token encodes its value in
  // tenths of a pixel, so `spacingSize160` is 16px. Upstream owns the
  // values; a gap the package needs picks the nearest registered step
  // rather than inventing a literal.

  static const double spacingNone = 0.0;
  static const double spacingSize20 = 2.0;
  static const double spacingSize40 = 4.0;
  static const double spacingSize60 = 6.0;
  static const double spacingSize80 = 8.0;
  static const double spacingSize100 = 10.0;
  static const double spacingSize120 = 12.0;
  static const double spacingSize160 = 16.0;
  static const double spacingSize200 = 20.0;
  static const double spacingSize240 = 24.0;
  static const double spacingSize280 = 28.0;
  static const double spacingSize320 = 32.0;
  static const double spacingSize360 = 36.0;
  static const double spacingSize400 = 40.0;

  // ==================== ICON SIZES ====================

  /// 12px — status bar inline icons.
  static const double iconXs = 12.0;

  /// 14px — small status/indicator icons.
  static const double iconSm = 14.0;

  /// 16px — standard inline icons (buttons, list items).
  static const double iconMd = 16.0;

  /// 20px — medium icons (action buttons).
  static const double iconLg = 20.0;

  /// 24px — activity bar icons, primary actions.
  static const double iconXl = 24.0;

  // ==================== SHELL CHROME GEOMETRY ====================

  /// Activity bar icon optical size (30px for Material Symbols at
  /// 48px bar width).
  static const double iconActivityBar = 30.0;

  /// Status bar icon size (17px — between iconMd and iconLg for
  /// optical balance in the 22px-tall status bar).
  static const double iconStatusBar = 17.0;

  /// Notification severity glyph — VS Code `notificationsList.css`
  /// `.notification-list-item-icon { font-size: 18px }`, the one codicon
  /// the workbench draws above the 16px default. Read at VS Code 1.148.0
  /// (§spec:layout-constants-canon).
  static const double iconNotificationSeverity = 18.0;

  /// Sidebar heading row height with the Modern UI treatment off — VS Code
  /// `part.css` `.part > .title { height: 35px }`, the band
  /// [modernPartTitleHeight] tightens under the treatment
  /// (§spec:modern-ui-surfaces).
  static const double sidebarHeadingHeight = 35.0;

  /// The `.part > .title` band under the Modern UI treatment — the side bar
  /// heading and the panel tab strip alike. VS Code
  /// [`padding.css`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/contrib/modernUI/browser/media/padding.css)
  /// takes the row from base `part.css`'s 35px to 32px, carrying the label's
  /// line height and the trailing action row with it, and keeps the value in
  /// sync with `part.ts` `PartLayout.AREA_HEIGHT_MODERN_UI`
  /// (§spec:modern-ui-surfaces).
  ///
  /// Read at VS Code 1.138.0 (§spec:layout-constants-canon).
  static const double modernPartTitleHeight = 32.0;

  /// View-pane header row height — the band each stacked view pane header
  /// occupies. VS Code's Modern UI treatment raises the base
  /// `paneview.ts` `DEFAULT_PANE_HEADER_SIZE = 22` to the spacing ramp's 28px
  /// step:
  /// [`paneHeaders.css`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/contrib/modernUI/browser/media/paneHeaders.css)
  /// sets `--pane-header-size: var(--vscode-spacing-size280)` and keeps it in
  /// sync with the layout code's `MODERN_UI_PANE_HEADER_SIZE`
  /// (§spec:modern-ui-surfaces). The inset top rule is drawn inside this
  /// height, so a header sits at this height, not this height + 1.
  ///
  /// Read at VS Code 1.138.0. The treatment ships behind an experiment, so
  /// this value is the one most likely to be reverted upstream; the pin is
  /// what makes such a reversal a diff rather than silent drift
  /// (§spec:layout-constants-canon).
  static const double viewPaneHeaderHeight = spacingSize280;

  /// View-pane header row height with the Modern UI treatment off
  /// (§spec:modern-ui-surfaces). VS Code `paneview.ts`
  /// `DEFAULT_PANE_HEADER_SIZE = 22` — the band the treatment raises to
  /// [viewPaneHeaderHeight]. The full-width top rule the base treatment draws
  /// is absorbed within this height (`box-sizing: border-box`), so a header
  /// sits at this height, not this height + 1.
  static const double baseViewPaneHeaderHeight = 22.0;

  /// View-pane minimum body height. The default floor below which an expanded
  /// pane's apportioned body never shrinks (§spec:view-stack); a view
  /// descriptor's `minimumBodySize` replaces it for that pane
  /// (§spec:view-pane-min-body). VS Code's `paneview.ts`
  /// `Pane` defaults `minimumBodySize` to 120 in a vertical pane view (200 in
  /// a horizontal one), and a view pane inherits it; the splitview keeps an
  /// expanded body at least this tall and, when the expanded panes cannot all
  /// fit at this floor, scrolls the whole stack as the overflow fallback.
  static const double viewPaneMinBodyHeight = 120.0;

  /// Tab strip row height inside the bottom panel with the Modern UI treatment
  /// off. Shares VS Code's `.part > .title { height: 35px }` (`part.css`) with
  /// [sidebarHeadingHeight], and the treatment's [modernPartTitleHeight] with
  /// it too. The strip's `Row` flex-centres its children
  /// inside this single container — VS Code lays the tab strip out the
  /// same way, with no separate vertical padding constants.
  static const double panelTabStripHeight = 35.0;

  /// Height of the filled indicator behind an active or hovered panel tab
  /// under the Modern UI treatment. VS Code
  /// [`tabs.css`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/contrib/modernUI/browser/media/tabs.css)
  /// sizes the composite bar's `active-item-indicator`
  /// `height: var(--vscode-spacing-size240)` (§spec:modern-ui-surfaces).
  static const double panelTabIndicatorHeight = spacingSize240;

  /// Inset from each end of a panel tab to that indicator. `tabs.css` anchors
  /// it `left`/`right: var(--vscode-spacing-size20)`.
  static const double panelTabIndicatorInset = spacingSize20;

  /// Horizontal padding inside a panel tab. `tabs.css`
  /// `.action-item:not(.icon) { padding: 0 var(--vscode-spacing-size100) }`.
  static const double panelTabPadding = spacingSize100;

  /// Horizontal padding inside a panel tab under the connected tab style.
  /// [`connectedPaneTabs.css`](https://github.com/microsoft/vscode/blob/1.148.0/src/vs/workbench/contrib/modernUI/browser/media/connectedPaneTabs.css)
  /// overrides [panelTabPadding] with `padding-inline:
  /// var(--vscode-spacing-size160)` on a text item (§spec:modern-ui-surfaces).
  static const double connectedPaneTabPadding = spacingSize160;

  /// Convex top-corner radius of a connected tab's cap, in the panel and the
  /// editor alike. `connectedPaneTabs.css` and `connectedEditorTabs.css` both
  /// set `--modern-ui-connected-tab-cap-radius` to `cornerRadius.medium` plus
  /// one stroke, so the outline's inner edge curves at the medium tier.
  static const double connectedTabCapRadius =
      cornerRadiusMedium + strokeThickness;

  /// Radius of the concave shoulders where a connected cap flares into the
  /// strip separator. Both connected stylesheets set
  /// `--modern-ui-connected-tab-shoulder-radius` to `cornerRadius.medium`
  /// plus one stroke. It is a separate quantity from [connectedTabCapRadius]
  /// that happens to share its value: upstream's wrapped editor rows shrink
  /// the cap and keep the shoulder.
  static const double connectedTabShoulderRadius =
      cornerRadiusMedium + strokeThickness;

  /// Height of the divider between two adjacent inactive pane tabs.
  /// `connectedPaneTabs.css` sizes `.tab-divider` to `height:
  /// var(--vscode-spacing-size160)`, one stroke wide and centred on the item's
  /// leading edge.
  static const double paneTabDividerHeight = spacingSize160;

  /// Corner radius of the count badge beside a panel tab label. VS Code
  /// `paneCompositePart.css` rounds the composite bar's `.badge-content` at
  /// `border-radius: 10px`, off the corner-radius ladder
  /// (§spec:chrome-typography-canon).
  static const double compositeBarBadgeRadius = 10.0;

  /// Editor tab strip row height in the base treatment
  /// (§spec:editor-tab-rendering). VS Code `editorTabsControl.ts`
  /// `EDITOR_TAB_HEIGHT.normal`, the `--editor-group-tab-height` every tab in
  /// `multieditortabscontrol.css` takes.
  static const double editorTabHeight = 35.0;

  /// Width a `fit`-sized editor tab starts from. `multieditortabscontrol.css`
  /// `.tab.sizing-fit { width: 120px; min-width: fit-content }`, so a longer
  /// label widens the tab past it and a shorter one never narrows it.
  static const double editorTabMinWidth = 120.0;

  /// Leading inset of an editor tab. `.tab { padding-left: 10px }`.
  static const double editorTabPaddingStart = spacingSize100;

  /// Trailing inset of an editor tab that renders no close button.
  /// `.tab.close-action-off { padding-right: 10px }`.
  static const double editorTabPaddingEnd = spacingSize100;

  /// Gap between an editor tab's icon and its label — the icon label's
  /// `::before` `padding-right`.
  static const double editorTabIconGap = spacingSize60;

  /// Width of the trailing column that holds an editor tab's close button or
  /// unsaved dot. `.tab > .tab-actions { width: 28px }`.
  static const double editorTabActionsWidth = spacingSize280;

  /// Height of an editor tab's fill and content row under the Modern UI
  /// treatment (§spec:editor-tab-rendering).
  /// [`tabs.css`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/contrib/modernUI/browser/media/tabs.css)
  /// sets `--editor-group-tab-height: 24px`. Upstream shrinks it to 20px only
  /// for `workbench.editor.tabHeight: compact`, a setting separate from the
  /// layout density the shell exposes, so the row holds at either
  /// `WorkbenchLayoutDensity`.
  static const double modernEditorTabHeight = spacingSize240;

  /// Band above and below that row, from which the connected row is
  /// measured. `tabs.css` gives each pill tab `border-block:
  /// var(--vscode-spacing-size40) solid transparent`.
  static const double modernEditorTabRowInset = spacingSize40;

  /// The Modern UI strip's height: the connected tab row plus the one-stroke
  /// slot its separator takes,
  /// [`connectedEditorTabs.css`](https://github.com/microsoft/vscode/blob/1.148.0/src/vs/workbench/contrib/modernUI/browser/media/connectedEditorTabs.css)
  /// `.tabs-container { padding-bottom: strokeThickness }`. It equals
  /// `editorTabsControl.ts`'s `EDITOR_TAB_HEIGHT.modernUI = 32`.
  static const double modernEditorTabStripHeight =
      modernEditorTabHeight + 2 * modernEditorTabRowInset;

  /// Height of a connected editor tab, which every tab fills from the strip's
  /// top. `connectedEditorTabs.css` sets the single-row
  /// `--modern-ui-connected-tab-row-height` to the 24px tab height plus two
  /// spacing.size40 bands less one stroke, leaving the separator's slot below.
  static const double connectedEditorTabRowHeight =
      modernEditorTabStripHeight - strokeThickness;

  /// Inset from a connected tab's trailing edge to its 20px close target.
  /// `connectedEditorTabs.css` `--modern-ui-connected-tab-action-inset`:
  /// the row height, plus the stroke the active fill rises by, plus one
  /// stroke, less the target, halved.
  static const double connectedEditorTabActionInset =
      (connectedEditorTabRowHeight + 2 * strokeThickness - spacingSize200) / 2;

  /// Margin between a connected tab's action column and its trailing edge.
  /// `connectedEditorTabs.css` positions `.tab-actions` at `right:
  /// calc(action-inset - spacing.size20)`, so the 20px target, centred in
  /// the 24px column, lands [connectedEditorTabActionInset] from the edge.
  static const double connectedEditorTabActionsEndMargin =
      connectedEditorTabActionInset - spacingSize20;

  /// Room the last connected editor tab keeps after itself for its trailing
  /// shoulder, whether or not it is active. `connectedEditorTabs.css`
  /// `.tab.connected-tab-last { margin-inline: 0 calc(shoulder-radius +
  /// strokeThickness) }`.
  static const double connectedEditorTabTrailingMargin =
      connectedTabShoulderRadius + strokeThickness;

  /// Inset from the strip's leading edge to the first tab under the pill
  /// style. `tabs.css` `.tabs-and-actions-container { padding: spacing.size20
  /// 0 0 spacing.size20 }`. The connected style zeroes it, and the shell
  /// renders no pills.
  @Deprecated(
    'The connected editor tab style starts its first tab at the strip edge; '
    'this pill inset is no longer read.',
  )
  static const double modernEditorTabStripInset = spacingSize20;

  /// Horizontal inset from a tab's edges to its rounded fill, which leaves a
  /// gap between neighbouring pills while their hit targets touch.
  /// `tabs.css` `.tab > .tab-fill { inset: 0 spacing.size20 }`.
  static const double modernEditorTabFillInset = spacingSize20;

  /// Leading inset of a Modern UI editor tab that shows an icon.
  /// `tabs.css` `.tab { padding: 0 spacing.size80 0 spacing.size60 }`.
  static const double modernEditorTabPaddingStart = spacingSize60;

  /// Leading inset of a Modern UI editor tab without an icon, and the
  /// trailing inset of one that reserves no action column.
  /// `.title.tabs:not(.show-file-icons) .tab { padding-left: spacing.size80 }`.
  static const double modernEditorTabPadding = spacingSize80;

  /// Width of a Modern UI editor tab's action column.
  /// `tabs.css` `.tab > .tab-actions { width: 24px }`. With its margins it
  /// fills the `padding-right: spacing.size280` a tab reserves for it.
  static const double modernEditorTabActionsWidth = spacingSize240;

  /// Horizontal margin either side of that column.
  /// `.tab > .tab-actions { margin: 0 spacing.size20 }`.
  static const double modernEditorTabActionsMargin = spacingSize20;

  /// Width of the bar that marks where a dragged editor tab will land
  /// (§spec:editor-tab-interaction). `multieditortabscontrol.css`
  /// `.tab.drop-target-left::after, .tab.drop-target-right::before
  /// { width: 2px }`. Off the spacing ladder: it is a stroke upstream, not a
  /// spacing token.
  static const double editorTabDropIndicatorWidth = 2.0;

  /// Thickness of the editor tab strip's scrollbar (§spec:editor-tab-overflow).
  /// [`multiEditorTabsControl.ts`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/browser/parts/editor/multiEditorTabsControl.ts)
  /// `SCROLLBAR_SIZES.default`, the `workbench.editor.titleScrollbarSizing`
  /// default. Off the spacing ladder: upstream sizes it in pixels, not a
  /// spacing token.
  static const double editorTabScrollbarSize = 3.0;

  /// Shortest the scrollbar's slider gets, so it stays a target however far
  /// the tabs overflow.
  /// [`scrollbarState.ts`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/base/browser/ui/scrollbar/scrollbarState.ts)
  /// `MINIMUM_SLIDER_SIZE`.
  static const double editorTabScrollbarMinSliderSize = 20.0;

  /// How long the scrollbar stays after a scroll the pointer is not over.
  /// [`scrollableElement.ts`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/base/browser/ui/scrollbar/scrollableElement.ts)
  /// `HIDE_TIMEOUT`.
  static const Duration editorTabScrollbarHideDelay = Duration(
    milliseconds: 500,
  );

  /// The scrollbar's fade in and fade out.
  /// [`scrollbars.css`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/base/browser/ui/scrollbar/media/scrollbars.css)
  /// `.visible { transition: opacity 100ms linear }` and
  /// `.invisible.fade { transition: opacity 800ms linear }`.
  static const Duration editorTabScrollbarFadeInDuration = Duration(
    milliseconds: 100,
  );
  static const Duration editorTabScrollbarFadeOutDuration = Duration(
    milliseconds: 800,
  );

  /// Width of the zone at either end of an overflowing editor tab strip where
  /// a dragged tab scrolls the strip (§spec:editor-tab-overflow). Upstream
  /// relies on the browser's native drag auto-scroll and declares no value;
  /// the shell picks one Modern UI strip height, so the zone is about a
  /// square at each end and narrower than any tab.
  static const double editorTabDragScrollEdge = modernEditorTabStripHeight;

  /// How fast a dragged tab in [editorTabDragScrollEdge] scrolls the strip,
  /// in logical pixels per second. A shell choice for the same reason: at
  /// roughly four base tabs a second the strip crosses a long row quickly
  /// while a drop target stays readable as it passes.
  static const double editorTabDragScrollSpeed = 480.0;

  /// Cross-axis thickness of a resize sash's hit target — VS Code's
  /// `--vscode-sash-size`. Owned by `WorkbenchSash` so every seam is identical.
  static const double sashSize = 4.0;

  /// Cross-axis thickness of a sash's hover/drag highlight band, centered in
  /// the hit target — VS Code's `--vscode-sash-hover-size`.
  static const double sashHoverSize = 4.0;

  /// Diameter of one dot in an inter-part sash's persistent grip
  /// (§spec:modern-ui-surfaces). VS Code `sashHandles.css`
  /// `.modern-ui .monaco-sash:not(.disabled)::after { width: 2px; height: 2px;
  /// border-radius: 50% }`.
  static const double sashGripDotSize = 2.0;

  /// Centre-to-centre spacing of the grip's three dots along the seam. VS Code
  /// `sashHandles.css` draws the outer two from the centre dot's
  /// `box-shadow: 0 -5px currentColor, 0 5px currentColor`
  /// (§spec:modern-ui-surfaces). Off the spacing ladder: it is a shadow offset
  /// upstream, not a spacing token.
  static const double sashGripDotSpacing = 5.0;

  /// Clear gap between two adjacent grip dots — the pitch less one dot. What a
  /// flex layout lays out, where upstream offsets a shadow from a centre.
  static const double sashGripDotGap = sashGripDotSpacing - sashGripDotSize;

  /// Active-indicator border width on activity bar icons with the Modern UI
  /// treatment off (§spec:modern-ui-surfaces). VS Code `activityaction.css`
  /// `.action-item.checked .active-item-indicator:before { border-left: 2px
  /// solid }`; `activityBar.css` drops it for the filled background
  /// [activityBarItemIndicatorSize] names.
  static const double activityBarIndicatorWidth = 2.0;

  // ==================== CORNER RADIUS LADDER ====================
  //
  // VS Code registers a six-tier corner-radius ladder in
  // [`baseSizes.ts`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/platform/theme/common/sizes/baseSizes.ts).
  // [`roundedCorners.css`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/contrib/modernUI/browser/media/roundedCorners.css)
  // records the doctrine for choosing among the tiers: pick by the role a
  // surface plays, not by how large it looks (§spec:design-size-ladders).
  //
  //   - Controls tier ([cornerRadiusSmall]) — interactable controls: text
  //     inputs, selects, list/tree rows, scrollbar sliders, buttons.
  //   - Inner tier ([cornerRadiusMedium]) — non-control containers that sit
  //     within the workbench.
  //   - Outer tier ([cornerRadiusLarge]) — overlays floating above the
  //     workbench: quick input, hovers, menus, dialogs.
  //
  // Upstream owns the values; the package owns only the tier assignment at
  // each call site. The registrations hold constant across every shipped
  // theme, so these stay constants rather than `WorkbenchTheme` tokens.

  /// 2px — `cornerRadius.xSmall`. Very compact UI elements.
  static const double cornerRadiusXSmall = 2.0;

  /// 4px — `cornerRadius.small`. The controls tier: compact, interactable
  /// UI elements.
  static const double cornerRadiusSmall = 4.0;

  /// 6px — `cornerRadius.medium`. The inner tier: non-control containers
  /// within the workbench.
  static const double cornerRadiusMedium = 6.0;

  /// 8px — `cornerRadius.large`. The outer tier: prominent surfaces and
  /// overlays floating above the workbench.
  static const double cornerRadiusLarge = 8.0;

  /// 12px — `cornerRadius.xLarge`. Very prominent UI elements.
  static const double cornerRadiusXLarge = 12.0;

  /// 9999px — `cornerRadius.circle`. Fully rounded elements; the radius
  /// clamps to half the shorter side, so a short badge reads as a dot.
  static const double cornerRadiusCircle = 9999.0;

  // ==================== STROKE THICKNESS ====================

  /// 1px — `strokeThickness`. Base thickness for chrome borders and
  /// outlines (§spec:design-size-ladders).
  static const double strokeThickness = 1.0;

  // ==================== MODERN UI SURFACE TREATMENT ====================
  //
  // VS Code frames the side bars, bottom panel, editor and activity bar as
  // bordered, rounded cards separated by a gap (§spec:modern-ui-surfaces).
  // Values come from
  // [`layoutService.ts`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/services/layout/browser/layoutService.ts),
  // [`floatingPanels.css`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/browser/media/floatingPanels.css),
  // [`editorBorder.css`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/contrib/modernUI/browser/media/editorBorder.css),
  // [`activityBar.css`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/contrib/modernUI/browser/media/activityBar.css)
  // and
  // [`activitybarPart.ts`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/browser/parts/activitybar/activitybarPart.ts),
  // and are expressed through the ladders above wherever a step names them.
  // Read against VS Code 1.138.0.
  //
  // Every gutter here is consumed from the part's own layout allocation, so
  // the drag-resize arithmetic (§spec:resize-geometry) and the min/max floors
  // (§spec:layout-constants) keep measuring the quantities they always did.

  /// Gap between two adjacent cards at the default density. VS Code
  /// `layoutService.ts` `FLOATING_PANEL_MARGIN = 4`, published to CSS as
  /// `--modern-ui-floating-card-margin` (`spacing.size40`). Each card owns the
  /// gap on its leading edge, so a trailing edge carries one only where no
  /// card follows it.
  ///
  /// Distinct from [floatingCardPerimeter]: upstream resolves the gap through
  /// `getFloatingPanelMargin` and the perimeter through
  /// `getFloatingPanelOuterMargin`, though compact closes both.
  static const double floatingCardGap = spacingSize40;

  /// The same gap at the compact density: closed, so adjacent cards meet
  /// edge-to-edge. VS Code `layoutService.ts`
  /// `COMPACT_FLOATING_PANEL_MARGIN = 0`, published as
  /// `--modern-ui-floating-card-margin` (`spacing.sizeNone`).
  static const double compactFloatingCardGap = spacingNone;

  /// Gutter a card reserves on an edge that faces window chrome rather than
  /// another card — the cluster's perimeter — at the default density. VS Code
  /// `layoutService.ts` `getFloatingPanelOuterMargin` resolves
  /// `FLOATING_PANEL_MARGIN` here, published to CSS as
  /// `--modern-ui-floating-card-outer-margin` (`spacing.size40`).
  ///
  /// Equal to [floatingCardGap] at the default density. The two are separate
  /// constants because they measure different quantities, which upstream
  /// resolves through separate functions, not because they differ today.
  static const double floatingCardPerimeter = spacingSize40;

  /// The same gutter at the compact density: closed, so the cluster meets the
  /// window chrome edge-to-edge. VS Code `layoutService.ts`
  /// `COMPACT_FLOATING_PANEL_OUTER_MARGIN = 0`; `floatingPanels.css` sets
  /// `--modern-ui-floating-card-outer-margin` and
  /// `--modern-ui-floating-card-statusbar-margin` to `spacing.sizeNone`.
  static const double compactFloatingCardPerimeter = spacingNone;

  /// Corner radius of a floating card at the default density. Both
  /// `floatingPanels.css` and `editorBorder.css` round every card at
  /// `cornerRadius.large` — the outer tier, since a card is a prominent
  /// surface rather than a control.
  static const double floatingCardRadius = cornerRadiusLarge;

  /// The same radius at the compact density: squared, so the parts meet
  /// edge-to-edge. `floatingPanels.css` sets `border-radius: 0` on every
  /// compact card and `editorBorder.css` does the same for the editor frame.
  static const double compactFloatingCardRadius = 0.0;

  /// Icon-column width inside the activity bar card. VS Code
  /// `activitybarPart.ts` `FLOATING_ACTIVITYBAR_WIDTH = 36`, published as
  /// `--activity-bar-width` and applied to every `.action-item`.
  static const double activityBarRailWidth = 36.0;

  /// Space inside the activity bar card beside the icon column — the rail's
  /// own horizontal padding, doubled. VS Code `activitybarPart.ts`
  /// `FLOATING_LANE = 8` / `--modern-ui-activitybar-lane` (`spacing.size80`).
  /// Independent of the cluster perimeter, so the icons keep their inset
  /// whatever the gutter is.
  static const double activityBarLane = spacingSize80;

  /// The same lane at the compact density. VS Code `activitybarPart.ts`
  /// `FLOATING_COMPACT_LANE = 4`, published as `--modern-ui-activitybar-lane`
  /// (`spacing.size40`) from the `.modern-ui-compact .part.activitybar` rule.
  static const double compactActivityBarLane = spacingSize40;

  /// Height of one activity bar item. VS Code `activitybarPart.ts`
  /// `FLOATING_ACTION_HEIGHT = 36`.
  static const double activityBarItemHeight = 36.0;

  /// Vertical gap between two adjacent activity bar items. VS Code
  /// `activitybarPart.ts` `FLOATING_ACTION_GAP = 8`, published as
  /// `--activity-bar-action-gap` (`spacing.size80`) so the stylesheet and the
  /// overflow computation cannot drift apart.
  static const double activityBarItemGap = spacingSize80;

  /// The same item gap at the compact density. VS Code `activitybarPart.ts`
  /// `FLOATING_COMPACT_ACTION_GAP = 4` (`spacing.size40`), tightening the
  /// rail's rhythm to match the closed card gaps. The item *height* does not
  /// change: `FLOATING_COMPACT_ACTIVITYBAR_WIDTH` and `COMPACT_ACTION_HEIGHT`
  /// belong to the activity bar's own size setting (`_isCompact`), not to the
  /// Modern UI density.
  static const double compactActivityBarItemGap = spacingSize40;

  /// Side of the filled background behind an active or hovered activity bar
  /// icon. `activityBar.css` sizes it
  /// `calc(var(--activity-bar-action-height) - 4px)`.
  static const double activityBarItemIndicatorSize =
      activityBarItemHeight - spacingSize40;

  /// Corner radius of that background. `activityBar.css` rounds it at
  /// `cornerRadius.small` — the controls tier, since the indicator marks an
  /// interactable target rather than a surface.
  static const double activityBarItemIndicatorRadius = cornerRadiusSmall;

  /// Inset from the activity bar card's content box to the icon column, on
  /// every side, at the default density. `floatingPanels.css` centres the
  /// column with `calc((var(--modern-ui-activitybar-lane) - 2px) / 2)` — the
  /// lane less the card's two strokes, halved. Taking the strokes off before
  /// halving is what keeps the icons optically centred instead of a pixel off.
  /// A density that narrows the lane calls [iconInsetForLane] instead.
  static const double activityBarIconInset =
      (activityBarLane - 2 * strokeThickness) / 2;

  /// Margin above the activity bar's item column and below its trailing zone,
  /// on top of [activityBarIconInset]. VS Code
  /// [`padding.css`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/workbench/contrib/modernUI/browser/media/padding.css)
  /// gives the vertical rail's `.composite-bar` a `margin-top` and its trailing
  /// `:last-child` a `margin-bottom` of
  /// `calc(var(--vscode-spacing-size20) + var(--vscode-strokeThickness))`, so
  /// the icons sit consistently above the window edge and line up with the pane
  /// header margins (§spec:modern-ui-surfaces). The rule is not
  /// density-qualified, so both densities carry it.
  ///
  /// Upstream's own comment above those two rules says "a 4px bottom margin",
  /// which its `calc` does not produce — 2 + 1 is 3. The declaration is the
  /// canon and the comment is stale; a re-audit reading the prose alone would
  /// move this to 4 and diverge (§spec:layout-constants-canon).
  static const double activityBarZoneMargin = spacingSize20 + strokeThickness;

  /// [activityBarIconInset] for an arbitrary lane, so a density that narrows
  /// the lane derives its inset from the same rule rather than restating it.
  static double iconInsetForLane(double lane) =>
      (lane - 2 * strokeThickness) / 2;

  /// The rail's whole allocation for an arbitrary lane — the icon column, the
  /// lane beside it, and the cluster's [perimeter] gutter (VS Code
  /// `ActivitybarPart.floatingHorizontalGutter`, which adds
  /// `getFloatingPanelOuterMargin` to the lane). At the default lane and
  /// perimeter this resolves to [activityBarWidth], which stays a literal
  /// because upstream states it as one.
  static double railWidthForLane(
    double lane, {
    double perimeter = floatingCardPerimeter,
  }) => activityBarRailWidth + lane + perimeter;

  // ==================== BUTTONS ====================

  /// The controls tier as a `BorderRadius`. Every all-corners surface on that
  /// tier — pane headers, status bar items, notification buttons — composes the
  /// same shape from [cornerRadiusSmall], so it is named once
  /// here. The ladder itself stays scalar because upstream assigns tiers per
  /// corner (§spec:design-size-ladders); this is the all-corners case that
  /// every current call site actually wants, and `BorderRadius.circular` is
  /// not a const constructor, so composing it inline allocates per rebuild.
  static const BorderRadius controlsRadius = BorderRadius.all(
    Radius.circular(cornerRadiusSmall),
  );

  /// The outer tier as a `BorderRadius` — the shape a prominent surface takes:
  /// a workbench card, or a notification card under the Modern UI treatment.
  /// Named here for the same reason as [controlsRadius]
  /// (§spec:design-size-ladders).
  static const BorderRadius outerRadius = BorderRadius.all(
    Radius.circular(cornerRadiusLarge),
  );

  /// Button shape — applied to the app-level Material button themes
  /// (Filled/Text, §spec:chrome-material-theming). De-pills Material 3's
  /// default `StadiumBorder` to match VS Code's rectangular buttons. A
  /// button is an interactable control, so it takes the controls tier;
  /// upstream's `button.css` renders `.monaco-text-button` at the same 4px.
  static const RoundedRectangleBorder buttonShape = RoundedRectangleBorder(
    borderRadius: controlsRadius,
  );

  /// 32px — button height. VS Code's `.monaco-button` is a compact
  /// ~26-28px control, but this shell targets more button-heavy UIs than
  /// VS Code, so it trades a little density for a less cramped label;
  /// Material 3's button family defaults to 40px in a 48px tap target. The
  /// §spec:chrome-material-theming button themes set this as the minimum height with
  /// `MaterialTapTargetSize.shrinkWrap` so the rendered button matches the
  /// shell's density rather than Material's touch sizing. Single source of
  /// truth — every chrome-themed button moves together when it changes.
  static const double buttonHeight = 32;

  /// Button horizontal padding. VS Code's `button.css` pads
  /// `.monaco-text-button` `4px 8px`; height is governed by [buttonHeight],
  /// so the vertical component is zero (§spec:design-size-ladders).
  static const EdgeInsets buttonPadding = EdgeInsets.symmetric(
    horizontal: spacingSize80,
  );

  /// Dropdown field horizontal padding. VS Code's
  /// [`selectBox.css`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/base/browser/ui/selectBox/selectBox.css)
  /// insets a select's label `8px` from its leading edge; the trailing
  /// chevron takes its own slot, so only the leading value carries over,
  /// mirrored for balance (§spec:design-size-ladders). It matches
  /// [buttonPadding] in value but not in role, so a button change does not
  /// move the field.
  static const EdgeInsets selectBoxPadding = EdgeInsets.symmetric(
    horizontal: spacingSize80,
  );

  /// Text input padding. VS Code's
  /// [`inputBox.css`](https://github.com/microsoft/vscode/blob/1.147.0/src/vs/base/browser/ui/inputbox/inputBox.css)
  /// pads `.monaco-inputbox > .ibwrapper > .input` `4px 6px`. The chrome's
  /// text field theme (§spec:chrome-material-theming) sets it as the
  /// content padding of a stock `TextField`.
  static const EdgeInsets inputBoxPadding = EdgeInsets.symmetric(
    horizontal: spacingSize60,
    vertical: spacingSize40,
  );

  /// Popup menu row height. VS Code's
  /// [`menu.ts`](https://github.com/microsoft/vscode/blob/1.138.0/src/vs/base/browser/ui/menu/menu.ts)
  /// sizes `.monaco-menu .monaco-action-bar.vertical .action-menu-item` at
  /// 24px. Material's `MenuItemButton` defaults far taller, so the
  /// §spec:chrome-material-theming menu themes set this as the row's minimum
  /// height with `MaterialTapTargetSize.shrinkWrap`.
  static const double menuRowHeight = 24;

  /// Popup menu row horizontal inset. The same rule carries `margin: 0 4px`,
  /// which the panel supplies as horizontal padding so each row's rounded
  /// fill stops short of the panel edge.
  static const double menuRowInset = spacingSize40;

  /// Popup menu panel vertical padding. `.monaco-action-bar.vertical` pads
  /// `4px 0`, so the first and last rows clear the panel's rounded corners.
  static const double menuPanelVerticalPadding = spacingSize40;

  /// 300px — welcome-view button width cap (§spec:structural-primitives).
  /// VS Code's `welcomeView.css` caps `.monaco-button` at `max-width: 300px`;
  /// a welcome button stretches full width in a narrow pane and centers at
  /// this cap in a wider one.
  static const double viewWelcomeButtonMaxWidth = 300.0;

  // ==================== NOTIFICATION CENTER (§spec:notification-center) ====================

  /// 450px — notification card width. VS Code `notificationsToasts.ts`
  /// `MAX_WIDTH = 450`. Wide enough to fit a couple of action buttons
  /// on one row; matches VS Code's observable toast layout.
  static const double notificationCardWidth = 450.0;

  /// Gap between the notification stack and the workbench edge.
  @Deprecated(
    'Toasts sit notificationToastInset (or modernNotificationToastInset) '
    'from the edge. Unused by the host.',
  )
  static const double notificationStackInset = spacingSize160;

  /// Vertical gap between cards in the stack.
  @Deprecated(
    'Toasts sit notificationToastGap (or modernNotificationToastGap) apart. '
    'Unused by the host.',
  )
  static const double notificationStackGap = spacingSize80;

  /// Visible card budget of the toast-stack API.
  @Deprecated('Use notificationToastsMaxVisible. Unused by the host.')
  static const int notificationMaxVisible = 5;

  /// Auto-dismiss duration of the toast-stack API.
  @Deprecated(
    'Toasts time out per severity: notificationToastTimeoutInfo, '
    'notificationToastTimeoutWarning, notificationToastTimeoutError. '
    'Unused by the host.',
  )
  static const Duration notificationAutoDismissDuration = Duration(seconds: 6);

  /// 3 — the most toasts on screen at once, and the most that may arrive in
  /// one [notificationToastsSpamInterval]. VS Code `notificationsToasts.ts`
  /// `MAX_NOTIFICATIONS = 3`.
  static const int notificationToastsMaxVisible = 3;

  /// 800ms — the window [notificationToastsMaxVisible] arrivals may toast in;
  /// later arrivals go to the center only. VS Code `notificationsToasts.ts`
  /// `SPAM_PROTECTION.interval = 800`.
  static const Duration notificationToastsSpamInterval = Duration(
    milliseconds: 800,
  );

  /// 0.618 — the share of the available height a stack of two or more
  /// toasts may take; a single toast may take all of it. VS Code
  /// `notificationsToasts.ts` `layoutContainer`.
  static const double notificationToastsStackHeightRatio = 0.618;

  /// 8px — the horizontal room a toast leaves each side of the window when
  /// it narrows below [notificationCardWidth]. VS Code
  /// `notificationsToasts.ts` `computeMaxDimensions`, `2 * 8`.
  static const double notificationToastsHorizontalPadding = spacingSize80;

  /// 12px — the vertical room taken off each end of the height toasts may
  /// fill. VS Code `notificationsToasts.ts` `computeMaxDimensions`, `2 * 12`.
  static const double notificationToastsVerticalPadding = spacingSize120;

  /// Info toast timeout. VS Code `notificationsToasts.ts` `PURGE_TIMEOUT`.
  static const Duration notificationToastTimeoutInfo = Duration(seconds: 10);

  /// Warning toast timeout. VS Code `notificationsToasts.ts` `PURGE_TIMEOUT`.
  static const Duration notificationToastTimeoutWarning = Duration(
    seconds: 12,
  );

  /// Error toast timeout. VS Code `notificationsToasts.ts` `PURGE_TIMEOUT`.
  static const Duration notificationToastTimeoutError = Duration(seconds: 15);

  /// 300ms — a toast slides up and fades in over this, ease-out. VS Code
  /// `notificationsToasts.css` `transition: transform 300ms ease-out,
  /// opacity 300ms ease-out`.
  static const Duration notificationToastAnimationDuration = Duration(
    milliseconds: 300,
  );

  /// 7px — a toast's distance from the right edge and above the status bar.
  /// VS Code `notificationsToasts.css` places the container 3px in
  /// (`bottom: 25px; /* 22px status bar height + 3px */`) and gives each
  /// toast a 4px margin.
  static const double notificationToastInset = 7.0;

  /// 8px — [notificationToastInset] under Modern UI. VS Code
  /// `notificationsDialogs.css` aligns toasts with the center at
  /// `spacing-size80` from the right and `spacing-size360` (a 28px status
  /// bar plus 8px) from the bottom.
  static const double modernNotificationToastInset = spacingSize80;

  /// 8px — the gap between stacked toasts: two 4px toast margins. VS Code
  /// `notificationsToasts.css` `.notification-toast { margin: 4px }`.
  static const double notificationToastGap = spacingSize80;

  /// 4px — [notificationToastGap] under Modern UI, which drops the bottom
  /// margin of every toast but the last. VS Code `notificationsDialogs.css`.
  static const double modernNotificationToastGap = spacingSize40;

  /// 4px — progress bar track height inside a notification card.
  static const double notificationProgressBarHeight = 4.0;

  /// 400px — the tallest the notification center's list grows, beneath its
  /// header. The center is [notificationCardWidth] wide at most. VS Code
  /// `notificationsCenter.ts` `MAX_DIMENSIONS = new Dimension(450, 400)`.
  /// The center sits where a toast does: [notificationToastInset], or
  /// [modernNotificationToastInset] under Modern UI, from the right and
  /// above the status bar (`notificationsCenter.css` `right: 7px;
  /// bottom: 29px`, `notificationsDialogs.css` 8px and 36px).
  static const double notificationCenterMaxHeight = 400.0;

  /// 35px — the notification center header. VS Code
  /// `notificationsCenter.css` `.notifications-center-header { height: 35px }`.
  static const double notificationCenterHeaderHeight = 35.0;

  /// 42px — a collapsed notification row in the center, and the details row
  /// an expanded one adds. VS Code `notificationsViewer.ts`
  /// `DEFAULT_NOTIFICATION_ROW_HEIGHT = 42`.
  static const double notificationRowHeight = 42.0;

  /// 34px — [notificationRowHeight] under Modern UI. VS Code
  /// `notificationsViewer.ts` `COMPACT_NOTIFICATION_ROW_HEIGHT = 34`, which
  /// `modernUI.contribution.ts` applies.
  static const double modernNotificationRowHeight = 34.0;

  /// 22px — the line height of a notification row's message, icon and
  /// toolbar. VS Code `notificationsList.css` `line-height: 22px`.
  static const double notificationRowLineHeight = 22.0;

  /// 5px — the horizontal padding of a notification row, the inset of its
  /// details row, the margin either side of its buttons and the trailing
  /// padding of the center header. VS Code `notificationsList.css`
  /// `padding: 10px 5px`, `padding-left: 5px`, `margin: 4px 5px`, and
  /// `notificationsCenter.css` `padding-right: 5px`.
  static const double notificationRowInset = 5.0;
}
