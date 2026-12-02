import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import 'codicons.dart';
import 'composite_bar_overflow.dart';
import 'connected_tab_indicator.dart';
import 'layout_constants.dart';
import 'theming/hover_style.dart';
import 'workbench_badge.dart';
import 'workbench_panel.dart';
import 'workbench_surface_treatment.dart';
import 'workbench_theme.dart';
import 'workbench_view_menu.dart';

/// Descriptor for one tab in a [WorkbenchTabbedPanel].
///
/// Apps build the descriptor list and pass it to the primitive. The
/// primitive owns the [TabController], the tab strip, the close
/// button, header spacing, and the tab content area; the descriptor
/// only carries identity, label string, optional badge, and the
/// content builder.
///
/// **Canonical rendering**. The tab strip renders the label the host supplies
/// (§spec:chrome-typography-canon); base VS Code uppercases it. Hosts that
/// want a badge supply [workbenchBadge] (a count, an icon, or progress); the
/// shell paints it inline after the label in `panelTitleBadge.*`, or in the
/// severity colours for a warning or error icon (§spec:activity-bar-badges).
/// There is no widget escape hatch.
@immutable
class WorkbenchPanelTab {
  /// Stable id used by hosts to focus a tab via
  /// [WorkbenchTabbedPanel.onRegisterFocusTab].
  final String id;

  /// Tab label, rendered in the casing the host supplies
  /// (§spec:chrome-typography-canon).
  final String label;

  /// Earlier count-only badge. Rendered when [workbenchBadge] is null.
  @Deprecated(
    'Use workbenchBadge. This field will be removed in the next major '
    'release.',
  )
  // ignore: deprecated_member_use_from_same_package
  final PanelTabBadge? badge;

  /// Optional badge rendered inline after the label
  /// (§spec:activity-bar-badges).
  final WorkbenchBadge? workbenchBadge;

  /// The badge the tab renders: [workbenchBadge], else the deprecated
  /// [badge].
  // ignore: deprecated_member_use_from_same_package
  WorkbenchBadge? get effectiveBadge => workbenchBadge ?? badge;

  /// Builds the body for this tab. Called once per build cycle the
  /// tab is laid out — the primitive does not cache the result.
  final WidgetBuilder contentBuilder;

  const WorkbenchPanelTab({
    required this.id,
    required this.label,
    required this.contentBuilder,
    @Deprecated(
      'Use workbenchBadge. This parameter will be removed in the next '
      'major release.',
    )
    this.badge,
    this.workbenchBadge,
  });
}

/// Tabbed bottom-panel chrome primitive.
///
/// Owns the [TabController] and renders:
///
/// 1. A [TabBar] of the tab labels (with optional inline badges), moving the
///    tabs that do not fit into a "…" Additional Views menu.
/// 2. A trailing close button that fires [onTogglePanel].
/// 3. A [TabBarView] hosting each descriptor's content.
///
/// Tab strip colors and indicator come from [WorkbenchTheme]
/// (`tabBarLabelColor`, `tabBarUnselectedLabelColor`,
/// `tabBarIndicatorColor`, `tabBarDividerColor`); the panel
/// background uses `panelBackground`. The host installs the theme
/// extension on the surrounding [ThemeData] — the primitive does not
/// patch [Theme] locally.
/// Insets that centre the treatment's tab indicator in a [stripHeight] band:
/// `tabs.css` gives the indicator a fixed height and anchors it to the item's
/// middle, which in a flex row is the band's spare space split evenly
/// (§spec:modern-ui-surfaces).
EdgeInsets _indicatorPadding(double stripHeight) {
  final spare =
      (stripHeight - WorkbenchLayoutConstants.panelTabIndicatorHeight) / 2;
  return EdgeInsets.symmetric(
    horizontal: WorkbenchLayoutConstants.panelTabIndicatorInset,
    vertical: spare < 0 ? 0 : spare,
  );
}

/// Keys the painted band behind the panel's connected tab strip
/// (§spec:modern-ui-surfaces).
@visibleForTesting
const Key connectedTabStripKey = ValueKey('workbench-connected-tab-strip');

/// Keys the rule between two adjacent inactive panel tabs
/// (§spec:modern-ui-surfaces).
@visibleForTesting
const Key panelTabDividerKey = ValueKey('workbench-panel-tab-divider');

/// Space [TabBar] reserves under each tab for the base treatment's underline;
/// the framework's own default, kept so that layout is unchanged.
const double _underlineIndicatorWeight = 2;

class WorkbenchTabbedPanel extends StatefulWidget {
  /// Tabs in display order. Must be non-empty.
  final List<WorkbenchPanelTab> tabs;

  /// Tab id to focus on first frame. Falls back to the first tab if
  /// the id is null or unknown.
  final String? initialTabId;

  /// Invoked when the close button is pressed.
  final VoidCallback onTogglePanel;

  /// Notified whenever the active tab changes (and once after init,
  /// after the first frame, so hosts can mirror state — e.g. for the
  /// View menu).
  final ValueChanged<String>? onActiveTabChanged;

  /// Receives a callback the host can invoke to focus a tab by id.
  /// Useful for keyboard shortcuts and View menu items.
  final void Function(ValueChanged<String> focusById)? onRegisterFocusTab;

  /// Tooltip on the close button.
  final String closeButtonTooltip;

  const WorkbenchTabbedPanel({
    super.key,
    required this.tabs,
    required this.onTogglePanel,
    this.initialTabId,
    this.onActiveTabChanged,
    this.onRegisterFocusTab,
    this.closeButtonTooltip = 'Hide Panel',
  }) : assert(
         tabs.length > 0,
         'WorkbenchTabbedPanel requires at least one tab',
       );

  @override
  State<WorkbenchTabbedPanel> createState() => _WorkbenchTabbedPanelState();
}

class _WorkbenchTabbedPanelState extends State<WorkbenchTabbedPanel>
    with TickerProviderStateMixin {
  // ignore: avoid-late-keyword
  late TabController _tabController;

  /// Keys on the offstage copies of each tab that measure its natural width
  /// for the overflow computation (§spec:activity-bar-overflow).
  List<GlobalKey> _measureKeys = const [];

  /// Natural width of each tab, from the last measurement.
  List<double>? _tabWidths;

  /// Width the strip gives its tabs and the "…" item, from the last layout.
  double _available = double.infinity;

  /// Indices of the tabs the strip shows; the rest overflow. Null shows all.
  Set<int>? _visible;

  void _syncMeasureKeys() {
    if (_measureKeys.length == widget.tabs.length) return;
    _measureKeys = [for (final _ in widget.tabs) GlobalKey()];
    _tabWidths = null;
    _visible = null;
  }

  /// Reads the measured tab widths after layout and recomputes which tabs fit,
  /// as `compositeBar.ts` does for the panel by measuring each item
  /// (`recomputeSizes`). A change rebuilds the strip once; an unchanged result
  /// rebuilds nothing.
  void _reconcileOverflow() {
    if (!mounted) return;
    final widths = <double>[];
    for (final key in _measureKeys) {
      final box = key.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      widths.add(box.size.width);
    }
    final indices = [for (var i = 0; i < widths.length; i++) i];
    final shown = compositeBarVisibleItems<int>(
      items: indices,
      active: _tabController.index,
      sizeOf: (i) => widths[i],
      limit: _available,
      overflowActionSize: WorkbenchLayoutConstants.panelOverflowActionWidth,
    ).toSet();
    final visible = shown.length == widths.length ? null : shown;
    final sameVisible =
        (visible == null && _visible == null) ||
        (visible != null &&
            _visible != null &&
            visible.length == _visible!.length &&
            visible.containsAll(_visible!));
    final sameWidths =
        _tabWidths != null && listEquals(_tabWidths, widths);
    if (sameVisible && sameWidths) return;
    setState(() {
      _visible = visible;
      _tabWidths = widths;
    });
  }

  /// Controller index that should be active for the current tab list.
  ///
  /// Honors [WorkbenchTabbedPanel.initialTabId] — which the host
  /// re-passes as its preserved active id on every build — falling back
  /// to [fallback] (clamped) when the id is null or no longer present.
  int _resolvedIndex(int fallback) {
    final id = widget.initialTabId;
    if (id != null) {
      final index = widget.tabs.indexWhere((t) => t.id == id);
      if (index >= 0) return index;
    }
    return fallback.clamp(0, widget.tabs.length - 1);
  }

  static bool _sameTabIds(
    List<WorkbenchPanelTab> a,
    List<WorkbenchPanelTab> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: widget.tabs.length,
      initialIndex: _resolvedIndex(0),
      vsync: this,
    );
    _tabController.addListener(_onTabChanged);

    widget.onRegisterFocusTab?.call(_focusById);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onActiveTabChanged?.call(widget.tabs[_tabController.index].id);
    });
  }

  @override
  void didUpdateWidget(covariant WorkbenchTabbedPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_sameTabIds(oldWidget.tabs, widget.tabs)) return;

    // The tab set changed (length, reorder, or swap). Re-seed the active
    // index from the host's preserved id so the rendered tab stays aligned
    // with the host's active-tab / PanelLifecycle focus state.
    final desiredIndex = _resolvedIndex(_tabController.index);

    if (oldWidget.tabs.length != widget.tabs.length) {
      _tabController.removeListener(_onTabChanged);
      _tabController.dispose();
      _tabController = TabController(
        length: widget.tabs.length,
        initialIndex: desiredIndex,
        vsync: this,
      );
      _tabController.addListener(_onTabChanged);
      // Constructing a controller does not fire the listener; notify the
      // host after the frame so it learns the active id when the
      // previously active tab was removed.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onActiveTabChanged?.call(widget.tabs[_tabController.index].id);
      });
    } else if (_tabController.index != desiredIndex) {
      // Same length but the active id moved position (reorder/swap).
      // Realign the retained controller; this fires _onTabChanged, which
      // re-emits the active id to the host.
      _tabController.index = desiredIndex;
    }
  }

  void _onTabChanged() {
    widget.onActiveTabChanged?.call(widget.tabs[_tabController.index].id);
    // The active tab never overflows, so a new active tab may change the set.
    if (_visible != null && !_visible!.contains(_tabController.index)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reconcileOverflow());
      setState(() {});
    }
  }

  void _focusById(String id) {
    final index = widget.tabs.indexWhere((t) => t.id == id);
    if (index < 0) return;
    if (_tabController.index != index) {
      _tabController.animateTo(index);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.workbenchTheme;
    // One read of the treatment for the whole strip: the title tier, the tab
    // labels and the strip's own inset all turn on it.
    final modernUI = WorkbenchSurfaceTreatment.of(context);
    // The strip's own title tier and its tab labels are different roles: the
    // treatment raises the part title to semiBold and leaves the composite
    // bar's labels regular (§spec:chrome-typography-canon).
    final tabLabel = WorkbenchSurfaceTreatment.panelTabLabelStyleFor(
      modernUI,
      theme,
    );
    final stripInset = WorkbenchSurfaceTreatment.panelTitleInsetFor(modernUI);
    final stripHeight = WorkbenchSurfaceTreatment.partTitleHeightFor(modernUI);
    _syncMeasureKeys();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reconcileOverflow());
    final visible = _visible;
    bool isShown(int i) => visible == null || visible.contains(i);
    int previousShown(int i) {
      for (var j = i - 1; j >= 0; j--) {
        if (isShown(j)) return j;
      }
      return -1;
    }

    final tabPadding = modernUI
        ? WorkbenchLayoutConstants.connectedPaneTabPadding
        : WorkbenchLayoutConstants.panelTabPadding;
    final Widget tabBar = TabBar(
      controller: _tabController,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      // Each tab pads its own label, so the box the hover fill insets from is
      // the whole tab, as the indicator's is.
      labelPadding: EdgeInsets.zero,
      // TabBar reserves `indicatorWeight` under every tab for an underline.
      // The connected cap spans the whole band instead, so reserving it would
      // lift the label off the band's middle.
      indicatorWeight: modernUI ? 0 : _underlineIndicatorWeight,
      labelColor: theme.tabBarLabelColor,
      unselectedLabelColor: theme.tabBarUnselectedLabelColor,
      labelStyle: tabLabel.copyWith(color: theme.tabBarLabelColor),
      unselectedLabelStyle: tabLabel.copyWith(
        color: theme.tabBarUnselectedLabelColor,
      ),
      dividerColor: theme.tabBarDividerColor,
      // Suppress Material's hover/focus/pressed overlay box; the
      // §spec:tab-strip-canon canon is a label-colour transition with no
      // background overlay.
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      // The treatment opens the active tab into the panel as a connected cap:
      // `connectedPaneTabs.css` pins the checked item's indicator to all four
      // edges of the item and fills it with `panel.background`
      // (§spec:modern-ui-surfaces). Base VS Code keeps the underline. Both take
      // the tab's own box, so the two branches differ only in what they paint.
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: modernUI
          ? ConnectedTabIndicator(
              fill: theme.panelBackground,
              stroke: theme.modernPanelBorder,
              capRadius: WorkbenchLayoutConstants.connectedTabCapRadius,
              shoulderRadius:
                  WorkbenchLayoutConstants.connectedTabShoulderRadius,
              topOutset: WorkbenchLayoutConstants.strokeThickness,
            )
          : UnderlineTabIndicator(
              borderSide: BorderSide(color: theme.tabBarIndicatorColor),
            ),
      tabs: [
        for (var i = 0; i < widget.tabs.length; i++)
          // An overflowing tab keeps its slot in the controller and the view,
          // but takes no width on the strip.
          Tab(
            child: !isShown(i)
                ? const SizedBox.shrink()
                : _HoverableTabLabel(
                  controller: _tabController,
                  tabIndex: i,
                  previousTabIndex: previousShown(i),
                  activeColor: modernUI
                      ? theme.panelTabActiveForeground
                      : theme.tabBarLabelColor,
                  inactiveColor: theme.tabBarUnselectedLabelColor,
                  // Hover tints inactive labels toward the active-tab text
                  // colour (the panelTitle.activeForeground accent), not the
                  // selection underline. The selection underline is a "this
                  // is the active tab" signal, while hover is "if you click
                  // this tab will become active" — visually closer to the
                  // active text colour.
                  inactiveHoverColor: modernUI
                      ? theme.panelTabHoverForeground
                      : theme.tabBarLabelColor,
                  inactiveHoverBackground: modernUI
                      ? theme.panelTabHoverBackground
                      : null,
                  hoverInset: modernUI
                      ? _indicatorPadding(stripHeight)
                      : EdgeInsets.zero,
                  horizontalPadding: tabPadding,
                  dividerColor: modernUI ? theme.tabDivider : null,
                  child: _buildTabLabel(context, widget.tabs[i], modernUI),
                  ),
          ),
      ],
    );

    final Widget closeButton = IconButton(
      icon: const Icon(
        Codicons.close,
        size: WorkbenchLayoutConstants.iconMd,
      ),
      color: theme.descriptionForeground,
      // Hover paints from the shell's own token, not from the host's icon
      // button theme (§spec:hover-canon).
      style: toolbarHoverStyle(theme, foreground: theme.descriptionForeground),
      tooltip: widget.closeButtonTooltip,
      onPressed: widget.onTogglePanel,
      padding: const EdgeInsets.all(WorkbenchLayoutConstants.spacingSize40),
      constraints: const BoxConstraints(
        minWidth: WorkbenchLayoutConstants.iconXl,
        minHeight: WorkbenchLayoutConstants.iconXl,
      ),
    );

    // Single `.part > .title` container — 32px under the treatment, 35px
    // without it; the Row flex-centres its children vertically, and the
    // strip's own inset is the container's padding — one widget, matching the
    // side bar heading (§spec:modern-ui-surfaces).
    Widget strip = Container(
      height: stripHeight,
      padding: stripInset,
      child: Stack(
        children: [
          // Offstage copies of every tab at its natural width: laid out, never
          // painted, hit-tested or read by semantics. Their sizes drive the
          // overflow computation.
          Offstage(
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              maxWidth: double.infinity,
              child: DefaultTextStyle(
                style: tabLabel,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < widget.tabs.length; i++)
                      Padding(
                        key: _measureKeys[i],
                        padding: EdgeInsets.symmetric(horizontal: tabPadding),
                        child: _buildTabLabel(
                          context,
                          widget.tabs[i],
                          modernUI,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    _available = constraints.maxWidth;
                    if (visible == null) return tabBar;
                    // The strip packs its shown tabs and follows them with
                    // the "…" item, as upstream's action bar does.
                    final widths = _tabWidths!;
                    var shownWidth = 0.0;
                    for (final i in visible) {
                      shownWidth += widths[i];
                    }
                    final room =
                        constraints.maxWidth -
                        WorkbenchLayoutConstants.panelOverflowActionWidth;
                    return Row(
                      children: [
                        SizedBox(
                          width: shownWidth.clamp(0.0, room < 0 ? 0.0 : room),
                          child: tabBar,
                        ),
                        _buildOverflow(context, theme, visible),
                      ],
                    );
                  },
                ),
              ),
              closeButton,
            ],
          ),
        ],
      ),
    );
    if (modernUI) {
      // The connected strip paints its own band and the separator the
      // shoulders meet, beneath every tab; the active cap then covers the
      // separator where it opens into the panel.
      strip = CustomPaint(
        key: connectedTabStripKey,
        painter: _ConnectedStripPainter(
          background: theme.connectedTabStripBackground,
          separator: theme.modernPanelBorder,
        ),
        child: strip,
      );
    }

    return ColoredBox(
      color: theme.panelBackground,
      child: Column(
        children: [
          strip,
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                for (final t in widget.tabs)
                  _KeepAliveTabContent(builder: t.contentBuilder),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The panel strip's "…" Additional Views item and its menu: the
  /// overflowing tabs in strip order, the active one marked, a number badge's count
  /// appended as " (n)" (`compositeBarActions.ts`). Upstream reserves
  /// `overflowActionSize: 44` for it (`panelPart.ts`).
  Widget _buildOverflow(
    BuildContext context,
    WorkbenchTheme theme,
    Set<int> visible,
  ) {
    return SizedBox(
      width: WorkbenchLayoutConstants.panelOverflowActionWidth,
      child: Theme(
        data: workbenchMenuThemeData(context),
        child: MenuAnchor(
          menuChildren: [
            for (var i = 0; i < widget.tabs.length; i++)
              if (!visible.contains(i))
                RadioMenuButton<bool>(
                  value: true,
                  groupValue: _tabController.index == i,
                  onChanged: (_) => _focusById(widget.tabs[i].id),
                  child: Text(
                    additionalViewsEntryLabel(
                      widget.tabs[i].label,
                      widget.tabs[i].effectiveBadge,
                    ),
                  ),
                ),
          ],
          builder: (context, controller, _) => IconButton(
            icon: const Icon(
              Codicons.more,
              size: WorkbenchLayoutConstants.iconMd,
            ),
            color: theme.descriptionForeground,
            style: toolbarHoverStyle(
              theme,
              foreground: theme.descriptionForeground,
            ),
            tooltip: additionalViewsLabel,
            padding: const EdgeInsets.all(
              WorkbenchLayoutConstants.spacingSize40,
            ),
            constraints: const BoxConstraints(
              minWidth: WorkbenchLayoutConstants.iconXl,
              minHeight: WorkbenchLayoutConstants.iconXl,
            ),
            onPressed: () =>
                controller.isOpen ? controller.close() : controller.open(),
          ),
        ),
      ),
    );
  }

  /// Canonical tab label: the host's string plus an optional badge inline
  /// after it (`paneCompositePart.css` `.badge { margin-left: 2px }`). The
  /// treatment renders the label `capitalize` and upstream's own strings are
  /// already cased, so the shell transforms nothing; base VS Code uppercases
  /// (§spec:chrome-typography-canon). A badge's description reaches the tab's
  /// tooltip and semantics label (`compositeBarActions.ts` `computeTitle`).
  Widget _buildTabLabel(
    BuildContext context,
    WorkbenchPanelTab tab,
    bool modernUI,
  ) {
    final label = WorkbenchSurfaceTreatment.titleCasing(context, tab.label);
    final badge = tab.effectiveBadge;
    if (badge == null) {
      return Text(label);
    }
    final title = workbenchBadgeTitle(tab.label, badge);
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        const SizedBox(width: WorkbenchLayoutConstants.panelBadgeGap),
        WorkbenchBadgeView(
          badge: badge,
          surface: WorkbenchBadgeSurface.panelTab,
          modernUI: modernUI,
        ),
      ],
    );
    if (title == tab.label) return row;
    return Tooltip(
      message: title,
      child: Semantics(
        label: title,
        excludeSemantics: true,
        child: row,
      ),
    );
  }
}

/// Wraps each [TabBarView] child so its `State` survives tab switches.
/// Without this, switching tabs disposes the inactive tab's content
/// `State` and discards anything held there (timers, scroll positions,
/// fetched data). VS Code keeps panel content alive across tab
/// switches; the shell does the same so consumer content can rely on
/// `PanelLifecycle` for pause-on-blur instead of re-initializing every
/// switch.
class _KeepAliveTabContent extends StatefulWidget {
  const _KeepAliveTabContent({required this.builder});

  final WidgetBuilder builder;

  @override
  State<_KeepAliveTabContent> createState() => _KeepAliveTabContentState();
}

class _KeepAliveTabContentState extends State<_KeepAliveTabContent>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.builder(context);
  }
}

/// Wraps a tab's label widget with hover-aware label colouring.
///
/// VS Code's panel tab strip tints an inactive tab's label to the
/// active-tab indicator colour on pointer hover. The active tab's
/// label is unchanged. Implemented as a per-tab [MouseRegion] —
/// pointer enter/exit drives the local `_hovering` flag without
/// disturbing the surrounding `TabBar` hover machinery (which is
/// otherwise suppressed via `overlayColor`).
class _HoverableTabLabel extends StatefulWidget {
  final TabController controller;
  final int tabIndex;

  /// Index of the nearest tab before this one that the strip shows, or -1.
  /// Overflowing tabs take no width, so the divider tracks this neighbour.
  final int previousTabIndex;
  final Color activeColor;
  final Color inactiveColor;
  final Color inactiveHoverColor;

  /// Fill a hovered inactive tab paints behind its label, in the same shape
  /// the active tab's indicator takes — `tabs.css` gives both the composite
  /// bar's `active-item-indicator`, one on `.checked` and one on `:hover`
  /// (§spec:modern-ui-surfaces). Null off the treatment, where hover is a
  /// label-colour change only (§spec:tab-strip-canon).
  final Color? inactiveHoverBackground;

  /// Insets the hover fill to the indicator's shape, so a hovered tab and an
  /// active one mark the same box.
  final EdgeInsets hoverInset;

  /// Inline padding around the label. The connected style widens it
  /// (§spec:modern-ui-surfaces).
  final double horizontalPadding;

  /// Colour of the rule on this tab's leading edge, drawn only while neither
  /// this tab nor the one before it is active, as `connectedPaneTabs.css`
  /// shows `.tab-divider`. Null off the treatment, which draws none.
  final Color? dividerColor;
  final Widget child;

  const _HoverableTabLabel({
    required this.controller,
    required this.tabIndex,
    required this.previousTabIndex,
    required this.activeColor,
    required this.inactiveColor,
    required this.inactiveHoverColor,
    required this.inactiveHoverBackground,
    required this.hoverInset,
    required this.horizontalPadding,
    required this.dividerColor,
    required this.child,
  });

  @override
  State<_HoverableTabLabel> createState() => _HoverableTabLabelState();
}

class _HoverableTabLabelState extends State<_HoverableTabLabel> {
  bool _hovering = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant _HoverableTabLabel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    // Active-state changes flip the resolved label colour even
    // without a hover event; rebuild so the wrapper paints with the
    // right colour for the new active index.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isActive = widget.controller.index == widget.tabIndex;
    final color = isActive
        ? widget.activeColor
        : (_hovering ? widget.inactiveHoverColor : widget.inactiveColor);
    final Widget label = DefaultTextStyle.merge(
      style: TextStyle(color: color),
      child: IconTheme.merge(
        data: IconThemeData(color: color),
        child: widget.child,
      ),
    );
    // The active tab's fill is the TabBar's own indicator, so only a hovered
    // *inactive* tab paints one here — the two would otherwise stack. The
    // fill sits behind the label at the indicator's box and never enters the
    // layout, so hovering moves no label (`tabs.css` changes only the
    // indicator's colour on `:hover`).
    final fill = widget.inactiveHoverBackground;
    final active = widget.controller.index;
    final divider = widget.dividerColor;
    final showDivider =
        divider != null &&
        widget.previousTabIndex >= 0 &&
        active != widget.tabIndex &&
        active != widget.previousTabIndex;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: SizedBox(
        height: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (_hovering && !isActive && fill != null)
              Positioned.fill(
                child: Padding(
                  padding: widget.hoverInset,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: WorkbenchLayoutConstants.controlsRadius,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.horizontalPadding,
              ),
              child: label,
            ),
            if (showDivider)
              Positioned(
                key: panelTabDividerKey,
                left: 0,
                width: WorkbenchLayoutConstants.strokeThickness,
                height: WorkbenchLayoutConstants.paneTabDividerHeight,
                child: ColoredBox(color: divider),
              ),
          ],
        ),
      ),
    );
  }
}

/// The connected strip's own band and the separator along its bottom edge.
/// `connectedPaneTabs.css` paints both on `.title.has-composite-bar`: the
/// strip colour as a background image and the separator as a one-stroke inset
/// shadow, so tabs paint over both (§spec:modern-ui-surfaces).
class _ConnectedStripPainter extends CustomPainter {
  const _ConnectedStripPainter({
    required this.background,
    required this.separator,
  });

  final Color background;
  final Color separator;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = background)
      ..drawRect(
        Rect.fromLTWH(
          0,
          size.height - WorkbenchLayoutConstants.strokeThickness,
          size.width,
          WorkbenchLayoutConstants.strokeThickness,
        ),
        Paint()..color = separator,
      );
  }

  @override
  bool shouldRepaint(_ConnectedStripPainter oldDelegate) =>
      oldDelegate.background != background ||
      oldDelegate.separator != separator;
}
