import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/src/connected_tab_indicator.dart';
import 'package:workbench_shell/src/layout_constants.dart';

/// Geometry of the connected cap (§spec:modern-ui-surfaces), read from
/// `connectedPaneTabs.css` at VS Code 1.148.0.
void main() {
  const fill = Color(0xFF181818);
  const stroke = Color(0xFF505050);
  const indicator = ConnectedTabIndicator(
    fill: fill,
    stroke: stroke,
    capRadius: WorkbenchLayoutConstants.connectedPaneTabCapRadius,
    shoulderRadius: WorkbenchLayoutConstants.connectedPaneTabShoulderRadius,
  );
  const tab = Size(80, 32);
  const shoulder = WorkbenchLayoutConstants.connectedPaneTabShoulderRadius;

  void Function(Canvas) paintAt(double left) =>
      (canvas) => indicator
          .createBoxPainter(() {})
          .paint(canvas, Offset(left, 0), const ImageConfiguration(size: tab));

  group('a cap after the first tab', () {
    const left = 100.0;
    const right = left + 80;
    final bottom = tab.height;

    test('flares into concave shoulders on both sides', () {
      expect(
        paintAt(left),
        paints..path(
          color: fill,
          includes: [
            const Offset(left + 40, 16),
            // Just outside the cap, on the separator row: inside a shoulder.
            Offset(left - 1, bottom - 1),
            Offset(right + 1, bottom - 1),
          ],
          excludes: [
            // Above the shoulder the strip shows through.
            Offset(left - 1, bottom - shoulder - 3),
            Offset(right + 1, bottom - shoulder - 3),
            // Outside the shoulder's reach.
            Offset(left - shoulder - 1, bottom - 1),
          ],
        ),
      );
    });

    test('rounds its top corners at the cap radius', () {
      expect(
        paintAt(left),
        paints..path(
          color: fill,
          includes: [const Offset(left + 40, 0.5)],
          excludes: [const Offset(left + 0.5, 0.5)],
        ),
      );
    });

    test('outlines itself in the stroke colour', () {
      expect(
        paintAt(left),
        paints
          ..path(color: fill)
          ..path(color: stroke, style: PaintingStyle.stroke),
      );
    });
  });

  group('the first cap', () {
    test('runs square to the frame with no leading shoulder', () {
      // `connectedPaneTabs.css` drops the first checked item's left border,
      // its top-left radius and its `::before` shoulder: the card frame owns
      // that edge.
      expect(
        paintAt(0),
        paints..path(
          color: fill,
          includes: [const Offset(0.5, 0.5), Offset(81, tab.height - 1)],
          excludes: [Offset(-1, tab.height - 1)],
        ),
      );
    });
  });

  test('equality follows the four inputs', () {
    expect(
      indicator,
      const ConnectedTabIndicator(
        fill: fill,
        stroke: stroke,
        capRadius: WorkbenchLayoutConstants.connectedPaneTabCapRadius,
        shoulderRadius: WorkbenchLayoutConstants.connectedPaneTabShoulderRadius,
      ),
    );
    expect(
      indicator,
      isNot(
        const ConnectedTabIndicator(
          fill: stroke,
          stroke: stroke,
          capRadius: WorkbenchLayoutConstants.connectedPaneTabCapRadius,
          shoulderRadius:
              WorkbenchLayoutConstants.connectedPaneTabShoulderRadius,
        ),
      ),
    );
  });
}
