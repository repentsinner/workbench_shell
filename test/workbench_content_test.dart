import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/src/workbench_surface_treatment.dart';
import 'package:workbench_shell/workbench_shell.dart';

import 'test_theme.dart';

/// Build a collapsible pane through the library-internal seam the container
/// uses (§spec:view-stack). The public constructor renders a non-collapsible
/// standalone pane; collapsibility is container-derived, so collapse behavior
/// is exercised via [WorkbenchViewPane.inContainer], the same seam
/// [WorkbenchViewContainer] drives.
WorkbenchViewPane _collapsiblePane({
  required String title,
  required Widget child,
  bool initiallyExpanded = true,
  bool? expanded,
  ValueChanged<bool>? onExpandedChanged,
  String? infoTooltip,
  List<Widget> actions = const [],
  bool actionsAlwaysVisible = false,
  Key? key,
}) {
  return WorkbenchViewPane.inContainer(
    key: key,
    title: title,
    collapsible: true,
    initiallyExpanded: initiallyExpanded,
    expanded: expanded,
    onExpandedChanged: onExpandedChanged,
    infoTooltip: infoTooltip,
    actions: actions,
    actionsAlwaysVisible: actionsAlwaysVisible,
    child: child,
  );
}

void main() {
  group('WorkbenchViewPane', () {
    testWidgets('renders the host casing at the pane-header tier', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
        ),
      );
      // §spec:chrome-typography-canon: `fontRamp.css` renders the pane header
      // `capitalize` at label1 semiBold, and upstream's own strings are
      // already cased — so the shell transforms nothing.
      final titleFinder = find.text('Hello');
      expect(titleFinder, findsOneWidget);
      expect(find.text('HELLO'), findsNothing);
      expect(find.text('body'), findsOneWidget);
      final textWidget = tester.widget<Text>(titleFinder);
      expect(textWidget.style, testWorkbenchTheme.sectionTitle);
    });

    testWidgets('renders every input casing verbatim', (tester) async {
      // Mixed-case, all-lower and already-upper inputs each render as the
      // host supplied them; the shell owns no casing transform
      // (§spec:chrome-typography-canon).
      await tester.pumpWidget(
        wrapWithTheme(
          const Column(
            children: [
              WorkbenchViewPane(title: 'mixed Case', child: SizedBox.shrink()),
              WorkbenchViewPane(title: 'all lower', child: SizedBox.shrink()),
              WorkbenchViewPane(title: 'ALREADY UP', child: SizedBox.shrink()),
            ],
          ),
        ),
      );
      expect(find.text('mixed Case'), findsOneWidget);
      expect(find.text('all lower'), findsOneWidget);
      expect(find.text('ALREADY UP'), findsOneWidget);
    });

    testWidgets('uppercases the title at the base tier with the treatment '
        'off', (tester) async {
      // Base VS Code's `paneview.css` is `text-transform: uppercase` at
      // 11px bold, which the treatment replaces (§spec:modern-ui-surfaces).
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchSurfaceTreatment(
            modernUI: false,
            child: WorkbenchViewPane(title: 'Hello', child: Text('body')),
          ),
        ),
      );
      final titleFinder = find.text('HELLO');
      expect(titleFinder, findsOneWidget);
      expect(find.text('Hello'), findsNothing);
      expect(
        tester.widget<Text>(titleFinder).style,
        testWorkbenchTheme.baseSectionTitle,
      );
    });

    testWidgets('renders info tooltip when provided', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchViewPane(
            title: 'Hello',
            infoTooltip: 'helpful',
            child: SizedBox.shrink(),
          ),
        ),
      );
      expect(find.byIcon(Codicons.info), findsOneWidget);
    });

    testWidgets('omits tooltip icon when null', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchViewPane(title: 'Hello', child: SizedBox.shrink()),
        ),
      );
      expect(find.byIcon(Codicons.info), findsNothing);
    });
  });

  group('WorkbenchViewPane disclosure', () {
    // §spec:section-disclosure: disclosure is opt-in and off by default.
    testWidgets(
      'non-collapsible pane renders body unconditionally with no chevron',
      (tester) async {
        await tester.pumpWidget(
          wrapWithTheme(
            const WorkbenchViewPane(title: 'Hello', child: Text('body')),
          ),
        );
        expect(find.text('body'), findsOneWidget);
        expect(find.byIcon(Codicons.chevronDown), findsNothing);
        expect(find.byIcon(Codicons.chevronRight), findsNothing);
      },
    );

    testWidgets('public constructor takes no host collapsible flag — pane is '
        'non-collapsible (§spec:section-disclosure)', (tester) async {
      // The default public constructor renders the standalone primitive:
      // body always shown, no chevron. Collapsibility is container-derived
      // (§spec:view-stack), never a host param. A `collapsible:` argument to
      // this constructor would not compile — analyze guards the absence.
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
        ),
      );
      expect(find.text('body'), findsOneWidget);
      expect(find.byIcon(Codicons.chevronDown), findsNothing);
      expect(find.byIcon(Codicons.chevronRight), findsNothing);
    });

    testWidgets('collapsible pane shows a leading chevron', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(title: 'Hello', child: const Text('body')),
        ),
      );
      // Expanded by default → downward chevron, body visible.
      expect(find.byIcon(Codicons.chevronDown), findsOneWidget);
      expect(find.text('body'), findsOneWidget);
    });

    testWidgets('header tap toggles body visibility and chevron orientation', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(title: 'Hello', child: const Text('body')),
        ),
      );
      expect(find.text('body'), findsOneWidget);
      expect(find.byIcon(Codicons.chevronDown), findsOneWidget);

      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();

      // Collapsed → body hidden, chevron points right.
      expect(find.text('body'), findsNothing);
      expect(find.byIcon(Codicons.chevronRight), findsOneWidget);
      expect(find.byIcon(Codicons.chevronDown), findsNothing);

      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();
      expect(find.text('body'), findsOneWidget);
      expect(find.byIcon(Codicons.chevronDown), findsOneWidget);
    });

    testWidgets('starts collapsed when initiallyExpanded is false', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(
            title: 'Hello',
            initiallyExpanded: false,
            child: const Text('body'),
          ),
        ),
      );
      expect(find.text('body'), findsNothing);
      expect(find.byIcon(Codicons.chevronRight), findsOneWidget);
    });

    testWidgets('keyboard Enter and Space toggle the pane', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(title: 'Hello', child: const Text('body')),
        ),
      );
      expect(find.text('body'), findsOneWidget);

      // The header toggle is an InkWell — focus it via traversal, then drive
      // activation through the keyboard (Enter/Space fire ActivateIntent on
      // the focused InkWell). Tab moves primary focus to the focusable header.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(primaryFocus, isNotNull);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('body'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text('body'), findsOneWidget);
    });

    testWidgets('collapsible header exposes Semantics(expanded:)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(title: 'Hello', child: const Text('body')),
        ),
      );
      // Expanded by default.
      expect(
        tester.getSemantics(find.text('Hello')),
        matchesSemantics(
          isButton: true,
          hasExpandedState: true,
          isExpanded: true,
          label: 'Hello',
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );

      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('Hello')),
        matchesSemantics(
          isButton: true,
          hasExpandedState: true,
          // isExpanded omitted — defaults to false, asserting collapsed.
          label: 'Hello',
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
          // The click focused the header (§spec:view-pane-focus): a pointer
          // tap takes focus as well as toggling.
          isFocused: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('controlled mode reflects expanded and fires callback', (
      tester,
    ) async {
      bool? reported;
      Widget build(bool expanded) => wrapWithTheme(
        _collapsiblePane(
          title: 'Hello',
          expanded: expanded,
          onExpandedChanged: (value) => reported = value,
          child: const Text('body'),
        ),
      );

      await tester.pumpWidget(build(true));
      expect(find.text('body'), findsOneWidget);

      // Tapping reports the requested next state but does not self-toggle:
      // the host drives the value.
      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();
      expect(reported, isFalse);
      // Still expanded because the host has not pushed a new value.
      expect(find.text('body'), findsOneWidget);

      // Host pushes the collapsed value → body hides.
      await tester.pumpWidget(build(false));
      await tester.pumpAndSettle();
      expect(find.text('body'), findsNothing);
      expect(find.byIcon(Codicons.chevronRight), findsOneWidget);
    });
  });

  group('WorkbenchViewPane header focus (§spec:view-pane-focus)', () {
    // The focus ring is a keyed DecoratedBox wrapping the header content.
    // Its border is theme.focusBorder while focused and transparent at rest,
    // a constant 1px width either way so focus never reflows the header.
    const ringKey = ValueKey('view-pane-header-focus-ring');

    Border ringBorder(WidgetTester tester) {
      final box = tester.widget<DecoratedBox>(find.byKey(ringKey));
      return (box.decoration as BoxDecoration).border! as Border;
    }

    Color ringColor(WidgetTester tester) => ringBorder(tester).top.color;

    /// Whether the header owns focus. The treatment's ring answers the keyboard
    /// only (§spec:modern-ui-surfaces), so a click's effect on focus is read
    /// from the focus system rather than from the ring.
    bool headerFocused(WidgetTester tester) =>
        viewPaneHeaderFocused(tester);

    testWidgets('a click focuses a collapsible header without ringing it', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(title: 'Hello', child: const Text('body')),
        ),
      );
      // At rest the ring is transparent (reserved, no layout shift).
      expect(ringColor(tester), Colors.transparent);
      expect(ringBorder(tester).top.width, 1.0);

      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();

      // The click took focus; the ring stayed down — upstream's
      // `keyboardFocusOnly` hides the outline on `:focus:not(:focus-visible)`.
      expect(headerFocused(tester), isTrue);
      expect(ringColor(tester), Colors.transparent);
      expect(ringBorder(tester).top.width, 1.0);
    });

    testWidgets('a header regaining focus from its own action rings again', (
      tester,
    ) async {
      // `:focus-visible` re-answers on every focus event, not once per subtree
      // episode. A header whose click left it unringed shall ring when the
      // keyboard brings focus back to it from an action inside it — the ring
      // reads the header's own focus, not the descendant-inclusive value that
      // reveals the action row (§spec:modern-ui-surfaces).
      // A non-collapsible pane: the tap focuses without toggling, so the
      // action stays in the tree and keeps its node attached.
      final actionFocus = FocusNode(debugLabel: 'header-action');
      addTearDown(actionFocus.dispose);
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchViewPane(
            title: 'Hello',
            actionsAlwaysVisible: true,
            actions: [
              Focus(
                focusNode: actionFocus,
                child: const SizedBox(width: 16, height: 16),
              ),
            ],
            child: const Text('body'),
          ),
        ),
      );

      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();
      expect(ringColor(tester), Colors.transparent, reason: 'clicked');

      // Focus moves into the header's own action, then back to the header.
      actionFocus.requestFocus();
      await tester.pumpAndSettle();
      expect(ringColor(tester), Colors.transparent, reason: 'action holds it');

      headerFocusNodeOf(tester).requestFocus();
      await tester.pumpAndSettle();
      expect(
        ringColor(tester),
        testWorkbenchTheme.focusBorder,
        reason: 'the header took focus back without a pointer',
      );
    });

    testWidgets('traversal rings the header a click left unringed', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
        ),
      );
      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();
      expect(ringColor(tester), Colors.transparent);

      // Blur, then reach the same header by keyboard: the ring paints.
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(headerFocused(tester), isTrue);
      expect(ringColor(tester), testWorkbenchTheme.focusBorder);
    });

    testWidgets('the base treatment rings a click too', (tester) async {
      // `keyboardFocusOnly` is the treatment's module; base VS Code paints its
      // focus outline on any focus (§spec:modern-ui-surfaces).
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
          modernUI: false,
        ),
      );
      expect(ringColor(tester), Colors.transparent);

      // Base `paneview.css` uppercases the header
      // (§spec:chrome-typography-canon).
      await tester.tap(find.text('HELLO'));
      await tester.pumpAndSettle();

      expect(ringColor(tester), testWorkbenchTheme.focusBorder);
    });

    testWidgets(
      'a click focuses a non-collapsible header',
      (tester) async {
        await tester.pumpWidget(
          wrapWithTheme(
            const WorkbenchViewPane(title: 'Hello', child: Text('body')),
          ),
        );
        expect(headerFocused(tester), isFalse);

        await tester.tap(find.text('Hello'));
        await tester.pumpAndSettle();

        expect(headerFocused(tester), isTrue);
      },
    );

    testWidgets('clicking a collapsible header focuses and toggles', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(title: 'Hello', child: const Text('body')),
        ),
      );
      expect(find.text('body'), findsOneWidget);

      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();

      // Focused and toggled (body hidden).
      expect(headerFocused(tester), isTrue);
      expect(find.text('body'), findsNothing);
    });

    testWidgets('the whole header band toggles, not just its glyphs', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(title: 'Hello', child: const Text('body')),
        ),
      );
      expect(find.text('body'), findsOneWidget);

      // The band is taller than the glyphs it holds, so this lands inside the
      // header but on no child. The header is opaque to hits across the whole
      // band; deferring to the child would leave that slack dead, and
      // TapRegion would read a click there as outside and drop header focus.
      final band = tester.getRect(find.byKey(viewPaneHeaderSurfaceKey).first);
      final title = tester.getRect(find.text('Hello'));
      expect(band.top, lessThan(title.top));
      await tester.tapAt(Offset(title.center.dx, band.top + 2));
      await tester.pumpAndSettle();

      expect(find.text('body'), findsNothing);
      expect(headerFocused(tester), isTrue);
    });

    testWidgets('clicking a non-collapsible header focuses without toggling', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
        ),
      );
      expect(find.text('body'), findsOneWidget);

      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();

      // Focused but body unaffected (a non-collapsible pane has no disclosure).
      expect(headerFocused(tester), isTrue);
      expect(find.text('body'), findsOneWidget);
    });

    testWidgets('ArrowLeft collapses and ArrowRight expands a focused '
        'collapsible header', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(title: 'Hello', child: const Text('body')),
        ),
      );
      // Focus via click (expanded panes toggle on click → re-expand for a
      // clean starting state).
      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();
      expect(find.text('body'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text('body'), findsOneWidget);

      // Right on an already-expanded pane is a no-op.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text('body'), findsOneWidget);

      // Left collapses.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('body'), findsNothing);

      // Left on an already-collapsed pane is a no-op.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('body'), findsNothing);
    });

    testWidgets('Enter and Space toggle a focused collapsible header', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(
            title: 'Hello',
            initiallyExpanded: false,
            child: const Text('body'),
          ),
        ),
      );
      // Focus a collapsed pane without toggling via keyboard traversal.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(find.text('body'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('body'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text('body'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('body'), findsOneWidget);
    });

    testWidgets(
      'per-pane keys are no-ops on a focused non-collapsible header',
      (tester) async {
        await tester.pumpWidget(
          wrapWithTheme(
            const WorkbenchViewPane(title: 'Hello', child: Text('body')),
          ),
        );
        await tester.tap(find.text('Hello'));
        await tester.pumpAndSettle();
        expect(headerFocused(tester), isTrue);

        // None of these touch the always-shown body — and none throw.
        for (final key in [
          LogicalKeyboardKey.arrowLeft,
          LogicalKeyboardKey.arrowRight,
          LogicalKeyboardKey.enter,
          LogicalKeyboardKey.space,
        ]) {
          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
          expect(find.text('body'), findsOneWidget);
        }
      },
    );

    testWidgets('the ring uses theme.focusBorder specifically', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(ringColor(tester), equals(testWorkbenchTheme.focusBorder));
      // Sanity: focusBorder is not transparent, so the assertion is meaningful.
      expect(testWorkbenchTheme.focusBorder, isNot(Colors.transparent));
    });
  });

  group('WorkbenchViewPane header actions', () {
    // §spec:section-header-actions: actions are host-supplied widgets the
    // shell only places and reveals — hidden until hover/focus, only while
    // expanded, hidden entirely when collapsed, with an always-visible
    // opt-in. Activating an action does not toggle the pane.
    const actionKey = Key('pane-action');
    final actionWidget = IconButton(
      key: actionKey,
      icon: const Icon(Symbols.refresh_rounded),
      onPressed: () {},
    );

    // Drive a synthetic mouse hover onto the header center.
    Future<TestGesture> hoverHeader(WidgetTester tester) async {
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.text('Hello')));
      await tester.pumpAndSettle();
      return gesture;
    }

    testWidgets('empty actions renders the header unchanged', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
        ),
      );
      // No actions supplied → no IconButton, header is title-only.
      expect(find.byType(IconButton), findsNothing);
      expect(find.text('Hello'), findsOneWidget);
      expect(find.text('body'), findsOneWidget);
    });

    testWidgets('actions hidden by default without hover', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchViewPane(
            title: 'Hello',
            actions: [actionWidget],
            child: const Text('body'),
          ),
        ),
      );
      expect(find.byKey(actionKey), findsNothing);
    });

    testWidgets('actions appear on header hover while expanded', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchViewPane(
            title: 'Hello',
            actions: [actionWidget],
            child: const Text('body'),
          ),
        ),
      );
      expect(find.byKey(actionKey), findsNothing);
      await hoverHeader(tester);
      expect(find.byKey(actionKey), findsOneWidget);
    });

    testWidgets('actions appear on header focus via traversal', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchViewPane(
            title: 'Hello',
            actions: [actionWidget],
            child: const Text('body'),
          ),
        ),
      );
      expect(find.byKey(actionKey), findsNothing);
      // Tab moves primary focus onto the header's focus scope, revealing the
      // actions (no hover involved).
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(primaryFocus, isNotNull);
      expect(find.byKey(actionKey), findsOneWidget);
    });

    testWidgets('actions hidden entirely when collapsed even while hovered', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(
            title: 'Hello',
            initiallyExpanded: false,
            actions: [actionWidget],
            child: const Text('body'),
          ),
        ),
      );
      // Collapsed: hovering the header must not reveal the actions.
      await hoverHeader(tester);
      expect(find.byKey(actionKey), findsNothing);
    });

    testWidgets('always-visible mode shows actions without hover', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchViewPane(
            title: 'Hello',
            actionsAlwaysVisible: true,
            actions: [actionWidget],
            child: const Text('body'),
          ),
        ),
      );
      expect(find.byKey(actionKey), findsOneWidget);
    });

    testWidgets('always-visible actions still hide when collapsed', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(
            title: 'Hello',
            initiallyExpanded: false,
            actionsAlwaysVisible: true,
            actions: [actionWidget],
            child: const Text('body'),
          ),
        ),
      );
      // Always-visible is gated on expansion: a collapsed pane hides actions.
      expect(find.byKey(actionKey), findsNothing);
    });

    testWidgets('tapping an action runs its callback and does not toggle', (
      tester,
    ) async {
      var tapped = 0;
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(
            title: 'Hello',
            actionsAlwaysVisible: true,
            actions: [
              IconButton(
                key: actionKey,
                icon: const Icon(Symbols.refresh_rounded),
                onPressed: () => tapped++,
              ),
            ],
            child: const Text('body'),
          ),
        ),
      );
      // Expanded with the action shown.
      expect(find.text('body'), findsOneWidget);
      expect(find.byKey(actionKey), findsOneWidget);

      await tester.tap(find.byKey(actionKey));
      await tester.pumpAndSettle();

      // The action ran; the pane stayed expanded (tap did not bubble to the
      // header toggle).
      expect(tapped, 1);
      expect(find.text('body'), findsOneWidget);
      expect(find.byIcon(Codicons.chevronDown), findsOneWidget);
    });

    testWidgets('header layout order: twisty -> title -> infoTooltip -> '
        'actions', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _collapsiblePane(
            title: 'Hello',
            infoTooltip: 'meta',
            actionsAlwaysVisible: true,
            actions: [actionWidget],
            child: const Text('body'),
          ),
        ),
      );
      final twistyX = tester
          .getCenter(find.byIcon(Codicons.chevronDown))
          .dx;
      final titleX = tester.getCenter(find.text('Hello')).dx;
      final infoX = tester.getCenter(find.byIcon(Codicons.info)).dx;
      final actionX = tester.getCenter(find.byKey(actionKey)).dx;
      expect(twistyX, lessThan(titleX));
      expect(titleX, lessThan(infoX));
      expect(infoX, lessThan(actionX));
    });

    testWidgets("action vertical center matches the title's", (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchViewPane(
            title: 'Hello',
            actionsAlwaysVisible: true,
            actions: [actionWidget],
            child: const Text('body'),
          ),
        ),
      );
      final titleY = tester.getCenter(find.text('Hello')).dy;
      final actionY = tester.getCenter(find.byKey(actionKey)).dy;
      expect((titleY - actionY).abs(), lessThan(1.0));
    });

    testWidgets('actions appear while the pointer is over the pane body', (
      tester,
    ) async {
      // paneview.css reveals on `.pane:hover`, so the whole pane — body
      // included — is the hover target, not only the header.
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchViewPane(
            title: 'Hello',
            actions: [actionWidget],
            child: const SizedBox(height: 100, child: Text('body')),
          ),
        ),
      );
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.text('body')));
      await tester.pumpAndSettle();
      expect(find.byKey(actionKey), findsOneWidget);

      // Leaving the pane hides them again.
      await gesture.moveTo(const Offset(799, 599));
      await tester.pumpAndSettle();
      expect(find.byKey(actionKey), findsNothing);
    });

    testWidgets('actions appear while focus is within the pane body', (
      tester,
    ) async {
      // paneview.css reveals on `.pane:focus-within`: a focused control in
      // the body reveals the header actions.
      final bodyNode = FocusNode(debugLabel: 'body control');
      addTearDown(bodyNode.dispose);
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchViewPane(
            title: 'Hello',
            actions: [actionWidget],
            child: Focus(focusNode: bodyNode, child: const Text('body')),
          ),
        ),
      );
      expect(find.byKey(actionKey), findsNothing);
      bodyNode.requestFocus();
      await tester.pumpAndSettle();
      expect(find.byKey(actionKey), findsOneWidget);

      bodyNode.unfocus();
      await tester.pumpAndSettle();
      expect(find.byKey(actionKey), findsNothing);
    });

    testWidgets('body hover does not tint the header', (tester) async {
      // The Modern UI hover tint stays on `.pane-header:hover`
      // (paneHeaders.css); only the action reveal widens to the pane.
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchViewPane(
            title: 'Hello',
            child: SizedBox(height: 100, child: Text('body')),
          ),
        ),
      );
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.text('body')));
      await tester.pumpAndSettle();
      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find.byKey(viewPaneHeaderSurfaceKey).first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, isNull);
    });

    testWidgets('a long title truncates with an ellipsis on one line', (
      tester,
    ) async {
      // paneviewlet.css: `h3.title { white-space: nowrap; text-overflow:
      // ellipsis; overflow: hidden }`.
      const longTitle = 'A very long pane title that cannot fit the header';
      await tester.pumpWidget(
        wrapWithTheme(
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 120,
              child: WorkbenchViewPane(title: longTitle, child: Text('body')),
            ),
          ),
        ),
      );
      final title = tester.widget<Text>(find.text(longTitle));
      expect(title.maxLines, 1);
      expect(title.softWrap, isFalse);
      expect(title.overflow, TextOverflow.ellipsis);
      expect(
        tester.getSize(find.byKey(viewPaneHeaderSurfaceKey)).height,
        WorkbenchLayoutConstants.viewPaneHeaderHeight,
      );
    });
  });

  group('WorkbenchViewPane header chrome (§spec:modern-ui-surfaces)', () {
    // VS Code's Modern UI pane-header treatment. `paneHeaders.css` replaces the
    // full-width header border with a short inset rule, rounds the header at
    // the controls tier and tints it with `list.hoverBackground` on hover;
    // `padding.css` insets the header box from the pane edge. The band and rule
    // colors still come from the nullable sideBarSectionHeader.background /
    // sideBarSectionHeader.border tokens, each suppressed when null.
    const band = Color(0xFF181818);
    const rule = Color(0xFF2B2B2B);
    const inset = WorkbenchLayoutConstants.spacingSize40;

    WorkbenchTheme themeWith({Color? background, Color? border}) {
      final colors = <String, Color>{};
      if (background != null) {
        colors['sideBarSectionHeader.background'] = background;
      }
      if (border != null) colors['sideBarSectionHeader.border'] = border;
      return WorkbenchTheme.fromVscodeColorMap(
        VscodeColorMap(name: 'Header', baseType: 'vs-dark', colors: colors),
      );
    }

    Widget wrapWith(WorkbenchTheme theme, Widget child) {
      return MaterialApp(
        theme: ThemeData.dark().copyWith(extensions: [theme]),
        home: Scaffold(body: child),
      );
    }

    Finder surface() => find.byKey(viewPaneHeaderSurfaceKey);

    BoxDecoration surfaceDecoration(WidgetTester tester) {
      return tester.widget<DecoratedBox>(surface().first).decoration
          as BoxDecoration;
    }

    testWidgets('rounds the header at the controls tier and matches its '
        'surface at rest', (tester) async {
      await tester.pumpWidget(
        wrapWith(
          themeWith(background: band, border: rule),
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
        ),
      );
      final decoration = surfaceDecoration(tester);
      // Modern UI overrides `sideBarSectionHeader.background` with the
      // surface the header sits on, so the header reads as part of the side
      // bar body rather than a tinted strip. Painting nothing lets that
      // surface through, whatever the theme sets the band token to.
      expect(decoration.color, isNull);
      expect(
        decoration.borderRadius,
        BorderRadius.circular(WorkbenchLayoutConstants.cornerRadiusSmall),
      );
      // The separator is no longer a full-width border on the header box.
      expect(decoration.border, isNull);
    });

    testWidgets('draws the separator as a short inset rule at the header top', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWith(
          themeWith(background: band, border: rule),
          const SizedBox(
            width: 300,
            child: WorkbenchViewPane(title: 'Hello', child: Text('body')),
          ),
        ),
      );
      final ruleFinder = find.byKey(viewPaneHeaderRuleKey);
      expect(ruleFinder, findsOneWidget);
      expect(tester.widget<ColoredBox>(ruleFinder).color, rule);

      final ruleRect = tester.getRect(ruleFinder);
      final headerRect = tester.getRect(surface().first);
      expect(ruleRect.height, WorkbenchLayoutConstants.strokeThickness);
      expect(ruleRect.top, closeTo(headerRect.top, 0.5));
      // Inset from both ends of the header box rather than spanning it.
      expect(ruleRect.left - headerRect.left, closeTo(inset, 0.5));
      expect(headerRect.right - ruleRect.right, closeTo(inset, 0.5));
    });

    testWidgets('insets the header box from the pane edge', (tester) async {
      await tester.pumpWidget(
        wrapWith(
          themeWith(background: band, border: rule),
          const SizedBox(
            width: 300,
            child: WorkbenchViewPane(title: 'Hello', child: Text('body')),
          ),
        ),
      );
      final paneRect = tester.getRect(find.byType(WorkbenchViewPane));
      final headerRect = tester.getRect(surface().first);
      expect(headerRect.left - paneRect.left, closeTo(inset, 0.5));
      expect(paneRect.right - headerRect.right, closeTo(inset, 0.5));
    });

    testWidgets('the first pane in a stack draws no rule', (tester) async {
      await tester.pumpWidget(
        wrapWith(
          themeWith(background: band, border: rule),
          const WorkbenchViewPane.inContainer(
            title: 'Hello',
            collapsible: true,
            showTopRule: false,
            child: Text('body'),
          ),
        ),
      );
      expect(find.byKey(viewPaneHeaderRuleKey), findsNothing);
      // Nothing paints at rest either way — only the separator is suppressed.
      expect(surfaceDecoration(tester).color, isNull);
    });

    testWidgets('tints the header on hover with list.hoverBackground', (
      tester,
    ) async {
      final theme = themeWith(background: band, border: rule);
      await tester.pumpWidget(
        wrapWith(
          theme,
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
        ),
      );
      expect(surfaceDecoration(tester).color, isNull);

      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.text('Hello')));
      await tester.pumpAndSettle();

      expect(surfaceDecoration(tester).color, theme.listHoverBackground);

      await gesture.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(surfaceDecoration(tester).color, isNull);
    });

    testWidgets('body sits flush under the header (no top inset)', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWith(
          themeWith(background: band, border: rule),
          const WorkbenchViewPane(title: 'Hello', child: Text('BODY')),
        ),
      );
      // VS Code's `.pane-body` has no top inset: the body's top is flush with
      // the header band's bottom (§spec:view-stack), not a gap below it.
      // Measured, not recomputed from the header constant: a vertical inset
      // added inside the band would leave a real gap this test could not see.
      final headerBottom = tester
          .getRect(find.byKey(viewPaneHeaderSurfaceKey).first)
          .bottom;
      final bodyTop = tester.getTopLeft(find.text('BODY')).dy;
      expect(bodyTop - headerBottom, closeTo(0, 0.5));
    });

    testWidgets('non-collapsible header drops the twisty and indents its '
        'title 8px', (tester) async {
      await tester.pumpWidget(
        wrapWith(
          themeWith(background: band, border: rule),
          const WorkbenchViewPane(title: 'Static', child: Text('b')),
        ),
      );
      // paneviewlet.css hides `.not-collapsible .twisty-container` and gives
      // the title `margin-left: 8px`, after padding.css's leading
      // `spacing-size40` header padding.
      final surfaceX = tester.getTopLeft(surface()).dx;
      final titleX = tester.getTopLeft(find.text('Static')).dx;
      expect(
        titleX - surfaceX,
        closeTo(
          WorkbenchLayoutConstants.spacingSize40 +
              WorkbenchLayoutConstants.spacingSize80,
          0.5,
        ),
      );
    });

    testWidgets('header sits at the pane-header height (rule absorbed)', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWith(
          themeWith(background: band, border: rule),
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
        ),
      );
      // The header occupies exactly the canonical pane-header height, the
      // inset rule drawn within it — not height + 1.
      expect(
        tester.getSize(surface().first).height,
        WorkbenchLayoutConstants.viewPaneHeaderHeight,
      );
    });

    testWidgets('suppresses the band when background token is null', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWith(
          themeWith(border: rule),
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
        ),
      );
      expect(surfaceDecoration(tester).color, isNull);
      expect(find.byKey(viewPaneHeaderRuleKey), findsOneWidget);
    });

    testWidgets('keeps the canonical height when both tokens are null', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWith(
          themeWith(),
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
        ),
      );
      // Neither token paints — but the header height is the treatment's, not
      // the row's intrinsic height, so a stack measures the same either way.
      expect(surfaceDecoration(tester).color, isNull);
      expect(find.byKey(viewPaneHeaderRuleKey), findsNothing);
      expect(
        tester.getSize(surface().first).height,
        WorkbenchLayoutConstants.viewPaneHeaderHeight,
      );
      expect(find.text('Hello'), findsOneWidget);
      expect(find.text('body'), findsOneWidget);
    });

    testWidgets('the focus ring clears the inset rule', (tester) async {
      await tester.pumpWidget(
        wrapWith(
          themeWith(background: band, border: rule),
          const WorkbenchViewPane(title: 'Hello', child: Text('body')),
        ),
      );
      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();

      // Upstream negates the smallest spacing step as the focus outline's
      // offset so the ring's top stroke clears the separator above it.
      final ringRect = tester.getRect(find.byKey(viewPaneHeaderFocusRingKey));
      final headerRect = tester.getRect(surface().first);
      const offset = WorkbenchLayoutConstants.spacingSize20;
      expect(ringRect.left - headerRect.left, closeTo(offset, 0.5));
      expect(ringRect.top - headerRect.top, closeTo(offset, 0.5));
      expect(headerRect.right - ringRect.right, closeTo(offset, 0.5));
      expect(headerRect.bottom - ringRect.bottom, closeTo(offset, 0.5));
    });
  });

  group('WorkbenchViewWelcome', () {
    testWidgets('renders all paragraphs and buttons', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchViewWelcome(
            paragraphs: const ['First paragraph.', 'Second paragraph.'],
            buttons: [
              FilledButton(onPressed: () {}, child: const Text('Do It')),
              FilledButton(onPressed: () {}, child: const Text('Or This')),
            ],
          ),
        ),
      );
      expect(find.text('First paragraph.'), findsOneWidget);
      expect(find.text('Second paragraph.'), findsOneWidget);
      expect(find.text('Do It'), findsOneWidget);
      expect(find.text('Or This'), findsOneWidget);
    });

    testWidgets('caps button width at viewWelcomeButtonMaxWidth when the '
        'parent is wider', (tester) async {
      const buttonKey = Key('welcome-button');
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 600,
            child: WorkbenchViewWelcome(
              paragraphs: const ['A paragraph.'],
              buttons: [
                FilledButton(
                  key: buttonKey,
                  onPressed: () {},
                  child: const Text('Wide'),
                ),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(buttonKey)).width,
        WorkbenchLayoutConstants.viewWelcomeButtonMaxWidth,
      );
    });

    testWidgets('stretches a button to full width when the parent is '
        'narrower than the cap', (tester) async {
      const buttonKey = Key('welcome-button');
      const paneWidth = 200.0;
      await tester.pumpWidget(
        wrapWithTheme(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: paneWidth,
              child: WorkbenchViewWelcome(
                paragraphs: const ['A paragraph.'],
                buttons: [
                  FilledButton(
                    key: buttonKey,
                    onPressed: () {},
                    child: const Text('Narrow'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      // Full available width = pane width minus the outer padding.
      expect(
        tester.getSize(find.byKey(buttonKey)).width,
        paneWidth - 2 * WorkbenchLayoutConstants.spacingSize160,
      );
    });
  });

  group('WorkbenchViewPane header chrome, treatment off '
      '(§spec:modern-ui-surfaces)', () {
    // Base VS Code fills the header with `sideBarSectionHeader.background` and
    // separates stacked panes with a full-width `border-top`, at the
    // `splitview` HEADER_SIZE band. Each is what the treatment replaced.
    const band = Color(0xFF181818);
    const rule = Color(0xFF2B2B2B);

    final theme = WorkbenchTheme.fromVscodeColorMap(
      const VscodeColorMap(
        name: 'Header',
        baseType: 'vs-dark',
        colors: {
          'sideBarSectionHeader.background': band,
          'sideBarSectionHeader.border': rule,
        },
      ),
    );

    Widget wrapBase(Widget child) =>
        wrapWithTheme(child, modernUI: false, theme: theme);

    /// The band box the base treatment draws around the header — the
    /// innermost [Container] enclosing the title, which base `paneview.css`
    /// renders uppercase (§spec:chrome-typography-canon).
    Finder chrome() => find
        .ancestor(of: find.text('HELLO'), matching: find.byType(Container))
        .first;

    BoxDecoration chromeDecoration(WidgetTester tester) =>
        tester.widget<Container>(chrome()).decoration! as BoxDecoration;

    testWidgets('fills the band and draws a full-width top border', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapBase(
          const SizedBox(
            width: 300,
            child: WorkbenchViewPane(title: 'Hello', child: Text('body')),
          ),
        ),
      );

      final decoration = chromeDecoration(tester);
      expect(decoration.color, band);
      expect(decoration.borderRadius, isNull);
      expect((decoration.border! as Border).top.color, rule);

      // The border spans the header rather than insetting from its ends, so
      // there is no separate rule box.
      expect(find.byKey(viewPaneHeaderRuleKey), findsNothing);
      expect(find.byKey(viewPaneHeaderSurfaceKey), findsNothing);
    });

    testWidgets('sits at the base splitview header height', (tester) async {
      await tester.pumpWidget(
        wrapBase(
          const SizedBox(
            width: 300,
            child: WorkbenchViewPane(title: 'Hello', child: Text('body')),
          ),
        ),
      );

      expect(
        tester.getSize(chrome()).height,
        WorkbenchLayoutConstants.baseViewPaneHeaderHeight,
      );
    });

    testWidgets('suppresses the rule above the first pane in a stack', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapBase(
          const SizedBox(
            width: 300,
            child: WorkbenchViewPane.inContainer(
              title: 'Hello',
              collapsible: true,
              showTopRule: false,
              child: Text('body'),
            ),
          ),
        ),
      );

      expect(chromeDecoration(tester).border, isNull);
    });
  });
}
