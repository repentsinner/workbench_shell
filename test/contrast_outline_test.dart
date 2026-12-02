import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/src/contrast_outline.dart';

void main() {
  const box = Rect.fromLTWH(0, 0, 40, 20);
  const red = Color(0xFFFF0000);

  int contours(Path path) => path.computeMetrics().length;

  group('ContrastOutlineBorder.strokePath (§spec:high-contrast)', () {
    test('a solid outline is one closed contour', () {
      final path = ContrastOutlineBorder.strokePath(
        RRect.fromRectAndRadius(box, Radius.zero),
        ContrastOutlineStyle.solid,
      );
      expect(contours(path), 1);
      expect(path.computeMetrics().single.isClosed, isTrue);
    });

    test('dashed and dotted outlines break the perimeter into segments', () {
      final rrect = RRect.fromRectAndRadius(box, Radius.zero);
      const perimeter = 2 * (40 + 20);
      final dashed = ContrastOutlineBorder.strokePath(
        rrect,
        ContrastOutlineStyle.dashed,
      );
      final dotted = ContrastOutlineBorder.strokePath(
        rrect,
        ContrastOutlineStyle.dotted,
      );
      const dashPeriod =
          ContrastOutlineBorder.dashLength + ContrastOutlineBorder.dashGap;
      const dotPeriod =
          ContrastOutlineBorder.dotLength + ContrastOutlineBorder.dotGap;
      expect(contours(dashed), (perimeter / dashPeriod).ceil());
      expect(contours(dotted), (perimeter / dotPeriod).ceil());
      expect(contours(dotted), greaterThan(contours(dashed)));
    });
  });

  group('ContrastOutlineBorder geometry', () {
    test('offset follows CSS outline-offset: negative draws inside', () {
      const inside = ContrastOutlineBorder(color: red, offset: -5);
      // A 1px stroke centred 4.5px in from each edge covers the band 4–5px
      // inside the box, as `outline: 1px; outline-offset: -5px` does.
      expect(inside.outlineRRect(box).outerRect, box.deflate(4.5));
      const flush = ContrastOutlineBorder(color: red, offset: -1);
      expect(flush.outlineRRect(box).outerRect, box.deflate(0.5));
      const outside = ContrastOutlineBorder(color: red);
      expect(outside.outlineRRect(box).outerRect, box.inflate(0.5));
    });

    test('copyWith keeps the outline and replaces the side', () {
      const border = ContrastOutlineBorder(
        color: red,
        style: ContrastOutlineStyle.dashed,
        offset: -1,
      );
      final copy = border.copyWith(side: const BorderSide(color: red));
      expect(copy.color, red);
      expect(copy.style, ContrastOutlineStyle.dashed);
      expect(copy.offset, -1);
      expect(copy.side.color, red);
      expect(copy, isNot(border));
    });
  });

  group('ContrastOutline widget', () {
    testWidgets('draws nothing without a colour', (tester) async {
      await tester.pumpWidget(
        const ContrastOutline(color: null, child: SizedBox(width: 10)),
      );
      expect(find.byType(DecoratedBox), findsNothing);
    });

    testWidgets('paints the outline over its child', (tester) async {
      await tester.pumpWidget(
        const Center(
          child: ContrastOutline(
            color: red,
            style: ContrastOutlineStyle.dashed,
            child: SizedBox(width: 40, height: 20),
          ),
        ),
      );
      final box = tester.widget<DecoratedBox>(find.byType(DecoratedBox));
      expect(box.position, DecorationPosition.foreground);
      final shape = (box.decoration as ShapeDecoration).shape;
      expect(shape, isA<ContrastOutlineBorder>());
      expect(
        (shape as ContrastOutlineBorder).style,
        ContrastOutlineStyle.dashed,
      );
      expect(
        find.byType(DecoratedBox),
        paints..path(color: red, style: PaintingStyle.stroke),
      );
    });
  });
}
