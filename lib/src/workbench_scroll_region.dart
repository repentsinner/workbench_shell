import 'package:material_ui/material_ui.dart';
import 'package:meta/meta.dart';

import 'layout_constants.dart';
import 'theming/scrollbar_style.dart';
import 'workbench_surface_treatment.dart';
import 'workbench_theme.dart';

/// A shell-owned vertical scroll region: VS Code's scrollable element around
/// [child] (§spec:scrollbars).
///
/// The scrollbar takes [workbenchScrollbarTheme] for the treatment in force,
/// whether or not the host composed the chrome onto its `ThemeData`. Once the
/// region scrolls away from its top, a `scrollbar.shadow` strip lines its top
/// edge, as upstream's `useShadows` does. The ambient scroll behaviour's own
/// scrollbar is turned off so the region draws one, not two.
@internal
class WorkbenchScrollRegion extends StatefulWidget {
  /// The content that scrolls.
  final Widget child;

  const WorkbenchScrollRegion({super.key, required this.child});

  /// Identifies the top-edge shadow, for tests.
  @visibleForTesting
  static const Key shadowKey = Key('workbench-scroll-region-shadow');

  @override
  State<WorkbenchScrollRegion> createState() => _WorkbenchScrollRegionState();
}

class _WorkbenchScrollRegionState extends State<WorkbenchScrollRegion> {
  final ScrollController _controller = ScrollController();
  bool _scrolled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _onMetrics(ScrollMetricsNotification notification) {
    _update(notification.metrics);
    return false;
  }

  bool _onScroll(ScrollNotification notification) {
    _update(notification.metrics);
    return false;
  }

  void _update(ScrollMetrics metrics) {
    final scrolled = metrics.pixels > metrics.minScrollExtent;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.workbenchTheme;
    final modernUI = WorkbenchSurfaceTreatment.of(context);
    return ScrollbarTheme(
      data: workbenchScrollbarTheme(theme, modernUI: modernUI),
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: _onMetrics,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Scrollbar(
                    controller: _controller,
                    child: SingleChildScrollView(
                      controller: _controller,
                      child: widget.child,
                    ),
                  ),
                ),
                if (_scrolled)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: WorkbenchLayoutConstants.scrollbarShadowHeight,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        key: WorkbenchScrollRegion.shadowKey,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              theme.scrollbarShadow,
                              theme.scrollbarShadow.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
