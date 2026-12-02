// Widget test for the workbench_shell example app.
//
// Exercises the integration surface: the example renders the
// canonical VS Code five-panel set, both activity-bar sidebars
// switch on tap, and the initial active panel (Problems) renders
// its content body.

import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:workbench_shell/workbench_shell.dart';
import 'package:workbench_shell_example/main.dart';

/// The open select's list panel — the `Material` Flutter's `_MenuPanel`
/// builds around the entries, carrying the fill resolved from
/// `DropdownMenuThemeData.menuStyle`. Taken as the nearest `Material`
/// ancestor of an entry row, which excludes the row's own `Material`.
Material openSelectListPanel(WidgetTester tester) {
  return tester
      .widgetList<Material>(
        find.ancestor(
          of: find.widgetWithText(MenuItemButton, 'Markdown').last,
          matching: find.byType(Material),
        ),
      )
      .first;
}

void main() {
  test("a consuming app resolves the shell's codicon font", () async {
    // A dependency's fonts register under packages/<package>/<family>,
    // the family an IconData with fontPackage looks up.
    TestWidgetsFlutterBinding.ensureInitialized();
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json'))
            as List<dynamic>;
    final families = manifest
        .cast<Map<String, dynamic>>()
        .map((entry) => entry['family']);
    expect(
      families,
      contains('packages/${Codicons.close.fontPackage}/'
          '${Codicons.close.fontFamily}'),
    );
  });

  testWidgets('every select is select-only, never a text entry', (
    tester,
  ) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // DropdownMenu wraps a TextField and defaults to editable on desktop,
    // which would let a user type a value VS Code's select cannot accept.
    final selects = find.byType(DropdownMenu<String>);
    expect(selects, findsWidgets);
    for (final element in selects.evaluate()) {
      final menu = element.widget as DropdownMenu<String>;
      expect(
        menu.selectOnly,
        isTrue,
        reason: 'a workbench select is picked from, not typed into',
      );
    }
  });

  testWidgets('example renders five canonical panels and Problems content', (
    tester,
  ) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // Both activity-bar icons present.
    expect(find.byIcon(Symbols.folder_rounded), findsOneWidget);
    expect(find.byIcon(Symbols.search_rounded), findsOneWidget);

    // Default sidebar (Explorer) renders its collapsible view panes
    // (§spec:section-disclosure). Titles render in the host's own casing per
    // the pane-header canon. Folders (the file tree, headered by the workspace
    // folder name) is the Explorer's primary pane; Open Editors is hidden by
    // default (canon).
    expect(find.text('workbench_shell'), findsOneWidget);
    expect(find.text('Outline'), findsOneWidget);
    expect(find.text('Timeline'), findsOneWidget);
    expect(find.text('Open Editors'), findsNothing);

    // All five canonical panels render their tab labels, in the casing the
    // host supplies (§spec:chrome-typography-canon).
    for (final label in const [
      'Problems',
      'Output',
      'Debug Console',
      'Terminal',
      'Ports',
    ]) {
      expect(find.text(label), findsWidgets, reason: 'tab "$label" missing');
    }

    // Problems is the initial tab — its content body shows.
    expect(
      find.text('Problems tab — host-supplied content lands here.'),
      findsOneWidget,
    );

    // Status bar item rendered.
    expect(find.text('workbench_shell example'), findsOneWidget);
  });

  testWidgets('tapping a second activity-bar item switches sidebars', (
    tester,
  ) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Symbols.search_rounded));
    await tester.pumpAndSettle();

    // Search content lives in a named "Results" view pane (header
    // uppercased per canon), not a raw merged body. Its body is welcome
    // content — paragraphs plus a host-supplied button
    // (§spec:structural-primitives).
    expect(find.text('Results'), findsOneWidget);
    expect(find.text('You have not yet opened a folder.'), findsOneWidget);
    expect(find.text('Search across files in your workspace.'), findsOneWidget);
    expect(find.text('Open Folder'), findsOneWidget);
    // Explorer's collapsible panes are gone once Search is active.
    expect(find.text('workbench_shell'), findsNothing);
  });

  testWidgets('Explorer view pane collapses and expands on header tap', (
    tester,
  ) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // The Folders pane starts expanded: chevron down, body visible.
    expect(find.text('lib/\nexample/\ntest/\nstyles/'), findsOneWidget);
    expect(find.byIcon(Codicons.chevronDown), findsWidgets);

    // Tapping the header collapses it — body hidden, chevron flips right.
    await tester.tap(find.text('workbench_shell'));
    await tester.pumpAndSettle();
    expect(find.text('lib/\nexample/\ntest/\nstyles/'), findsNothing);

    // Tapping again restores the body.
    await tester.tap(find.text('workbench_shell'));
    await tester.pumpAndSettle();
    expect(find.text('lib/\nexample/\ntest/\nstyles/'), findsOneWidget);
  });

  testWidgets('dragging an Explorer pane header reorders the panes', (
    tester,
  ) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // Initial Explorer order: Folders, Outline, Timeline.
    expect(
      tester.getTopLeft(find.text('workbench_shell')).dy,
      lessThan(tester.getTopLeft(find.text('Outline')).dy),
    );

    // Drag the Outline header up onto the top half of Folders: Outline
    // lands before it. The drop indicator shows the target slot mid-drag.
    final outlineHeader = tester.getCenter(find.text('Outline'));
    final foldersHeader = tester.getCenter(find.text('workbench_shell'));
    final gesture = await tester.startGesture(outlineHeader);
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.moveTo(Offset(foldersHeader.dx, foldersHeader.dy - 6));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('workbench-view-drop-indicator')),
      findsOneWidget,
    );
    await gesture.up();
    await tester.pumpAndSettle();

    // Order persists: Outline is now above Folders.
    expect(
      tester.getTopLeft(find.text('Outline')).dy,
      lessThan(tester.getTopLeft(find.text('workbench_shell')).dy),
    );
  });

  testWidgets(
    'Explorer header action posts a themed notification, not a SnackBar',
    (tester) async {
      await tester.pumpWidget(const WorkbenchExampleApp());
      await tester.pumpAndSettle();

      // Header actions are hover-revealed: move a mouse pointer over the
      // Folders header (WORKBENCH_SHELL) to reveal its actions.
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.text('workbench_shell')));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Refresh Explorer'));
      await tester.pumpAndSettle();

      // The action routes through NotificationService, so its message
      // surfaces as a card in the NotificationHost overlay — never a raw
      // Material SnackBar.
      expect(find.textContaining('Refreshed Explorer'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    },
  );

  testWidgets('Settings sidebar renders auto-detect and three theme slots', (
    tester,
  ) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // Settings sits in the activity bar's bottom zone.
    await tester.tap(find.byIcon(Symbols.settings_rounded));
    await tester.pumpAndSettle();

    // Settings content is organized into two named view panes (headers
    // uppercased per canon): "Appearance" and "Color Theme".
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Color Theme'), findsOneWidget);
    // Auto-detect checkbox row and the three labelled dropdown slots
    // render, mirroring VS Code's settings layout.
    expect(find.text('Auto detect color scheme'), findsOneWidget);
    expect(find.text('Color theme'), findsOneWidget);
    expect(find.text('Preferred dark color theme'), findsOneWidget);
    expect(find.text('Preferred light color theme'), findsOneWidget);
  });

  testWidgets('Notifications demo posts an info card via the host overlay', (
    tester,
  ) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // Notifications activity-bar item is present.
    expect(find.byIcon(Symbols.notifications_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Symbols.notifications_rounded));
    await tester.pumpAndSettle();

    // Content is split across two named view panes (headers uppercased
    // per canon): "Severities" and "Progress".
    expect(find.text('Severities'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
    // The Severities pane exposes the trigger buttons.
    expect(find.text('Info'), findsOneWidget);
    expect(find.text('Warning'), findsOneWidget);
    expect(find.text('Error'), findsOneWidget);

    // The Severities pane body is bounded and scrolls internally
    // (§spec:view-stack splitview): the trigger may sit below the apportioned
    // body fold, so bring it into view before tapping.
    await tester.ensureVisible(find.text('Info'));
    await tester.pumpAndSettle();

    // Triggering an info notification renders a card via the
    // NotificationHost overlay.
    await tester.tap(find.text('Info'));
    await tester.pump();
    expect(find.textContaining('Info notice'), findsOneWidget);
  });

  testWidgets('Notifications demo opens the center through its intent '
      '(§spec:notification-center-panel)', (tester) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Symbols.notifications_rounded));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Info'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Info'));
    await tester.pump();

    final toggle = find.text('Toggle notification center');
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsWidgets);
    expect(find.byTooltip('Clear All Notifications'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear All Notifications'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Clear All Notifications'), findsNothing);
    expect(find.textContaining('Info notice'), findsNothing);
  });

  testWidgets('the status bar bell opens the center and Do Not Disturb '
      'silences info toasts (§spec:notification-bell)', (tester) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();
    Finder inBar(Finder matching) => find.descendant(
      of: find.byType(WorkbenchStatusBar),
      matching: matching,
    );
    expect(inBar(find.byIcon(Codicons.bell)), findsOneWidget);

    await tester.tap(find.byIcon(Symbols.notifications_rounded));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Info'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Info'));
    await tester.pump();
    expect(inBar(find.byIcon(Codicons.bellDot)), findsOneWidget);

    await tester.tap(inBar(find.byIcon(Codicons.bellDot)));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Clear All Notifications'), findsOneWidget);
    expect(inBar(find.byIcon(Codicons.bell)), findsOneWidget);

    await tester.tap(find.byTooltip('Enable Do Not Disturb Mode'));
    await tester.pumpAndSettle();
    expect(inBar(find.byIcon(Codicons.bellSlash)), findsOneWidget);

    await tester.tap(find.text('Info'));
    await tester.pump();
    expect(find.textContaining('Info notice #2'), findsNothing);
    await tester.tap(find.text('Error'));
    await tester.pump();
    expect(find.textContaining('Failed #3'), findsOneWidget);
  });

  testWidgets('status bar problems item hides the info segment until the '
      'host reports info diagnostics (§spec:status-bar)', (tester) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    Finder inProblemsItem(Finder matching) => find.descendant(
      of: find.byType(WorkbenchStatusBarProblemsItem),
      matching: matching,
    );

    // Idle: error 0 and warning 0 render unconditionally; no info glyph.
    expect(inProblemsItem(find.byIcon(Codicons.error)), findsOneWidget);
    expect(
      inProblemsItem(find.byIcon(Codicons.warning)),
      findsOneWidget,
    );
    expect(inProblemsItem(find.text('0')), findsNWidgets(2));
    expect(inProblemsItem(find.byIcon(Codicons.info)), findsNothing);

    // The host reports an info diagnostic (the demo derives counts from
    // active notifications): the item grows an info segment.
    await tester.tap(find.byIcon(Symbols.notifications_rounded));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Info'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Info'));
    await tester.pump();

    expect(inProblemsItem(find.byIcon(Codicons.info)), findsOneWidget);
    expect(inProblemsItem(find.text('1')), findsOneWidget);
  });

  testWidgets(
    'buttons review sidebar shows three flat VS Code tiers at rest (§spec:chrome-material-theming)',
    (tester) async {
      await tester.pumpWidget(const WorkbenchExampleApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Symbols.smart_button_rounded));
      await tester.pumpAndSettle();

      // Content lives in a named "Button Tiers" view pane (header
      // uppercased per canon), not a raw merged body.
      expect(find.text('Button Tiers'), findsOneWidget);

      // Primary (FilledButton), secondary (FilledButton.tonal), and
      // text/link (TextButton) tiers each render once in the review.
      final primary = find.widgetWithText(FilledButton, 'Primary');
      final secondary = find.widgetWithText(FilledButton, 'Secondary');
      final link = find.widgetWithText(TextButton, 'Text / link');
      expect(primary, findsOneWidget);
      expect(secondary, findsOneWidget);
      expect(link, findsOneWidget);

      // All flat at rest: the filled tiers resolve 0 resting elevation
      // (no at-rest shadow) and VS Code's 4px shape, not Material 3's
      // pill. enabled == default WidgetState set.
      const resting = <WidgetState>{};
      for (final finder in [primary, secondary]) {
        final style = tester
            .widget<FilledButton>(finder)
            .defaultStyleOf(tester.element(finder));
        expect(style.elevation?.resolve(resting), 0);
      }
      final primaryShape = Theme.of(
        tester.element(primary),
      ).filledButtonTheme.style?.shape?.resolve(resting);
      expect(primaryShape, WorkbenchLayoutConstants.buttonShape);

      // Primary and secondary must render distinct fills — the tonal tier
      // pulls secondaryContainer, not the primary accent (§spec:chrome-material-theming).
      Color fillOf(Finder button) => tester
          .widgetList<Material>(
            find.descendant(of: button, matching: find.byType(Material)),
          )
          .first
          .color!;
      expect(fillOf(primary), isNot(fillOf(secondary)));
    },
  );

  testWidgets('the buttons review renders outlined and elevated buttons as the '
      'secondary tier (§spec:chrome-material-theming)', (tester) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Symbols.smart_button_rounded));
    await tester.pumpAndSettle();

    Finder buttonLabelled(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate(
        (w) => w is OutlinedButton || w is ElevatedButton,
      ),
    );
    final buttons = [
      buttonLabelled('Reset view'),
      buttonLabelled('Apply changes'),
      buttonLabelled('Add folder'),
    ];
    await tester.ensureVisible(buttons.last);
    await tester.pumpAndSettle();

    Material materialOf(Finder finder) => tester
        .widgetList<Material>(
          find.descendant(of: finder, matching: find.byType(Material)),
        )
        .first;
    final tonal = materialOf(find.widgetWithText(FilledButton, 'Secondary'));
    for (final button in buttons) {
      expect(button, findsOneWidget);
      final material = materialOf(button);
      expect(material.color, tonal.color);
      expect(material.elevation, 0);
      // A wrapped label would grow the button past the compact height.
      expect(
        tester.getSize(button).height,
        WorkbenchLayoutConstants.buttonHeight,
      );
    }
  });

  testWidgets('the buttons review hovers the link and an unselected segment '
      'to their VS Code tokens (§spec:hover-canon)', (tester) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Symbols.smart_button_rounded));
    await tester.pumpAndSettle();
    final chrome = Theme.of(
      tester.element(find.text('Text / link')),
    ).extension<WorkbenchTheme>()!;

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: Offset.zero);

    await gesture.moveTo(tester.getCenter(find.text('Text / link')));
    await tester.pumpAndSettle();
    expect(
      DefaultTextStyle.of(tester.element(find.text('Text / link'))).style.color,
      chrome.textLinkActiveForeground,
    );

    final tree = find.text('Tree');
    await tester.ensureVisible(tree);
    await tester.pumpAndSettle();
    await gesture.moveTo(tester.getCenter(tree));
    await tester.pumpAndSettle();
    final segmentFill = tester.widget<Material>(
      find.ancestor(of: tree, matching: find.byType(Material)).first,
    );
    expect(segmentFill.color, chrome.inputOptionHoverBackground);
  });

  testWidgets(
    'the buttons review carries both split-button tiers (§spec:split-button)',
    (tester) async {
      await tester.pumpWidget(const WorkbenchExampleApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Symbols.smart_button_rounded));
      await tester.pumpAndSettle();

      final splitButtons = find.byType(WorkbenchSplitButton);
      expect(splitButtons, findsNWidgets(2));

      // Both tiers stand at the canon button height, and the secondary one
      // resolves its own stroke rather than the primary tier's.
      final chrome = Theme.of(
        tester.element(splitButtons.first),
      ).extension<WorkbenchTheme>()!;
      for (final index in [0, 1]) {
        expect(
          tester.getSize(splitButtons.at(index)).height,
          WorkbenchLayoutConstants.buttonHeight,
        );
      }
      BoxDecoration outlineOf(int index) =>
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: splitButtons.at(index),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(outlineOf(0).border!.top.color, chrome.buttonBorder);
      expect(outlineOf(1).border!.top.color, chrome.buttonSecondaryBorder);

      // The disclosure opens the shell's menu, listing the primary action
      // above the host's own rows.
      final disclosure = find.descendant(
        of: splitButtons.first,
        matching: find.byIcon(Codicons.chevronDown),
      );
      await tester.ensureVisible(disclosure);
      await tester.pumpAndSettle();
      await tester.tap(disclosure);
      await tester.pumpAndSettle();

      const rows = [
        'Commit',
        'Commit and Push',
        'Commit and Sync',
        'Commit (Amend)',
      ];
      final tops = <double>[];
      for (final row in rows) {
        final finder = find.widgetWithText(MenuItemButton, row);
        expect(finder, findsOneWidget, reason: row);
        tops.add(tester.getTopLeft(finder).dy);
      }
      for (var i = 1; i < tops.length; i++) {
        expect(tops[i], greaterThan(tops[i - 1]), reason: rows[i]);
      }

      // A menu row dispatches its intent to the host's registered Action.
      await tester.tap(find.widgetWithText(MenuItemButton, 'Commit and Push'));
      await tester.pumpAndSettle();
      expect(find.text('Last split action: Commit and Push'), findsOneWidget);
    },
  );

  testWidgets(
    'the buttons review carries toggle icon buttons that flip their state '
    '(§spec:chrome-material-theming)',
    (tester) async {
      await tester.pumpWidget(const WorkbenchExampleApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Symbols.smart_button_rounded));
      await tester.pumpAndSettle();

      IconButton toggle() => tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Symbols.match_case),
      );
      expect(toggle().isSelected, isFalse);

      await tester.ensureVisible(find.byIcon(Symbols.match_case));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Symbols.match_case));
      await tester.pumpAndSettle();
      expect(toggle().isSelected, isTrue);
      expect(find.byIcon(Symbols.match_word), findsOneWidget);
      expect(find.byIcon(Symbols.regular_expression), findsOneWidget);
    },
  );

  testWidgets(
    'disabling the split buttons dims each as one control (§spec:split-button)',
    (tester) async {
      await tester.pumpWidget(const WorkbenchExampleApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Symbols.smart_button_rounded));
      await tester.pumpAndSettle();

      final splitButtons = find.byType(WorkbenchSplitButton);
      final dims = find.descendant(
        of: splitButtons.first,
        matching: find.byType(Opacity),
      );
      expect(dims, findsNothing);

      final toggle = find.widgetWithText(TextButton, 'Disable both');
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      // One layer per control, covering both halves and the pipe.
      expect(dims, findsOneWidget);
      expect(
        find.descendant(of: splitButtons, matching: find.byType(Opacity)),
        findsNWidgets(2),
      );
    },
  );

  testWidgets('the editor select inherits the chrome dropdown colours '
      '(§spec:chrome-material-theming)', (tester) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // A bare DropdownMenu stands in the editor area — nothing in the
    // example styles it.
    final select = find.byType(DropdownMenu<String>);
    expect(select, findsOneWidget);

    final chrome = Theme.of(
      tester.element(select),
    ).extension<WorkbenchTheme>()!;

    // Trigger: dropdown.background, flat at the chrome's button height.
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration?.fillColor, chrome.dropdownBackground);
    expect(
      tester.getSize(find.byType(TextField)).height,
      WorkbenchLayoutConstants.buttonHeight,
    );

    // Open list: dropdown.listBackground, which resolves through the
    // trigger fill in themes that omit the token.
    await tester.tap(select);
    await tester.pumpAndSettle();
    final panel = openSelectListPanel(tester);
    expect(panel.color, chrome.dropdownListBackground);
  });

  testWidgets('switching themes repaints the select, list background and all '
      '(§spec:chrome-material-theming)', (tester) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    final select = find.byType(DropdownMenu<String>);
    Color triggerFill() =>
        tester.widget<TextField>(find.byType(TextField)).decoration!.fillColor!;
    final before = triggerFill();

    // Pick Monokai from the Color theme slot. It is one of the bundled
    // themes that colours its open list apart from its trigger. The slot
    // only accepts a pick with auto-detect off, so turn that off first.
    await tester.tap(find.byIcon(Symbols.settings_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auto detect color scheme'));
    await tester.pumpAndSettle();
    final colorThemeSlot = find.descendant(
      of: find
          .ancestor(of: find.text('Color theme'), matching: find.byType(Column))
          .first,
      matching: find.byType(DropdownMenu<String>),
    );
    await tester.tap(colorThemeSlot);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monokai').last);
    await tester.pumpAndSettle();

    final chrome = Theme.of(
      tester.element(select.first),
    ).extension<WorkbenchTheme>()!;
    expect(chrome.dropdownBackground, isNot(before));

    // The editor's bare select followed the switch, and its open list
    // takes the theme's own `dropdown.listBackground` rather than the
    // trigger fill.
    await tester.tap(find.byIcon(Symbols.folder_rounded));
    await tester.pumpAndSettle();
    expect(triggerFill(), chrome.dropdownBackground);
    expect(chrome.dropdownListBackground, isNot(chrome.dropdownBackground));

    await tester.tap(find.byType(DropdownMenu<String>));
    await tester.pumpAndSettle();
    final panel = openSelectListPanel(tester);
    expect(panel.color, chrome.dropdownListBackground);
  });

  testWidgets('the buttons review text field paints the input family, '
      'follows a theme switch, and leaves the select on dropdown '
      '(§spec:chrome-material-theming)', (tester) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // The editor's bare select, as rendered after the field applies the
    // global decoration theme over the select's own.
    InputDecoration selectDecoration() => tester
        .widget<InputDecorator>(
          find.descendant(
            of: find.byType(DropdownMenu<String>).first,
            matching: find.byType(InputDecorator),
          ),
        )
        .decoration;

    final fieldFinder = find.ancestor(
      of: find.text('Search files'),
      matching: find.byType(TextField),
    );
    final decoratorFinder = find.descendant(
      of: fieldFinder,
      matching: find.byType(InputDecorator),
    );

    Future<InputDecorator> openTextField() async {
      await tester.tap(find.byIcon(Symbols.smart_button_rounded));
      await tester.pumpAndSettle();
      await tester.ensureVisible(fieldFinder);
      await tester.pumpAndSettle();
      return tester.widget<InputDecorator>(decoratorFinder);
    }

    WorkbenchTheme chromeOf() => Theme.of(
      tester.element(find.byType(DropdownMenu<String>).first),
    ).extension<WorkbenchTheme>()!;

    var chrome = chromeOf();
    expect(selectDecoration().fillColor, chrome.dropdownBackground);

    final decorator = await openTextField();
    expect(decorator.decoration.fillColor, chrome.inputBackground);
    expect(
      decorator.decoration.floatingLabelBehavior,
      FloatingLabelBehavior.never,
    );
    expect(
      tester.getSize(fieldFinder).height,
      WorkbenchLayoutConstants.buttonHeight,
    );

    // Focus swaps the input.border hairline for focusBorder.
    await tester.tap(fieldFinder);
    await tester.pumpAndSettle();
    expect(
      decoratorFinder,
      paints
        ..rrect(color: chrome.inputBackground)
        ..rrect(color: chrome.focusBorder),
    );

    // Switch to Monokai; the field follows the theme with the chrome.
    final before = chrome.inputBackground;
    await tester.tap(find.byIcon(Symbols.settings_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auto detect color scheme'));
    await tester.pumpAndSettle();
    final colorThemeSlot = find.descendant(
      of: find
          .ancestor(of: find.text('Color theme'), matching: find.byType(Column))
          .first,
      matching: find.byType(DropdownMenu<String>),
    );
    await tester.tap(colorThemeSlot);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monokai').last);
    await tester.pumpAndSettle();

    final switched = await openTextField();
    chrome = chromeOf();
    expect(chrome.inputBackground, isNot(before));
    expect(switched.decoration.fillColor, chrome.inputBackground);
    expect(selectDecoration().fillColor, chrome.dropdownBackground);
  });

  testWidgets(
    'Up/Down traverse the Explorer headers and clamp at the ends (§spec:view-pane-focus)',
    (tester) async {
      await tester.pumpWidget(const WorkbenchExampleApp());
      await tester.pumpAndSettle();

      // Each Explorer pane carries one focus-ring DecoratedBox; the ring
      // inside pane [id]'s keyed subtree paints the focusBorder accent (a
      // non-transparent color). Under the treatment it answers the keyboard
      // only (§spec:modern-ui-surfaces), so which header owns focus is read
      // from the focus system — the container names each header node after its
      // view.
      Color ringColorOf(String id) {
        final box = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byKey(ValueKey('workbench-view-pane-$id')),
            matching: find.byKey(const ValueKey('view-pane-header-focus-ring')),
          ),
        );
        return ((box.decoration as BoxDecoration).border! as Border).top.color;
      }

      bool isRinged(String id) => ringColorOf(id) != Colors.transparent;

      bool isFocused(String id) =>
          FocusManager.instance.primaryFocus?.debugLabel ==
          'WorkbenchViewPane header $id';

      // Focus the first visible Explorer header (Folders; Open Editors is
      // hidden by default). Clicking a collapsible header also toggles it, so
      // re-click to leave the stack fully expanded.
      await tester.tap(find.text('workbench_shell'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('workbench_shell'));
      await tester.pumpAndSettle();
      expect(isFocused('folders'), isTrue);
      // The click took the focus and left the ring down.
      expect(isRinged('folders'), isFalse);

      // Down walks forward through the three visible headers, and the header
      // it lands on rings because traversal delivered that focus.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(isFocused('outline'), isTrue);
      expect(isRinged('outline'), isTrue);
      expect(isFocused('folders'), isFalse);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(isFocused('timeline'), isTrue);

      // Down on the last header clamps — no wrap.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(isFocused('timeline'), isTrue);
      expect(isFocused('folders'), isFalse);

      // Up walks back and clamps at the first.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(isFocused('folders'), isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(isFocused('folders'), isTrue);
      expect(isFocused('outline'), isFalse);
    },
  );

  // Editing modes (§spec:editing-modes). The View menu dispatches
  // ToggleZenModeIntent / ToggleCenteredLayoutIntent through Actions —
  // exactly what these tests invoke — and the host feeds the booleans into
  // the shell's controlled zenMode / centeredLayout properties. Driving the
  // intents proves the menu→action→host→shell wiring without depending on the
  // platform menu surface (macOS renders the menu natively, untappable in a
  // widget test).
  testWidgets('Zen Mode intent hides all chrome; toggling off restores it', (
    tester,
  ) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // Chrome present before Zen.
    expect(find.byIcon(Symbols.folder_rounded), findsOneWidget);
    expect(find.text('workbench_shell example'), findsOneWidget); // status bar

    final context = tester.element(find.byType(WorkbenchLayout));
    Actions.invoke(context, const ToggleZenModeIntent());
    await tester.pumpAndSettle();

    // Editor only — activity bar, sidebar, and status bar gone.
    expect(find.textContaining('Lorem ipsum'), findsOneWidget);
    expect(find.byIcon(Symbols.folder_rounded), findsNothing);
    expect(find.text('workbench_shell'), findsNothing);
    expect(find.text('workbench_shell example'), findsNothing);

    // Toggling off restores all chrome.
    final zenContext = tester.element(find.byType(WorkbenchLayout));
    Actions.invoke(zenContext, const ToggleZenModeIntent());
    await tester.pumpAndSettle();
    expect(find.byIcon(Symbols.folder_rounded), findsOneWidget);
    expect(find.text('workbench_shell example'), findsOneWidget);
  });

  testWidgets('Centered Layout intent narrows the editor while chrome stays', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2000, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // The editor placeholder is a scrolling monospace lorem body; its
    // scroll view spans the editor's available width.
    Rect editorBox() => tester.getRect(
      find
          .ancestor(
            of: find.textContaining('Lorem ipsum'),
            matching: find.byType(SingleChildScrollView),
          )
          .first,
    );

    final wideWidth = editorBox().width;
    expect(wideWidth, greaterThan(1200));

    final context = tester.element(find.byType(WorkbenchLayout));
    Actions.invoke(context, const ToggleCenteredLayoutIntent());
    await tester.pumpAndSettle();

    // Chrome stays put.
    expect(find.byIcon(Symbols.folder_rounded), findsOneWidget);
    expect(find.text('workbench_shell example'), findsOneWidget);

    // The editor narrowed to the golden-ratio fraction (~62%), centered.
    final centeredWidth = editorBox().width;
    expect(centeredWidth, lessThan(wideWidth * 0.72));

    // Toggling off lets the editor fill the width again.
    final centeredContext = tester.element(find.byType(WorkbenchLayout));
    Actions.invoke(centeredContext, const ToggleCenteredLayoutIntent());
    await tester.pumpAndSettle();
    expect(editorBox().width, wideWidth);
  });

  // Side-bar position (§spec:sidebar-position). The View menu dispatches
  // ToggleSidebarPositionIntent; the host swaps its edge and feeds it into the
  // shell's controlled sidebarPosition property. Driving the intent proves the
  // menu→action→host→shell wiring.
  testWidgets('Side Bar Position intent swaps the activity bar to the opposite '
      'edge and back', (tester) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    final activityIcon = find.byIcon(Symbols.folder_rounded);
    final leftX = tester.getCenter(activityIcon).dx;

    final context = tester.element(find.byType(WorkbenchLayout));
    Actions.invoke(context, const ToggleSidebarPositionIntent());
    await tester.pumpAndSettle();

    // The activity bar moved to the right edge.
    final rightX = tester.getCenter(activityIcon).dx;
    expect(rightX, greaterThan(leftX));

    // Toggling back returns it to the left.
    Actions.invoke(context, const ToggleSidebarPositionIntent());
    await tester.pumpAndSettle();
    expect(tester.getCenter(activityIcon).dx, closeTo(leftX, 1));
  });

  // Secondary side bar (§spec:secondary-sidebar). The View menu dispatches
  // ToggleSecondarySideBarIntent; the host owns visibility and names the
  // ['outline', 'notes'] membership, which renders on the editor's opposite
  // edge from the primary and follows when the primary swaps sides.
  testWidgets('Secondary Side Bar intent shows the membership tabs on the '
      'opposite edge and follows a primary swap', (tester) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    final secondaryBody = find.textContaining(
      'WorkbenchViewContainerSpec.title',
    );
    // Hidden by default — the host names the membership but the bar is off, so
    // no member is ever built (lazy retention).
    expect(secondaryBody, findsNothing);

    final context = tester.element(find.byType(WorkbenchLayout));
    Actions.invoke(context, const ToggleSecondarySideBarIntent());
    await tester.pumpAndSettle();

    // Primary on the left (default) → the secondary appears on the right of
    // the editor, its first member (Outline) active by default.
    expect(secondaryBody, findsOneWidget);
    // Members the activity bar never lists label their title-row tabs through
    // WorkbenchViewContainerSpec.title (§spec:view-container-title). NOTES is
    // the inactive member's tab; its body stays unbuilt until tapped.
    expect(find.text('Notes'), findsOneWidget);
    final editor = tester.getRect(find.textContaining('Lorem ipsum'));
    expect(tester.getCenter(secondaryBody).dx, greaterThan(editor.center.dx));

    // Swap the primary to the right → the secondary follows to the left edge.
    Actions.invoke(context, const ToggleSidebarPositionIntent());
    await tester.pumpAndSettle();
    final editorAfter = tester.getRect(find.textContaining('Lorem ipsum'));
    expect(tester.getCenter(secondaryBody).dx, lessThan(editorAfter.center.dx));

    // Toggling the secondary off hides it again.
    Actions.invoke(context, const ToggleSecondarySideBarIntent());
    await tester.pumpAndSettle();
    expect(secondaryBody, findsNothing);
  });

  // Primary side bar visibility (§spec:layout-customization). The View menu
  // dispatches ToggleSidebarIntent (VS Code's Cmd+B); the host owns the flag and
  // feeds the shell's controlled sidebarVisible property.
  testWidgets('Primary Side Bar intent hides and restores the primary bar', (
    tester,
  ) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // Explorer is visible by default.
    expect(find.text('Explorer'), findsOneWidget);

    final context = tester.element(find.byType(WorkbenchLayout));
    Actions.invoke(context, const ToggleSidebarIntent());
    await tester.pumpAndSettle();
    expect(find.text('Explorer'), findsNothing);

    // Toggling again brings it back.
    Actions.invoke(context, const ToggleSidebarIntent());
    await tester.pumpAndSettle();
    expect(find.text('Explorer'), findsOneWidget);
  });

  // Status bar visibility (§spec:layout-customization). The View menu dispatches
  // ToggleStatusBarIntent; the host owns the flag and feeds the shell's
  // controlled statusBarVisible property.
  testWidgets('Status Bar intent hides and restores the status bar', (
    tester,
  ) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    final statusLabel = find.text('workbench_shell example');
    expect(statusLabel, findsOneWidget);

    final context = tester.element(find.byType(WorkbenchLayout));
    Actions.invoke(context, const ToggleStatusBarIntent());
    await tester.pumpAndSettle();
    expect(statusLabel, findsNothing);

    Actions.invoke(context, const ToggleStatusBarIntent());
    await tester.pumpAndSettle();
    expect(statusLabel, findsOneWidget);
  });

  // Panel alignment (§spec:panel-alignment). The View menu's Align Panel radio
  // submenu dispatches SetPanelAlignmentIntent per choice; the host sets the
  // value and feeds the shell's controlled panelAlignment property, which
  // re-parents the panel. Driving the intent proves the menu→action→host→shell
  // wiring.
  testWidgets('Panel Alignment intent re-parents the bottom panel from the '
      'editor band to the full width', (tester) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    Rect panelRect() => tester.getRect(find.byType(WorkbenchTabbedPanel));

    // Center (default): the panel spans the editor only, so its left edge sits
    // well inboard of the window — past the activity bar and side bar.
    final centerLeft = panelRect().left;
    expect(centerLeft, greaterThan(100));

    // Select Justify: the panel now spans the full width, so its left edge
    // moves left, past the activity bar and side bar to the window edge.
    final context = tester.element(find.byType(WorkbenchLayout));
    Actions.invoke(
      context,
      const SetPanelAlignmentIntent(WorkbenchPanelAlignment.justify),
    );
    await tester.pumpAndSettle();
    final justifyLeft = panelRect().left;
    expect(justifyLeft, lessThan(centerLeft - 40));
    // The panel card gives up the cluster's perimeter gutter and its own
    // stroke inside its allocation (§spec:modern-ui-surfaces), so its content
    // starts that far in from the window edge.
    expect(
      justifyLeft,
      closeTo(
        WorkbenchLayoutConstants.floatingCardPerimeter +
            WorkbenchLayoutConstants.strokeThickness,
        0.001,
      ),
    );

    // Selecting Center again returns the panel to the editor band — the radio
    // mark moves without any label mutation.
    Actions.invoke(
      context,
      const SetPanelAlignmentIntent(WorkbenchPanelAlignment.center),
    );
    await tester.pumpAndSettle();
    expect(panelRect().left, closeTo(centerLeft, 2));
  });

  // Layout density (§spec:modern-ui-surfaces). The View menu's Density radio
  // submenu dispatches SetLayoutDensityIntent per choice; the host sets the
  // value and feeds the shell's controlled layoutDensity property, which
  // reframes every card. Driving the intent proves the menu→action→host→shell
  // wiring both ways.
  testWidgets('Density intent closes the workbench gutters and reopens them', (
    tester,
  ) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // The panel's bottom faces the status bar, the cluster perimeter. Its card
    // holds the perimeter gutter clear of the bar at the default density and
    // meets it at compact, keeping only the hairline it draws on that edge.
    double gutter() =>
        tester.getRect(find.byType(WorkbenchStatusBar)).top -
        tester.getRect(find.byType(WorkbenchTabbedPanel)).bottom;

    const stroke = WorkbenchLayoutConstants.strokeThickness;
    expect(
      gutter(),
      closeTo(WorkbenchLayoutConstants.floatingCardPerimeter + stroke, 0.001),
    );

    final context = tester.element(find.byType(WorkbenchLayout));
    Actions.invoke(
      context,
      const SetLayoutDensityIntent(WorkbenchLayoutDensity.compact),
    );
    await tester.pumpAndSettle();
    expect(gutter(), closeTo(stroke, 0.001));

    Actions.invoke(
      context,
      const SetLayoutDensityIntent(WorkbenchLayoutDensity.standard),
    );
    await tester.pumpAndSettle();
    expect(
      gutter(),
      closeTo(WorkbenchLayoutConstants.floatingCardPerimeter + stroke, 0.001),
    );
  });

  testWidgets('Modern UI intent returns the workbench to base VS Code chrome '
      'and back', (tester) async {
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    // With the treatment off the parts pack flush, so the panel reaches the
    // window edge its card used to hold a perimeter gutter clear of
    // (§spec:modern-ui-surfaces).
    Rect panel() => tester.getRect(find.byType(WorkbenchTabbedPanel));

    final treated = panel();
    final context = tester.element(find.byType(WorkbenchLayout));

    Actions.invoke(context, const ToggleModernUIIntent());
    await tester.pumpAndSettle();
    expect(
      treated.left - panel().left,
      closeTo(
        WorkbenchLayoutConstants.floatingCardPerimeter +
            WorkbenchLayoutConstants.strokeThickness,
        0.001,
      ),
    );

    // Casing follows the same flag: base VS Code uppercases every pane
    // header, part title and panel tab (§spec:chrome-typography-canon).
    expect(find.text('OUTLINE'), findsOneWidget);
    expect(find.text('Outline'), findsNothing);
    expect(find.text('EXPLORER'), findsOneWidget);
    expect(find.text('PROBLEMS'), findsWidgets);

    Actions.invoke(context, const ToggleModernUIIntent());
    await tester.pumpAndSettle();
    expect(panel().left, closeTo(treated.left, 0.001));
    expect(find.text('Outline'), findsOneWidget);
    expect(find.text('Problems'), findsWidgets);
  });

  testWidgets('the Timeline pane stops a sash drag at its own row-count floor '
      '(§spec:view-pane-min-body)', (tester) async {
    // The example counts the floor from rows: eight 22px rows.
    const minVisibleRows = 8;
    const rowHeight = 22.0;
    const floor = minVisibleRows * rowHeight;
    await tester.pumpWidget(const WorkbenchExampleApp());
    await tester.pumpAndSettle();

    Rect timelinePane() => tester.getRect(
      find.byKey(const ValueKey('workbench-view-pane-timeline')),
    );
    // The body starts at the top of the Timeline's row column, flush under the
    // header.
    double timelineBody() =>
        timelinePane().bottom -
        tester
            .getRect(
              find
                  .ancestor(
                    of: find.text('Edited main.dart'),
                    matching: find.byType(Column),
                  )
                  .first,
            )
            .top;
    expect(timelineBody(), greaterThan(floor));

    // Folders sits above Timeline; dragging their sash far down grows Folders
    // until Timeline reaches its floor, well above the uniform minimum.
    await tester.drag(
      find.byKey(const ValueKey('workbench-view-sash-timeline')),
      const Offset(0, 1000),
    );
    await tester.pumpAndSettle();
    expect(floor, greaterThan(WorkbenchLayoutConstants.viewPaneMinBodyHeight));
    expect(timelineBody(), closeTo(floor, 1.0));
  });

  testWidgets('seeded WorkbenchLayoutState restores the Explorer arrangement '
      '(§spec:layout-state-persistence)', (tester) async {
    // Rehydrate a persisted arrangement that hides the Timeline pane and
    // re-shows Open Editors (which is hidden by descriptor default). The
    // example seeds this into the shell exactly as it would from disk.
    await tester.pumpWidget(
      const WorkbenchExampleApp(
        initialLayoutState: WorkbenchLayoutState(
          // A full persisted order marks every view "known", so reconcile
          // honors the persisted hidden set rather than descriptor defaults.
          order: {
            'explorer': ['folders', 'open-editors', 'outline', 'timeline'],
          },
          hidden: {
            'explorer': {'timeline'},
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Timeline is dropped from the stack; the other panes render.
    expect(find.text('Timeline'), findsNothing);
    expect(find.text('workbench_shell'), findsOneWidget);
    expect(find.text('Outline'), findsOneWidget);
    // Open Editors — hidden by descriptor default — is re-shown because the
    // persisted state marks it known and not hidden (reconcile honors it).
    expect(find.text('Open Editors'), findsOneWidget);
  });

  group('Editor tabs (§spec:editor-tabs)', () {
    testWidgets('the editor tabs switch and keep their scroll position', (
      tester,
    ) async {
      await tester.pumpWidget(const WorkbenchExampleApp());
      await tester.pumpAndSettle();

      expect(find.text('lorem-ipsum.txt'), findsOneWidget);
      expect(find.text('release-notes.md'), findsOneWidget);
      expect(find.textContaining('Lorem ipsum'), findsOneWidget);

      await tester.tap(find.text('release-notes.md'));
      await tester.pumpAndSettle();
      expect(find.text('# release-notes.md'), findsOneWidget);
      expect(find.textContaining('Lorem ipsum'), findsNothing);

      await tester.drag(find.text('- Note line 3'), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('# release-notes.md'), findsNothing);

      await tester.tap(find.text('lorem-ipsum.txt'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('release-notes.md'));
      await tester.pumpAndSettle();
      // Still scrolled: the shell retained the tab's content.
      expect(find.text('# release-notes.md'), findsNothing);
    });

    /// Widens the test window past the default 800px so every tab fits, and a
    /// test reads tab positions without the strip scrolling
    /// (§spec:editor-tab-overflow).
    Future<void> pumpWide(WidgetTester tester) async {
      tester.view.physicalSize = const Size(2000, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const WorkbenchExampleApp());
      await tester.pumpAndSettle();
    }

    /// The tab labelled [label]: the nearest pointer region above its label.
    Finder tabOf(String label) => find
        .ancestor(of: find.text(label), matching: find.byType(MouseRegion))
        .first;

    /// The strip's labels, left to right.
    List<String> tabOrder(WidgetTester tester, List<String> labels) {
      final present = [
        for (final label in labels)
          if (find.text(label).evaluate().isNotEmpty) label,
      ];
      return present..sort(
        (a, b) => tester
            .getTopLeft(find.text(a))
            .dx
            .compareTo(tester.getTopLeft(find.text(b)).dx),
      );
    }

    testWidgets('the strip renders connected tabs under Modern UI and '
        'classic tabs without it', (tester) async {
      await pumpWide(tester);
      // The tab stretches to its row, so it reads the row height.
      double rowHeight() => tester.getSize(tabOf('lorem-ipsum.txt')).height;
      final caps = find.byKey(const ValueKey('editor-tab-connected-cap'));

      expect(rowHeight(), WorkbenchLayoutConstants.connectedEditorTabRowHeight);
      // One active tab, so one cap.
      expect(caps, findsOneWidget);

      final context = tester.element(find.byType(WorkbenchLayout));
      Actions.invoke(context, const ToggleModernUIIntent());
      await tester.pumpAndSettle();
      expect(rowHeight(), WorkbenchLayoutConstants.editorTabHeight);
      expect(caps, findsNothing);
    });

    testWidgets('dragging a tab shows the drop bar and reorders the strip', (
      tester,
    ) async {
      await pumpWide(tester);
      final target = tester.getRect(tabOf('lorem-ipsum.txt'));

      final gesture = await tester.startGesture(
        tester.getCenter(tabOf('release-notes.md')),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(const Offset(-20, 0));
      await tester.pump();
      // The leading half of lorem-ipsum.txt: the bar marks its leading edge.
      await gesture.moveTo(
        Offset(target.left + target.width / 4, target.center.dy),
      );
      await tester.pump();
      final bar = find.byKey(const ValueKey('editor-tab-drop-indicator'));
      expect(bar, findsOneWidget);
      expect(tester.getRect(bar).left, target.left);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(bar, findsNothing);
      expect(tabOrder(tester, ['lorem-ipsum.txt', 'release-notes.md']), [
        'release-notes.md',
        'lorem-ipsum.txt',
      ]);
      // The dragged tab came forward, as pressing it does.
      expect(find.text('# release-notes.md'), findsOneWidget);
    });

    testWidgets('a new editor opens right of the active tab and activates', (
      tester,
    ) async {
      await pumpWide(tester);

      // lorem-ipsum.txt is active; the new editor lands between the two.
      await tester.tap(find.text('New Editor'));
      await tester.pumpAndSettle();
      expect(
        tabOrder(tester, ['lorem-ipsum.txt', 'Untitled-1', 'release-notes.md']),
        ['lorem-ipsum.txt', 'Untitled-1', 'release-notes.md'],
      );
      expect(find.text('# Untitled-1'), findsOneWidget);
    });

    testWidgets('opening many editors overflows the strip, which reveals the '
        'newest and scrolls with the wheel', (tester) async {
      await tester.pumpWidget(const WorkbenchExampleApp());
      await tester.pumpAndSettle();
      final viewport = find.byKey(const ValueKey('editor-tab-viewport'));
      ScrollPosition position() => tester
          .state<ScrollableState>(
            find.descendant(of: viewport, matching: find.byType(Scrollable)),
          )
          .position;

      await tester.tap(find.text('Open 10 Editors'));
      await tester.pumpAndSettle();
      expect(position().maxScrollExtent, greaterThan(0));
      // The last editor opened is active and scrolled fully into view.
      expect(find.text('# Untitled-10'), findsOneWidget);
      final strip = tester.getRect(viewport);
      final newest = tester.getRect(tabOf('Untitled-10'));
      expect(newest.right, lessThanOrEqualTo(strip.right));
      expect(newest.left, greaterThanOrEqualTo(strip.left));

      final before = position().pixels;
      tester.binding.handlePointerEvent(
        PointerScrollEvent(
          position: strip.center,
          scrollDelta: const Offset(0, -120),
        ),
      );
      await tester.pump();
      expect(position().pixels, before - 120);

      // The thin scrollbar shows while the pointer is over the strip.
      final pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await pointer.addPointer(location: strip.center);
      addTearDown(pointer.removePointer);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AnimatedOpacity>(
              find.byKey(const ValueKey('editor-tab-scrollbar')),
            )
            .opacity,
        1,
      );
    });

    testWidgets('dragging a tab to the end of an overflowing strip scrolls it '
        'and drops the tab past tabs that were out of view', (tester) async {
      await tester.pumpWidget(const WorkbenchExampleApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open 10 Editors'));
      await tester.pumpAndSettle();
      final viewport = find.byKey(const ValueKey('editor-tab-viewport'));
      final strip = tester.getRect(viewport);

      // Bring the first tab into view, leaving the newest out of view.
      tester.binding.handlePointerEvent(
        PointerScrollEvent(
          position: strip.center,
          scrollDelta: const Offset(0, -5000),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(tabOf('Untitled-10')).left,
        greaterThan(strip.right),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(tabOf('lorem-ipsum.txt')),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(const Offset(20, 0));
      await tester.pump();
      await gesture.moveTo(
        Offset(
          strip.right - WorkbenchLayoutConstants.editorTabDragScrollEdge / 2,
          strip.center.dy,
        ),
      );
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      final labels = [
        'lorem-ipsum.txt',
        for (var i = 1; i <= 10; i++) 'Untitled-$i',
        'release-notes.md',
      ];
      expect(tabOrder(tester, labels).last, 'lorem-ipsum.txt');
    });

    testWidgets('an unsaved editor shows a dot in place of its close button', (
      tester,
    ) async {
      await pumpWide(tester);

      Finder inLoremTab(IconData icon) => find.descendant(
        of: tabOf('lorem-ipsum.txt'),
        matching: find.byIcon(icon),
      );
      expect(inLoremTab(Codicons.closeSmall), findsOneWidget);

      await tester.tap(find.text('Mark Unsaved'));
      await tester.pumpAndSettle();
      expect(inLoremTab(Codicons.circleFilled), findsOneWidget);
      expect(inLoremTab(Codicons.closeSmall), findsNothing);
      expect(find.text('Mark Saved'), findsOneWidget);
    });

    testWidgets('closing the active editor activates the most recent one, and '
        'closing the last shows the empty editor', (tester) async {
      await pumpWide(tester);

      await tester.tap(find.text('New Editor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('release-notes.md'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Untitled-1'));
      await tester.pumpAndSettle();

      Finder closeOf(String label) => find.descendant(
        of: tabOf(label),
        matching: find.byIcon(Codicons.closeSmall),
      );

      // Untitled-1 is active; release-notes.md was active before it, so it
      // takes over rather than a neighbour.
      await tester.tap(closeOf('Untitled-1'));
      await tester.pumpAndSettle();
      expect(find.text('Untitled-1'), findsNothing);
      expect(find.text('# release-notes.md'), findsOneWidget);

      await tester.tap(closeOf('release-notes.md'));
      await tester.pumpAndSettle();
      await tester.tap(closeOf('lorem-ipsum.txt'));
      await tester.pumpAndSettle();
      expect(find.text('No editor is open'), findsOneWidget);
      expect(find.text('lorem-ipsum.txt'), findsNothing);

      // The empty surface can open an editor again.
      await tester.tap(find.text('New Editor'));
      await tester.pumpAndSettle();
      expect(find.text('Untitled-2'), findsOneWidget);
      expect(find.text('No editor is open'), findsNothing);
    });

    /// Presses [key] with the named modifiers held.
    Future<void> chord(
      WidgetTester tester,
      LogicalKeyboardKey key, {
      bool meta = false,
      bool control = false,
      bool alt = false,
    }) async {
      final modifiers = [
        if (meta) LogicalKeyboardKey.metaLeft,
        if (control) LogicalKeyboardKey.controlLeft,
        if (alt) LogicalKeyboardKey.altLeft,
      ];
      for (final modifier in modifiers) {
        await tester.sendKeyDownEvent(modifier);
      }
      await tester.sendKeyEvent(key);
      for (final modifier in modifiers.reversed) {
        await tester.sendKeyUpEvent(modifier);
      }
      await tester.pumpAndSettle();
    }

    testWidgets('the macOS editor chords move between and close tabs', (
      tester,
    ) async {
      await pumpWide(tester);
      expect(find.textContaining('Lorem ipsum'), findsOneWidget);

      await chord(tester, LogicalKeyboardKey.arrowRight, meta: true, alt: true);
      expect(find.text('# release-notes.md'), findsOneWidget);
      await chord(tester, LogicalKeyboardKey.digit1, control: true);
      expect(find.textContaining('Lorem ipsum'), findsOneWidget);

      await chord(tester, LogicalKeyboardKey.keyW, meta: true);
      expect(find.text('lorem-ipsum.txt'), findsNothing);
      expect(find.text('# release-notes.md'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('the Windows and Linux editor chords move between and close '
        'tabs', (tester) async {
      await pumpWide(tester);

      await chord(tester, LogicalKeyboardKey.pageDown, control: true);
      expect(find.text('# release-notes.md'), findsOneWidget);
      await chord(tester, LogicalKeyboardKey.digit1, alt: true);
      expect(find.textContaining('Lorem ipsum'), findsOneWidget);

      await chord(tester, LogicalKeyboardKey.keyW, control: true);
      expect(find.text('lorem-ipsum.txt'), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  });
}
