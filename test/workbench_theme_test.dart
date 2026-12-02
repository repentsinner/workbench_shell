import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/workbench_shell.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const loader = VscodeColorThemeLoader();

  group('WorkbenchTheme.hctToneFor', () {
    test('returns 0 for pure black', () {
      expect(WorkbenchTheme.hctToneFor(const Color(0xFF000000)), closeTo(0, 1));
    });

    test('returns 100 for pure white', () {
      expect(
        WorkbenchTheme.hctToneFor(const Color(0xFFFFFFFF)),
        closeTo(100, 1),
      );
    });

    test('matches Hct.fromInt(...).tone for arbitrary colors', () {
      const color = Color(0xFF1F1F1F);
      expect(
        WorkbenchTheme.hctToneFor(color),
        equals(Hct.fromInt(color.toARGB32()).tone),
      );
    });
  });

  group('WorkbenchTheme.surfaceTone', () {
    test('dark editor background yields a low tone', () {
      final map = loader.parse('''
      {
        "name": "Dark Test",
        "type": "vs-dark",
        "colors": {
          "editor.background": "#1F1F1F"
        }
      }
      ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.surfaceTone, lessThan(50));
    });

    test('light editor background yields a high tone', () {
      final map = loader.parse('''
      {
        "name": "Light Test",
        "type": "vs",
        "colors": {
          "editor.background": "#FFFFFF"
        }
      }
      ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.surfaceTone, greaterThan(50));
    });

    test('matches the HCT tone of editor.background exactly', () {
      const editorBg = Color(0xFF252526);
      final map = loader.parse('''
      {
        "name": "Spec Test",
        "type": "vs-dark",
        "colors": {
          "editor.background": "#252526"
        }
      }
      ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.surfaceTone, equals(Hct.fromInt(editorBg.toARGB32()).tone));
    });
  });

  group('WorkbenchTheme bundled assets', () {
    test(
      'every default theme produces a valid surfaceTone in [0, 100]',
      () async {
        // Verify the bundled assets all yield valid surface tones —
        // proves the field is computed regardless of theme JSON quirks.
        for (final entry in WorkbenchThemeController.defaultAvailableThemes) {
          final map = await loader.loadAsset(entry.filename);
          final theme = WorkbenchTheme.fromVscodeColorMap(map);
          expect(
            theme.surfaceTone,
            inInclusiveRange(0, 100),
            reason:
                '${entry.label} (${entry.filename}) surfaceTone should be in [0,100]',
          );
        }
      },
    );
  });

  group('WorkbenchTheme border semantics', () {
    // VS Code's color registry treats activityBar.border and
    // sideBar.border as null by default for dark and light themes.
    // Modern themes (Dark+, Light+) omit them; Dark Modern sets them
    // explicitly. Propagate the absence as null so chrome widgets
    // skip painting instead of showing flat grey hairlines.
    test('activityBar.border resolves to null when omitted', () {
      final map = loader.parse('''
        {
          "name": "Dark+-like",
          "type": "vs-dark",
          "colors": {
            "activityBar.background": "#333333",
            "sideBar.background": "#252526",
            "editor.background": "#1E1E1E"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.activityBarBorder, isNull);
    });

    test('sideBar.border resolves to null when omitted', () {
      final map = loader.parse('''
        {
          "name": "Minimal Dark",
          "type": "vs-dark",
          "colors": {}
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.sideBarBorder, isNull);
    });

    test('panel.border resolves to translucent grey when omitted', () {
      // VS Code registry: PANEL_BORDER defaults to
      // `Color.fromHex('#808080').transparent(0.35)` → 0x59808080.
      final map = loader.parse('''
        {
          "name": "Minimal Dark",
          "type": "vs-dark",
          "colors": {}
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.panelBorder, const Color(0x59808080));
    });

    test('explicit border values are preserved', () {
      final map = loader.parse('''
        {
          "name": "Explicit Borders",
          "type": "vs-dark",
          "colors": {
            "activityBar.border": "#112233",
            "sideBar.border": "#445566",
            "panel.border": "#778899"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.activityBarBorder, const Color(0xFF112233));
      expect(theme.sideBarBorder, const Color(0xFF445566));
      expect(theme.panelBorder, const Color(0xFF778899));
    });

    test('preserves alpha channel from #RRGGBBAA', () {
      // Spec §spec:vscode-theme-format: "Color tokens expressed as #RRGGBBAA retain their
      // alpha channel from parse through paint." Reject any
      // opaque-coercion downstream.
      final map = loader.parse('''
        {
          "name": "Translucent",
          "type": "vs-dark",
          "colors": {
            "panel.border": "#80808059"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.panelBorder, const Color(0x59808080));
    });

    test('button.border resolves to transparent when omitted', () {
      // VS Code has no registry default for button.border; older themes
      // omit it and the §spec:chrome-material-theming button border is transparent.
      final map = loader.parse('''
        {
          "name": "Minimal Dark",
          "type": "vs-dark",
          "colors": {}
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.buttonBorder, const Color(0x00000000));
    });

    test('button.border is preserved with alpha (Dark Modern case)', () {
      // Dark Modern pairs a transparent secondary fill with a translucent
      // border that keeps the secondary button visible at rest.
      final map = loader.parse('''
        {
          "name": "Modern-like",
          "type": "vs-dark",
          "colors": {
            "button.secondaryBackground": "#00000000",
            "button.border": "#ffffff1a"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.buttonSecondaryBackground, const Color(0x00000000));
      expect(theme.buttonBorder, const Color(0x1AFFFFFF));
    });

    test('inputOption.active* preserved, incl. alpha (Dark Modern case)', () {
      // The SegmentedButton selected segment reads from these — a subtle
      // translucent accent fill plus a solid accent border.
      final map = loader.parse('''
        {
          "name": "Modern-like",
          "type": "vs-dark",
          "colors": {
            "inputOption.activeBackground": "#2489DB82",
            "inputOption.activeBorder": "#2488DB"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.inputOptionActiveBackground, const Color(0x822489DB));
      expect(theme.inputOptionActiveBorder, const Color(0xFF2488DB));
    });

    test('sideBarSectionHeader tokens resolve from the colors map', () {
      // §spec:view-stack: the stacked-pane separator chrome (band + rule)
      // is mapped from VS Code's sideBarSectionHeader.background /
      // sideBarSectionHeader.border, retaining alpha.
      final map = loader.parse('''
        {
          "name": "Header Chrome",
          "type": "vs-dark",
          "colors": {
            "sideBarSectionHeader.background": "#181818",
            "sideBarSectionHeader.border": "#2B2B2BFF"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.sideBarSectionHeaderBackground, const Color(0xFF181818));
      expect(theme.sideBarSectionHeaderBorder, const Color(0xFF2B2B2B));
    });

    test('sideBarSectionHeader tokens resolve registry defaults', () {
      // theme.ts: the band is #808080 at 20%; the rule chains to
      // contrastBorder, null outside high contrast, so no rule paints.
      final map = loader.parse('''
        {
          "name": "Minimal Dark",
          "type": "vs-dark",
          "colors": {}
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.sideBarSectionHeaderBackground, const Color(0x33808080));
      expect(theme.sideBarSectionHeaderBorder, isNull);
    });

    test('inputOption.activeForeground resolves from the colors map', () {
      final map = loader.parse('''
        {
          "name": "Toggle Glyph",
          "type": "vs-dark",
          "colors": { "inputOption.activeForeground": "#EEEEEE" }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.inputOptionActiveForeground, const Color(0xFFEEEEEE));
    });

    test('inputOption.activeForeground falls back to the registry default', () {
      // VS Code registers white for dark themes and black for light ones.
      final dark = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'D', baseType: 'vs-dark', colors: {}),
      );
      final light = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'L', baseType: 'vs', colors: {}),
      );
      expect(dark.inputOptionActiveForeground, const Color(0xFFFFFFFF));
      expect(light.inputOptionActiveForeground, const Color(0xFF000000));
    });

    test('inputOptionActiveForeground takes part in copyWith, lerp and '
        'equality', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'B', baseType: 'vs-dark', colors: {}),
      );
      final changed = base.copyWith(
        inputOptionActiveForeground: const Color(0xFF654321),
      );
      expect(changed.inputOptionActiveForeground, const Color(0xFF654321));
      expect(changed, isNot(base));
      expect(changed.hashCode, isNot(base.hashCode));
      expect(
        base.lerp(changed, 1).inputOptionActiveForeground,
        const Color(0xFF654321),
      );
    });

    test('toolbar.hoverBackground resolves from the colors map', () {
      final map = loader.parse('''
        {
          "name": "Toolbar Hover",
          "type": "vs-dark",
          "colors": { "toolbar.hoverBackground": "#11223344" }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.toolbarHoverBackground, const Color(0x44112233));
    });

    test('toolbar.hoverBackground falls back to the registry default', () {
      final dark = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'D', baseType: 'vs-dark', colors: {}),
      );
      final light = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'L', baseType: 'vs', colors: {}),
      );
      expect(dark.toolbarHoverBackground, const Color(0x505A5D5E));
      expect(light.toolbarHoverBackground, const Color(0x50B8B8B8));
    });

    test('toolbarHoverBackground takes part in copyWith, lerp and equality', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'B', baseType: 'vs-dark', colors: {}),
      );
      final changed = base.copyWith(
        toolbarHoverBackground: const Color(0xFF654321),
      );
      expect(changed.toolbarHoverBackground, const Color(0xFF654321));
      expect(changed, isNot(base));
      expect(changed.hashCode, isNot(base.hashCode));
      expect(
        base.lerp(changed, 1).toolbarHoverBackground,
        const Color(0xFF654321),
      );
    });

    test('statusBarItem.hoverBackground resolves from the colors map', () {
      final map = loader.parse('''
        {
          "name": "Status Hover",
          "type": "vs-dark",
          "colors": { "statusBarItem.hoverBackground": "#11223344" }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.statusBarItemHoverBackground, const Color(0x44112233));
    });

    test('statusBarItem.hoverBackground falls back to the registry default', () {
      // VS Code registers 12% white for dark themes and 12% black for light.
      final dark = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'D', baseType: 'vs-dark', colors: {}),
      );
      final light = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'L', baseType: 'vs', colors: {}),
      );
      expect(dark.statusBarItemHoverBackground, const Color(0x1FFFFFFF));
      expect(light.statusBarItemHoverBackground, const Color(0x1F000000));
    });

    test('statusBarItemHoverBackground takes part in copyWith, lerp and '
        'equality', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'B', baseType: 'vs-dark', colors: {}),
      );
      final changed = base.copyWith(
        statusBarItemHoverBackground: const Color(0xFF654321),
      );
      expect(changed.statusBarItemHoverBackground, const Color(0xFF654321));
      expect(changed, isNot(base));
      expect(changed.hashCode, isNot(base.hashCode));
      expect(
        base.lerp(changed, 1).statusBarItemHoverBackground,
        const Color(0xFF654321),
      );
    });

    test('textLink.activeForeground resolves from the colors map', () {
      final map = loader.parse('''
        {
          "name": "Link Hover",
          "type": "vs-dark",
          "colors": { "textLink.activeForeground": "#112233" }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.textLinkActiveForeground, const Color(0xFF112233));
    });

    test('textLink.activeForeground falls back to the registry default', () {
      final dark = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'D', baseType: 'vs-dark', colors: {}),
      );
      final light = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'L', baseType: 'vs', colors: {}),
      );
      expect(dark.textLinkActiveForeground, const Color(0xFF3794FF));
      expect(light.textLinkActiveForeground, const Color(0xFF006AB1));
    });

    test('textLinkActiveForeground takes part in copyWith, lerp and '
        'equality', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'B', baseType: 'vs-dark', colors: {}),
      );
      final changed = base.copyWith(
        textLinkActiveForeground: const Color(0xFF654321),
      );
      expect(changed.textLinkActiveForeground, const Color(0xFF654321));
      expect(changed, isNot(base));
      expect(changed.hashCode, isNot(base.hashCode));
      expect(
        base.lerp(changed, 1).textLinkActiveForeground,
        const Color(0xFF654321),
      );
    });

    test('inputOption.hoverBackground resolves from the colors map', () {
      final map = loader.parse('''
        {
          "name": "Option Hover",
          "type": "vs-dark",
          "colors": { "inputOption.hoverBackground": "#11223344" }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.inputOptionHoverBackground, const Color(0x44112233));
    });

    test('inputOption.hoverBackground falls back to the registry default', () {
      final dark = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'D', baseType: 'vs-dark', colors: {}),
      );
      final light = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'L', baseType: 'vs', colors: {}),
      );
      expect(dark.inputOptionHoverBackground, const Color(0x805A5D5E));
      expect(light.inputOptionHoverBackground, const Color(0x50B8B8B8));
    });

    test('inputOptionHoverBackground takes part in copyWith, lerp and '
        'equality', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'B', baseType: 'vs-dark', colors: {}),
      );
      final changed = base.copyWith(
        inputOptionHoverBackground: const Color(0xFF654321),
      );
      expect(changed.inputOptionHoverBackground, const Color(0xFF654321));
      expect(changed, isNot(base));
      expect(changed.hashCode, isNot(base.hashCode));
      expect(
        base.lerp(changed, 1).inputOptionHoverBackground,
        const Color(0xFF654321),
      );
    });

    test('inputOption.active* fall back to the focusBorder accent', () {
      // Older themes (Dark+) omit inputOption.*; the selected segment still
      // gets an accent treatment from focusBorder rather than disappearing.
      final map = loader.parse('''
        {
          "name": "Minimal Dark",
          "type": "vs-dark",
          "colors": { "focusBorder": "#007ACC" }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.inputOptionActiveBorder, const Color(0xFF007ACC));
      expect(
        theme.inputOptionActiveBackground,
        const Color(0xFF007ACC).withValues(alpha: 0.4),
      );
    });
  });

  group('WorkbenchTheme border fallbacks (Plus asset)', () {
    test('Dark+ bundled theme leaves activity/side borders null', () async {
      final map = await loader.loadAsset('dark_plus.json');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.activityBarBorder, isNull);
      expect(theme.sideBarBorder, isNull);
      // panel.border absent in Dark+ too → registry default
      // (translucent grey).
      expect(theme.panelBorder, const Color(0x59808080));
      // Backgrounds come from the fromVscodeColorMap fallback chain.
      expect(theme.activityBarBackground, const Color(0xFF333333));
      expect(theme.sideBarBackground, const Color(0xFF252526));
      expect(theme.editorBackground, const Color(0xFF1E1E1E));
      expect(theme.statusBarBackground, const Color(0xFF007ACC));
    });

    test('Dark Modern sets all three border tokens explicitly', () async {
      final map = await loader.loadAsset('dark_modern.json');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.activityBarBorder, const Color(0xFF2B2B2B));
      expect(theme.sideBarBorder, const Color(0xFF2B2B2B));
      expect(theme.panelBorder, const Color(0xFF2B2B2B));
    });

    test('Dark Modern sets the section-header band and rule', () async {
      // The bundled themes carry sideBarSectionHeader.* so the example's
      // Explorer pane headers render the band + rule with no asset change.
      final map = await loader.loadAsset('dark_modern.json');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.sideBarSectionHeaderBackground, const Color(0xFF181818));
      expect(theme.sideBarSectionHeaderBorder, const Color(0xFF2B2B2B));
    });
  });

  group('WorkbenchTheme.statusBarTextStyle', () {
    // Primary status bar text matches the size/weight of helperStyle
    // (12pt, w400 per §spec:chrome-typography-canon) but paints in statusBar.foreground so it
    // reads against the blue status bar background. The prior default
    // (helperStyle) used descriptionForeground and produced an
    // illegible grey on blue.
    test('uses statusBar.foreground and helperStyle metrics', () {
      final map = loader.parse('''
        {
          "name": "Dark Test",
          "type": "vs-dark",
          "colors": {
            "statusBar.foreground": "#FFFFFF",
            "descriptionForeground": "#969696"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.statusBarTextStyle.color, const Color(0xFFFFFFFF));
      expect(theme.statusBarTextStyle.fontSize, theme.helperStyle.fontSize);
      expect(theme.statusBarTextStyle.fontWeight, theme.helperStyle.fontWeight);
      // Regression guard: must not fall through to descriptionForeground.
      expect(
        theme.statusBarTextStyle.color,
        isNot(theme.descriptionForeground),
      );
    });

    test('Dark+ default resolves to white', () async {
      final map = await loader.loadAsset('dark_plus.json');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.statusBarTextStyle.color, const Color(0xFFFFFFFF));
      expect(theme.statusBarForeground, const Color(0xFFFFFFFF));
    });

    test('Dark Modern sets statusBar.foreground to #CCCCCC', () async {
      final map = await loader.loadAsset('dark_modern.json');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.statusBarTextStyle.color, const Color(0xFFCCCCCC));
    });
  });

  group('WorkbenchTheme.tabBarIndicatorColor', () {
    // Active-tab underline: VS Code's `panelTitle.activeBorder`, which
    // theme.ts chains to panelTitle.activeForeground.
    test('resolves from panelTitle.activeBorder when defined', () {
      final map = loader.parse('''
        {
          "name": "Active Border Defined",
          "type": "vs-dark",
          "colors": {
            "panelTitle.activeBorder": "#0078D4",
            "foreground": "#CCCCCC"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.tabBarIndicatorColor, const Color(0xFF0078D4));
    });

    test('falls back to panelTitle.activeForeground when absent', () {
      final map = loader.parse('''
        {
          "name": "No Active Border",
          "type": "vs-dark",
          "colors": {
            "foreground": "#CCCCCC",
            "panelTitle.activeForeground": "#E0E0E0"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.tabBarIndicatorColor, theme.panelTitleActiveForeground);
      expect(theme.tabBarIndicatorColor, const Color(0xFFE0E0E0));
    });
  });

  group('WorkbenchTheme notification tokens (§spec:notification-center)', () {
    test('fall back to upstream chains when notifications.* omitted', () {
      final map = loader.parse('''
        {
          "name": "Dark Minimal",
          "type": "vs-dark",
          "colors": {}
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      // Card background falls back through editorWidget.background.
      expect(theme.notificationBackground, const Color(0xFF252526));
      // widget.border is null outside high contrast: no outline.
      expect(theme.notificationBorder, const Color(0x00000000));
      // Foreground falls back through editorWidget.foreground; the close
      // glyph inherits it.
      expect(theme.notificationForeground, theme.foreground);
      expect(theme.notificationCloseForeground, theme.notificationForeground);
      // Action button reuses the chrome button accent chain.
      expect(theme.notificationActionBackground, theme.buttonBackground);
      expect(theme.notificationActionForeground, theme.buttonForeground);
      expect(
        theme.notificationActionHoverBackground,
        theme.buttonHoverBackground,
      );
      // progressBar.background registers #0E70C0.
      expect(theme.notificationProgressFill, const Color(0xFF0E70C0));
    });

    test('honour explicit notifications.* tokens when present', () {
      final map = loader.parse('''
        {
          "name": "Notif Test",
          "type": "vs-dark",
          "colors": {
            "notifications.background": "#112233",
            "notifications.border": "#445566",
            "notifications.foreground": "#778899",
            "notificationToast.border": "#AABBCC",
            "notificationCenterHeader.background": "#DDEEFF",
            "button.background": "#202122",
            "progressBar.background": "#101010"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.notificationBackground, const Color(0xFF112233));
      expect(theme.notificationBorder, const Color(0xFFAABBCC));
      expect(
        theme.notificationProgressTrack,
        const Color(0xFF445566).withValues(alpha: 0.3),
      );
      expect(theme.notificationForeground, const Color(0xFF778899));
      expect(theme.notificationCloseForeground, const Color(0xFF778899));
      expect(theme.notificationActionBackground, const Color(0xFF202122));
      expect(theme.notificationProgressFill, const Color(0xFF101010));
    });

    test('severityForeground reuses existing semantic-status tokens', () {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      expect(
        theme.severityForeground(NotificationSeverity.info),
        theme.infoForeground,
      );
      expect(
        theme.severityForeground(NotificationSeverity.success),
        theme.successForeground,
      );
      expect(
        theme.severityForeground(NotificationSeverity.warning),
        theme.warningForeground,
      );
      expect(
        theme.severityForeground(NotificationSeverity.error),
        theme.errorForeground,
      );
    });

    test('progress track is a translucent modulation of the border', () {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(
          name: 'X',
          baseType: 'vs-dark',
          colors: {'notifications.border': Color(0xFF2B2B2B)},
        ),
      );
      // The track reads notifications.border at 30% as a recessed channel.
      expect(
        theme.notificationProgressTrack,
        const Color(0xFF2B2B2B).withValues(alpha: 0.3),
      );
    });
  });

  group('WorkbenchTheme Modern UI tokens (§spec:modern-ui-surfaces)', () {
    test('surface.* fall back to the registry defaults when omitted', () {
      final dark = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      // VS Code registry: surface.background is sideBar.background in dark
      // themes and editor.background in light ones; surface.border is
      // `opaque(transparent(foreground, 0.15), surface.background)`.
      expect(dark.surfaceBackground, dark.sideBarBackground);
      expect(
        dark.surfaceBorder,
        Color.alphaBlend(
          dark.foreground.withValues(alpha: dark.foreground.a * 0.15),
          dark.surfaceBackground,
        ),
      );

      final light = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs', colors: {}),
      );
      expect(light.surfaceBackground, light.editorBackground);
    });

    test('modernSash.gripForeground falls back to foreground at 40%', () {
      // VS Code registry: `transparent(foreground, 0.4)` in dark and light
      // themes. `sashHandles.css` paints the grip with the token as is.
      for (final baseType in ['vs-dark', 'vs']) {
        final theme = WorkbenchTheme.fromVscodeColorMap(
          VscodeColorMap(name: 'X', baseType: baseType, colors: const {}),
        );
        expect(
          theme.sashGripForeground,
          theme.foreground.withValues(alpha: theme.foreground.a * 0.4),
          reason: baseType,
        );
      }
    });

    test('modernSash.gripForeground honours the theme key', () {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        loader.parse('''
        {
          "name": "Grip Test",
          "type": "vs-dark",
          "colors": { "modernSash.gripForeground": "#FF000080" }
        }
        '''),
      );
      expect(theme.sashGripForeground, const Color(0x80FF0000));
    });

    test('surface.* honour explicit tokens when present', () {
      final map = loader.parse('''
        {
          "name": "Surface Test",
          "type": "vs-dark",
          "colors": {
            "surface.background": "#181818",
            "surface.border": "#2B2B2B"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.surfaceBackground, const Color(0xFF181818));
      expect(theme.surfaceBorder, const Color(0xFF2B2B2B));
    });

    test('activity bar item states chain through the modern tab family', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      // Registry chain ends at list.inactiveSelectionBackground (#37373D
      // dark) / list.hoverBackground, with foreground for both label colours.
      expect(base.activityBarItemActiveBackground, const Color(0xFF37373D));
      expect(base.activityBarItemActiveForeground, base.foreground);
      expect(base.activityBarItemHoverBackground, base.listHoverBackground);
      expect(base.activityBarItemHoverForeground, base.foreground);

      // A theme that styles only its modern tabs still gets a coherent rail.
      final tabbed = WorkbenchTheme.fromVscodeColorMap(
        loader.parse('''
        {
          "name": "Tabbed",
          "type": "vs-dark",
          "colors": {
            "modernTab.activeBackground": "#04395E",
            "modernTab.hoverBackground": "#2A2D2E"
          }
        }
        '''),
      );
      expect(tabbed.activityBarItemActiveBackground, const Color(0xFF04395E));
      expect(tabbed.activityBarItemHoverBackground, const Color(0xFF2A2D2E));

      // The dedicated keys win over the tab family.
      final explicit = WorkbenchTheme.fromVscodeColorMap(
        loader.parse('''
        {
          "name": "Explicit",
          "type": "vs-dark",
          "colors": {
            "modernTab.activeBackground": "#04395E",
            "modernActivityBarItem.activeBackground": "#0078D4",
            "modernActivityBarItem.activeForeground": "#FFFFFF"
          }
        }
        '''),
      );
      expect(explicit.activityBarItemActiveBackground, const Color(0xFF0078D4));
      expect(explicit.activityBarItemActiveForeground, const Color(0xFFFFFFFF));
    });

    test('workbenchBackdrop reads titleBar.activeBackground', () {
      // `floatingPanels.css` paints the ground behind the cards from
      // `titleBar.activeBackground`, which a theme may set two shades apart
      // from `editor.background` — the shade the gutters showed before.
      final map = loader.parse('''
        {
          "name": "Backdrop Test",
          "type": "vs-dark",
          "colors": {
            "editor.background": "#121314",
            "titleBar.activeBackground": "#191A1B"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.workbenchBackdrop, const Color(0xFF191A1B));
      expect(theme.workbenchBackdrop, isNot(theme.editorBackground));
    });

    test('workbenchBackdrop falls back to the title bar strip default', () {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      // Same key the menu bar strip already resolves, so the two cannot drift.
      expect(theme.workbenchBackdrop, theme.menuBarBackground);
    });

    test('copyWith and lerp carry the Modern UI tokens', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      expect(
        base.copyWith(foreground: const Color(0xFFFF0000)).surfaceBorder,
        base.surfaceBorder,
      );
      expect(
        base.copyWith(surfaceBorder: const Color(0xFF00FF00)).surfaceBorder,
        const Color(0xFF00FF00),
      );

      expect(
        base.copyWith(sashGripForeground: const Color(0xFF00FF00)),
        isNot(base),
      );
      expect(
        base
            .copyWith(sashGripForeground: const Color(0xFF00FF00))
            .sashGripForeground,
        const Color(0xFF00FF00),
      );

      final other = base.copyWith(
        surfaceBackground: const Color(0xFF000000),
        activityBarItemActiveBackground: const Color(0xFF000000),
        sashGripForeground: const Color(0xFF000000),
      );
      final mid = base.lerp(other, 0.5);
      expect(
        mid.sashGripForeground,
        Color.lerp(base.sashGripForeground, other.sashGripForeground, 0.5),
      );
      expect(
        mid.surfaceBackground,
        Color.lerp(base.surfaceBackground, other.surfaceBackground, 0.5),
      );
      expect(
        mid.activityBarItemActiveBackground,
        Color.lerp(
          base.activityBarItemActiveBackground,
          other.activityBarItemActiveBackground,
          0.5,
        ),
      );
    });
  });

  group(
    'WorkbenchTheme secondary button tokens (§spec:chrome-material-theming)',
    () {
      test('fall back to neutral surfaces when button.secondary* omitted', () {
        final theme = WorkbenchTheme.fromVscodeColorMap(
          const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
        );
        // VS Code registry: button.secondaryBackground defaults to
        // list.hoverBackground; button.secondaryForeground to foreground.
        expect(theme.buttonSecondaryBackground, theme.listHoverBackground);
        expect(theme.buttonSecondaryForeground, theme.foreground);
      });

      test('honour explicit button.secondary* tokens when present', () {
        final map = loader.parse('''
        {
          "name": "Secondary Test",
          "type": "vs-dark",
          "colors": {
            "button.secondaryBackground": "#3A3D41",
            "button.secondaryForeground": "#CCCCCC"
          }
        }
        ''');
        final theme = WorkbenchTheme.fromVscodeColorMap(map);
        expect(theme.buttonSecondaryBackground, const Color(0xFF3A3D41));
        expect(theme.buttonSecondaryForeground, const Color(0xFFCCCCCC));
      });

      test('copyWith preserves secondary button tokens when unspecified', () {
        final base = WorkbenchTheme.fromVscodeColorMap(
          const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
        );
        final modified = base.copyWith(foreground: const Color(0xFFFF0000));
        expect(
          modified.buttonSecondaryBackground,
          equals(base.buttonSecondaryBackground),
        );
        expect(
          modified.buttonSecondaryForeground,
          equals(base.buttonSecondaryForeground),
        );
      });

      test('copyWith overrides secondary button tokens when specified', () {
        final base = WorkbenchTheme.fromVscodeColorMap(
          const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
        );
        const bg = Color(0xFF112233);
        const fg = Color(0xFF445566);
        final modified = base.copyWith(
          buttonSecondaryBackground: bg,
          buttonSecondaryForeground: fg,
        );
        expect(modified.buttonSecondaryBackground, equals(bg));
        expect(modified.buttonSecondaryForeground, equals(fg));
      });

      test('lerp interpolates secondary button colours', () {
        final a = WorkbenchTheme.fromVscodeColorMap(
          const VscodeColorMap(name: 'A', baseType: 'vs-dark', colors: {}),
        ).copyWith(buttonSecondaryBackground: const Color(0xFF000000));
        final b = a.copyWith(
          buttonSecondaryBackground: const Color(0xFFFFFFFF),
        );
        final mid = a.lerp(b, 0.5);
        expect(mid.buttonSecondaryBackground, isNot(const Color(0xFF000000)));
        expect(mid.buttonSecondaryBackground, isNot(const Color(0xFFFFFFFF)));
      });
    },
  );

  group('WorkbenchTheme popup menu tokens (§spec:chrome-material-theming)', () {
    // Upstream registry, source-verified against
    // src/vs/platform/theme/common/colors/menuColors.ts and the
    // `defaultMenuStyles` that paint menus (defaultStyles.ts):
    // menu.background defaults to dropdown.background, menu.foreground to
    // dropdown.foreground, the highlighted row to list.hoverBackground /
    // list.hoverForeground, menu.separatorBackground to
    // transparent(foreground, 0.2), the panel border to
    // `menu.border ?? editorWidget.border`, and menu.selectionBorder to
    // null outside high contrast.
    test('fall back to their upstream defaults when menu.* omitted', () {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      expect(theme.menuBackground, theme.dropdownBackground);
      expect(theme.menuForeground, const Color(0xFFF0F0F0));
      expect(theme.menuBorder, theme.foreground.withValues(alpha: 0.2));
      expect(theme.menuSelectionBackground, theme.listHoverBackground);
      expect(theme.menuSelectionForeground, theme.menuForeground);
      expect(theme.menuSelectionBorder, isNull);
      expect(
        theme.menuSeparatorBackground,
        theme.foreground.withValues(alpha: 0.2),
      );
    });

    test('take foreground for dropdown.foreground in light themes', () {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs', colors: {}),
      );
      expect(theme.menuForeground, theme.foreground);
    });

    test('chain through dropdown.* and list.* before the literals', () {
      final map = loader.parse('''
        {
          "name": "Chain Test",
          "type": "vs-dark",
          "colors": {
            "dropdown.background": "#101112",
            "dropdown.foreground": "#131415",
            "list.hoverBackground": "#161718",
            "list.hoverForeground": "#191A1B"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.menuBackground, const Color(0xFF101112));
      expect(theme.menuForeground, const Color(0xFF131415));
      expect(theme.menuSelectionBackground, const Color(0xFF161718));
      expect(theme.menuSelectionForeground, const Color(0xFF191A1B));
    });

    test('honour explicit menu.* tokens when present', () {
      final map = loader.parse('''
        {
          "name": "Menu Test",
          "type": "vs-dark",
          "colors": {
            "dropdown.background": "#101112",
            "menu.background": "#1F1F1F",
            "menu.foreground": "#CCCCCC",
            "menu.border": "#454545",
            "menu.selectionBackground": "#0078D4",
            "menu.selectionForeground": "#FFFFFF",
            "menu.selectionBorder": "#00FF00",
            "menu.separatorBackground": "#2A2B2C"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.menuBackground, const Color(0xFF1F1F1F));
      expect(theme.menuForeground, const Color(0xFFCCCCCC));
      expect(theme.menuBorder, const Color(0xFF454545));
      // menu.selection* are registered but unread upstream: the row keeps
      // the list hover pair.
      expect(theme.menuSelectionBackground, theme.listHoverBackground);
      expect(theme.menuSelectionForeground, const Color(0xFFCCCCCC));
      expect(theme.menuSelectionBorder, const Color(0xFF00FF00));
      expect(theme.menuSeparatorBackground, const Color(0xFF2A2B2C));
    });

    test('Dark Modern separates the menu fill from the panel fill', () async {
      final map = await loader.loadAsset('dark_modern.json');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.menuBackground, isNot(equals(theme.panelBackground)));
    });

    test('copyWith preserves menu tokens when unspecified', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      final modified = base.copyWith(foreground: const Color(0xFFFF0000));
      expect(modified.menuBackground, equals(base.menuBackground));
      expect(modified.menuForeground, equals(base.menuForeground));
      expect(
        modified.menuSelectionBackground,
        equals(base.menuSelectionBackground),
      );
      expect(
        modified.menuSeparatorBackground,
        equals(base.menuSeparatorBackground),
      );
    });

    test('lerp interpolates menu colours', () {
      final a = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'A', baseType: 'vs-dark', colors: {}),
      ).copyWith(menuBackground: const Color(0xFF000000));
      final b = a.copyWith(menuBackground: const Color(0xFFFFFFFF));
      final mid = a.lerp(b, 0.5);
      expect(mid.menuBackground, isNot(equals(a.menuBackground)));
      expect(mid.menuBackground, isNot(equals(b.menuBackground)));
    });
  });

  group('WorkbenchTheme dropdown tokens (§spec:chrome-material-theming)', () {
    // Upstream registry, source-verified against
    // src/vs/platform/theme/common/colors/inputColors.ts:
    //   dropdown.background     → #3C3C3C dark / white light
    //   dropdown.foreground     → #F0F0F0 dark / foreground light
    //   dropdown.border         → dropdown.background dark / #CECECE light
    //   dropdown.listBackground → null dark and light
    // and against src/vs/base/browser/ui/selectBox/selectBoxCustom.ts, which
    // paints the open list with
    // `asCssValueWithDefault(selectListBackground, background)` — so the list
    // falls back to the trigger fill, never to a Material surface.
    test('fall back to their upstream defaults in a dark theme', () {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      expect(theme.dropdownBackground, const Color(0xFF3C3C3C));
      expect(theme.dropdownForeground, const Color(0xFFF0F0F0));
      expect(theme.dropdownBorder, theme.dropdownBackground);
      expect(theme.dropdownListBackground, theme.dropdownBackground);
    });

    test('fall back to their upstream defaults in a light theme', () {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs', colors: {}),
      );
      expect(theme.dropdownBackground, const Color(0xFFFFFFFF));
      expect(theme.dropdownForeground, theme.foreground);
      expect(theme.dropdownBorder, const Color(0xFFCECECE));
      expect(theme.dropdownListBackground, theme.dropdownBackground);
    });

    test('the list falls back to the trigger fill a theme does set', () {
      // The #30 defect: a theme that colours only `dropdown.background`
      // still gets a themed list, because upstream defaults the list token
      // to the trigger fill rather than leaving it unresolved.
      final map = loader.parse('''
        {
          "name": "Trigger Only",
          "type": "vs-dark",
          "colors": {"dropdown.background": "#101112"}
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.dropdownListBackground, const Color(0xFF101112));
      expect(theme.dropdownBorder, const Color(0xFF101112));
    });

    test('honour explicit dropdown.* tokens when present', () {
      final map = loader.parse('''
        {
          "name": "Dropdown Test",
          "type": "vs-dark",
          "colors": {
            "dropdown.background": "#101112",
            "dropdown.foreground": "#131415",
            "dropdown.border": "#161718",
            "dropdown.listBackground": "#191A1B"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.dropdownBackground, const Color(0xFF101112));
      expect(theme.dropdownForeground, const Color(0xFF131415));
      expect(theme.dropdownBorder, const Color(0xFF161718));
      expect(theme.dropdownListBackground, const Color(0xFF191A1B));
    });

    test('copyWith preserves dropdown tokens when unspecified', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      final modified = base.copyWith(foreground: const Color(0xFFFF0000));
      expect(modified.dropdownForeground, equals(base.dropdownForeground));
      expect(modified.dropdownBorder, equals(base.dropdownBorder));
      expect(
        modified.dropdownListBackground,
        equals(base.dropdownListBackground),
      );
    });

    test('lerp interpolates dropdown colours', () {
      final a = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'A', baseType: 'vs-dark', colors: {}),
      ).copyWith(dropdownListBackground: const Color(0xFF000000));
      final b = a.copyWith(dropdownListBackground: const Color(0xFFFFFFFF));
      final mid = a.lerp(b, 0.5);
      expect(
        mid.dropdownListBackground,
        isNot(equals(const Color(0xFF000000))),
      );
      expect(
        mid.dropdownListBackground,
        isNot(equals(const Color(0xFFFFFFFF))),
      );
    });

    test('a differing dropdown token breaks equality', () {
      final a = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'A', baseType: 'vs-dark', colors: {}),
      );
      expect(
        a.copyWith(dropdownListBackground: const Color(0xFF123456)),
        isNot(equals(a)),
      );
      expect(
        a.copyWith(dropdownForeground: const Color(0xFF123456)),
        isNot(equals(a)),
      );
      expect(
        a.copyWith(dropdownBorder: const Color(0xFF123456)),
        isNot(equals(a)),
      );
    });
  });

  group('WorkbenchTheme.copyWith / lerp', () {
    final base = WorkbenchTheme.fromVscodeColorMap(
      const VscodeColorMap(name: 'Dark', baseType: 'vs-dark', colors: {}),
    );

    test('copyWith preserves surfaceTone when unspecified', () {
      final modified = base.copyWith(foreground: const Color(0xFFFF0000));
      expect(modified.surfaceTone, equals(base.surfaceTone));
    });

    test('copyWith overrides surfaceTone when specified', () {
      final modified = base.copyWith(surfaceTone: 42);
      expect(modified.surfaceTone, equals(42));
    });

    test('lerp interpolates surfaceTone linearly', () {
      final a = base.copyWith(surfaceTone: 0);
      final b = base.copyWith(surfaceTone: 100);
      final mid = a.lerp(b, 0.5);
      expect(mid.surfaceTone, closeTo(50, 1e-9));
    });

    test('copyWith preserves notification tokens when unspecified', () {
      final modified = base.copyWith(foreground: const Color(0xFFFF0000));
      expect(
        modified.notificationBackground,
        equals(base.notificationBackground),
      );
      expect(modified.notificationBorder, equals(base.notificationBorder));
      expect(
        modified.notificationActionBackground,
        equals(base.notificationActionBackground),
      );
    });

    test('copyWith overrides notification tokens when specified', () {
      const accent = Color(0xFFAB1234);
      final modified = base.copyWith(notificationProgressFill: accent);
      expect(modified.notificationProgressFill, equals(accent));
      // Untouched fields keep their prior values.
      expect(
        modified.notificationBackground,
        equals(base.notificationBackground),
      );
    });

    test('lerp interpolates notification colours', () {
      final a = base.copyWith(notificationBackground: const Color(0xFF000000));
      final b = base.copyWith(notificationBackground: const Color(0xFFFFFFFF));
      final mid = a.lerp(b, 0.5);
      // Mid-grey on a linear lerp — exact midpoint depends on Flutter's
      // Color.lerp implementation, so just assert it's neither endpoint.
      expect(
        mid.notificationBackground,
        isNot(equals(a.notificationBackground)),
      );
      expect(
        mid.notificationBackground,
        isNot(equals(b.notificationBackground)),
      );
    });
  });

  group(
    'WorkbenchTheme chrome typography canon (§spec:chrome-typography-canon)',
    () {
      // Source-cited literals mirror VS Code's workbench CSS. Pin every
      // chrome semantic token so a stray edit fails loudly — typography
      // drift was the failure mode the canon exists to remove.
      final theme = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'Canon', baseType: 'vs-dark', colors: {}),
      );

      test(
        'sidebarOrPanelHeading is 12 / w600 '
        '(fontRamp.css .title-label h2)',
        () {
          expect(theme.sidebarOrPanelHeading.fontSize, 12);
          expect(theme.sidebarOrPanelHeading.fontWeight, FontWeight.w600);
        },
      );

      test(
        'baseSidebarOrPanelHeading is 11 / w400 (part.css .title-label h2)',
        () {
          expect(theme.baseSidebarOrPanelHeading.fontSize, 11);
          expect(theme.baseSidebarOrPanelHeading.fontWeight, FontWeight.w400);
        },
      );

      test('sectionTitle is 12 / w600 (fontRamp.css .pane-header .title)', () {
        expect(theme.sectionTitle.fontSize, 12);
        expect(theme.sectionTitle.fontWeight, FontWeight.w600);
      });

      test('baseSectionTitle is 11 / w700 (paneview.css .pane-header)', () {
        expect(theme.baseSectionTitle.fontSize, 11);
        expect(theme.baseSectionTitle.fontWeight, FontWeight.w700);
      });

      test('bodyText is 13 / w400 (part.css .part > .content)', () {
        expect(theme.bodyText.fontSize, 13);
        expect(theme.bodyText.fontWeight, FontWeight.w400);
      });

      test('labelText is 13 / w600 (settingsEditor2.css)', () {
        expect(theme.labelText.fontSize, 13);
        expect(theme.labelText.fontWeight, FontWeight.w600);
      });

      test('statusText is 12 / w400 (statusbarpart.css)', () {
        expect(theme.statusText.fontSize, 12);
        expect(theme.statusText.fontWeight, FontWeight.w400);
      });

      test('statusBarTextStyle is 12 / w400 (statusbarpart.css)', () {
        expect(theme.statusBarTextStyle.fontSize, 12);
        expect(theme.statusBarTextStyle.fontWeight, FontWeight.w400);
      });

      test('buttonTextStyle is 12 / w400 (button.css)', () {
        expect(theme.buttonTextStyle.fontSize, 12);
        expect(theme.buttonTextStyle.fontWeight, FontWeight.w400);
      });

      test('captionText is 12 / w400 (inherits body)', () {
        expect(theme.captionText.fontSize, 12);
        expect(theme.captionText.fontWeight, FontWeight.w400);
      });

      test('helperStyle is 12 / w400 (caption tier)', () {
        expect(theme.helperStyle.fontSize, 12);
        expect(theme.helperStyle.fontWeight, FontWeight.w400);
      });

      test('smallText is 10 / w400 (paneCompositePart.css badge tier)', () {
        expect(theme.smallText.fontSize, 10);
        expect(theme.smallText.fontWeight, FontWeight.w400);
      });

      test('chromeFontFamily default null → resolves to platform UI sans', () {
        // Family rule: chrome `fontFamily` defaults to null so Flutter
        // resolves to the platform's default UI font, matching VS Code's
        // `-apple-system` / `Segoe UI` / `system-ui` selectors.
        expect(theme.sectionTitle.fontFamily, isNull);
        expect(theme.bodyText.fontFamily, isNull);
        expect(theme.labelText.fontFamily, isNull);
        expect(theme.statusBarTextStyle.fontFamily, isNull);
        expect(theme.buttonTextStyle.fontFamily, isNull);
        expect(theme.helperStyle.fontFamily, isNull);
        expect(theme.smallText.fontFamily, isNull);
        expect(theme.sidebarOrPanelHeading.fontFamily, isNull);
      });

      test('chromeFontFamily override propagates uniformly', () {
        final overridden = WorkbenchTheme.fromVscodeColorMap(
          const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
          chromeFontFamily: 'Inter',
        );
        expect(overridden.sectionTitle.fontFamily, 'Inter');
        expect(overridden.bodyText.fontFamily, 'Inter');
        expect(overridden.labelText.fontFamily, 'Inter');
        expect(overridden.statusBarTextStyle.fontFamily, 'Inter');
        expect(overridden.buttonTextStyle.fontFamily, 'Inter');
        expect(overridden.helperStyle.fontFamily, 'Inter');
        expect(overridden.smallText.fontFamily, 'Inter');
        expect(overridden.sidebarOrPanelHeading.fontFamily, 'Inter');
      });
    },
  );

  group(
    'WorkbenchTheme editor-derived surfaces (§spec:editor-derived-surfaces)',
    () {
      // editor.fontFamily / editor.fontSize defaults mirror VS Code's
      // EDITOR_FONT_DEFAULTS per platform. Tests pin the host platform's
      // primary family so a drift fails loudly.
      test('macOS default editorFontFamily is Menlo (size 12)', () {
        final original = debugDefaultTargetPlatformOverride;
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = original);
        final theme = WorkbenchTheme.fromVscodeColorMap(
          const VscodeColorMap(name: 'Mac', baseType: 'vs-dark', colors: {}),
        );
        expect(theme.editorFontFamily, 'Menlo');
        expect(theme.editorFontSize, 12);
        expect(theme.editorStyle.fontFamily, 'Menlo');
        expect(theme.editorStyle.fontSize, 12);
      });

      test('Windows default editorFontFamily is Consolas (size 14)', () {
        final original = debugDefaultTargetPlatformOverride;
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = original);
        final theme = WorkbenchTheme.fromVscodeColorMap(
          const VscodeColorMap(name: 'Win', baseType: 'vs-dark', colors: {}),
        );
        expect(theme.editorFontFamily, 'Consolas');
        expect(theme.editorFontSize, 14);
        expect(theme.editorStyle.fontFamily, 'Consolas');
        expect(theme.editorStyle.fontSize, 14);
      });

      test('Linux default editorFontFamily is "Droid Sans Mono" (size 14)', () {
        final original = debugDefaultTargetPlatformOverride;
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        addTearDown(() => debugDefaultTargetPlatformOverride = original);
        final theme = WorkbenchTheme.fromVscodeColorMap(
          const VscodeColorMap(name: 'Linux', baseType: 'vs-dark', colors: {}),
        );
        expect(theme.editorFontFamily, 'Droid Sans Mono');
        expect(theme.editorFontSize, 14);
      });

      test('editorFontFamily override flows through editorStyle', () {
        final theme = WorkbenchTheme.fromVscodeColorMap(
          const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
          editorFontFamily: 'Inconsolata',
        );
        expect(theme.editorFontFamily, 'Inconsolata');
        expect(theme.editorStyle.fontFamily, 'Inconsolata');
      });

      test('editorFontSize override flows through editorStyle', () {
        final theme = WorkbenchTheme.fromVscodeColorMap(
          const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
          editorFontSize: 16,
        );
        expect(theme.editorFontSize, 16);
        expect(theme.editorStyle.fontSize, 16);
      });

      test('loglineMessage derives from editorStyle (same family)', () {
        // §spec:editor-derived-surfaces: loglineMessage rebases on editorStyle.copyWith — the
        // family resolution lives in one place so a host override flows
        // through every editor-derived surface.
        final theme = WorkbenchTheme.fromVscodeColorMap(
          const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
          editorFontFamily: 'Inconsolata',
        );
        expect(theme.loglineMessage.fontFamily, theme.editorStyle.fontFamily);
        expect(theme.loglineMessage.fontFamily, 'Inconsolata');
      });

      test('valueText derives from editorStyle (same family)', () {
        // §spec:editor-derived-surfaces: valueText sits in the editor canon alongside log lines
        // — DRO numerics inherit the editor family rather than a bespoke
        // chrome one.
        final theme = WorkbenchTheme.fromVscodeColorMap(
          const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
          editorFontFamily: 'Inconsolata',
        );
        expect(theme.valueText.fontFamily, theme.editorStyle.fontFamily);
        expect(theme.valueText.fontFamily, 'Inconsolata');
      });
    },
  );

  group('WorkbenchTheme equality', () {
    const json = '''
    {
      "name": "Eq Test",
      "type": "vs-dark",
      "colors": {
        "editor.background": "#1F1F1F",
        "editor.foreground": "#CCCCCC",
        "statusBar.background": "#007ACC"
      },
      "tokenColors": [
        {"scope": "comment", "settings": {"foreground": "#6A9955", "fontStyle": "italic"}},
        {"scope": ["keyword", "storage"], "settings": {"foreground": "#569CD6"}}
      ]
    }''';

    test(
      'two themes built from separate parses of the same JSON are equal',
      () {
        // The host-rebuilds-each-frame path: independent parses produce
        // distinct TokenTheme instances, so value equality must compare
        // the token rules — not just object identity — for Flutter to
        // elide ThemeExtension-driven rebuilds.
        final a = WorkbenchTheme.fromVscodeColorMap(loader.parse(json));
        final b = WorkbenchTheme.fromVscodeColorMap(loader.parse(json));
        expect(a, equals(b));
        expect(a.hashCode, equals(b.hashCode));
      },
    );

    test('copyWith with no changes preserves equality', () {
      final a = WorkbenchTheme.fromVscodeColorMap(loader.parse(json));
      expect(a.copyWith(), equals(a));
      expect(a.copyWith().hashCode, equals(a.hashCode));
    });

    test('changing a single field breaks equality', () {
      final a = WorkbenchTheme.fromVscodeColorMap(loader.parse(json));
      final b = a.copyWith(foreground: const Color(0xFF123456));
      expect(b, isNot(equals(a)));
    });

    test('differing token themes break equality', () {
      final a = WorkbenchTheme.fromVscodeColorMap(loader.parse(json));
      final other = loader.parse('''
      {
        "name": "Eq Test",
        "type": "vs-dark",
        "colors": {"editor.background": "#1F1F1F", "editor.foreground": "#CCCCCC", "statusBar.background": "#007ACC"},
        "tokenColors": [
          {"scope": "comment", "settings": {"foreground": "#FF0000"}}
        ]
      }''');
      final b = WorkbenchTheme.fromVscodeColorMap(other);
      expect(b, isNot(equals(a)));
    });
  });

  group('WorkbenchTheme split-button token family (§spec:split-button)', () {
    // Upstream registry, source-verified against
    // src/vs/platform/theme/common/colors/inputColors.ts: button.separator
    // defaults to transparent(button.foreground, .4), button.secondaryBorder
    // to transparent(foreground, 0.15) outside high contrast, and
    // button.secondaryHoverBackground to lighten(list.hoverBackground, 0.2).
    test('fall back to the registry chains when the theme omits them', () {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      expect(
        theme.buttonSeparator,
        theme.buttonForeground.withValues(
          alpha: theme.buttonForeground.a * 0.4,
        ),
      );
      expect(
        theme.buttonSecondaryBorder,
        theme.foreground.withValues(alpha: theme.foreground.a * 0.15),
      );
      final hover = HSLColor.fromColor(theme.listHoverBackground);
      expect(
        theme.buttonSecondaryHoverBackground,
        hover.withLightness(clampDouble(hover.lightness * 1.2, 0, 1)).toColor(),
      );
    });

    test('the hover fallback is lighter than the surface it derives from', () {
      // `lighten` scales HSL lightness, so the fallback has to read as a
      // hover *state* rather than repeating the resting fill.
      final theme = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      expect(
        HSLColor.fromColor(theme.buttonSecondaryHoverBackground).lightness,
        greaterThan(HSLColor.fromColor(theme.listHoverBackground).lightness),
      );
    });

    test('honour explicit tokens when present, alpha included', () {
      final map = loader.parse('''
        {
          "name": "Split Test",
          "type": "vs-dark",
          "colors": {
            "button.separator": "#ffffff66",
            "button.secondaryBorder": "#3A3D41",
            "button.secondaryHoverBackground": "#45494E"
          }
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.buttonSeparator, const Color(0x66FFFFFF));
      expect(theme.buttonSecondaryBorder, const Color(0xFF3A3D41));
      expect(theme.buttonSecondaryHoverBackground, const Color(0xFF45494E));
    });

    test('the separator fallback follows an overridden button.foreground', () {
      // The registry chains the separator through button.foreground, so a
      // theme that restyles the label moves the pipe with it.
      final map = loader.parse('''
        {
          "name": "Separator Chain",
          "type": "vs-dark",
          "colors": {"button.foreground": "#112233"}
        }
        ''');
      final theme = WorkbenchTheme.fromVscodeColorMap(map);
      expect(theme.buttonSeparator, const Color(0x66112233));
    });

    test('copyWith preserves the family when unspecified', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      final modified = base.copyWith(foreground: const Color(0xFFFF0000));
      expect(modified.buttonSeparator, equals(base.buttonSeparator));
      expect(
        modified.buttonSecondaryBorder,
        equals(base.buttonSecondaryBorder),
      );
      expect(
        modified.buttonSecondaryHoverBackground,
        equals(base.buttonSecondaryHoverBackground),
      );
    });

    test('copyWith overrides the family when specified', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      const separator = Color(0xFF112233);
      const border = Color(0xFF445566);
      const hover = Color(0xFF778899);
      final modified = base.copyWith(
        buttonSeparator: separator,
        buttonSecondaryBorder: border,
        buttonSecondaryHoverBackground: hover,
      );
      expect(modified.buttonSeparator, equals(separator));
      expect(modified.buttonSecondaryBorder, equals(border));
      expect(modified.buttonSecondaryHoverBackground, equals(hover));
    });

    test('lerp interpolates the family', () {
      final a = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'A', baseType: 'vs-dark', colors: {}),
      ).copyWith(
        buttonSeparator: const Color(0xFF000000),
        buttonSecondaryBorder: const Color(0xFF000000),
        buttonSecondaryHoverBackground: const Color(0xFF000000),
      );
      final b = a.copyWith(
        buttonSeparator: const Color(0xFFFFFFFF),
        buttonSecondaryBorder: const Color(0xFFFFFFFF),
        buttonSecondaryHoverBackground: const Color(0xFFFFFFFF),
      );
      final mid = a.lerp(b, 0.5);
      for (final colour in [
        mid.buttonSeparator,
        mid.buttonSecondaryBorder,
        mid.buttonSecondaryHoverBackground,
      ]) {
        expect(colour, isNot(const Color(0xFF000000)));
        expect(colour, isNot(const Color(0xFFFFFFFF)));
      }
    });

    test('a differing family member breaks equality', () {
      final a = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'A', baseType: 'vs-dark', colors: {}),
      );
      expect(a.copyWith(buttonSeparator: const Color(0xFF010203)), isNot(a));
      expect(
        a.copyWith(buttonSecondaryBorder: const Color(0xFF010203)),
        isNot(a),
      );
      expect(
        a.copyWith(buttonSecondaryHoverBackground: const Color(0xFF010203)),
        isNot(a),
      );
    });
  });

  group('WorkbenchTheme editor tab tokens (§spec:editor-tab-rendering)', () {
    test('fall back to the upstream registry defaults when omitted', () {
      final dark = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      // theme.ts: editorGroupHeader.tabsBackground #252526 dark / #F3F3F3
      // light; tab.inactiveForeground is tab.activeForeground at 0.5 dark /
      // 0.7 light; tab.activeBorderTop and tab.activeBorder register null.
      expect(dark.editorGroupHeaderTabsBackground, const Color(0xFF252526));
      expect(dark.tabActiveForeground, const Color(0xFFFFFFFF));
      expect(
        dark.tabInactiveForeground,
        const Color(0xFFFFFFFF).withValues(alpha: 0.5),
      );
      expect(dark.tabActiveBorderTop, isNull);
      expect(dark.tabActiveBorder, isNull);

      final light = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs', colors: {}),
      );
      expect(light.editorGroupHeaderTabsBackground, const Color(0xFFF3F3F3));
      expect(
        light.tabInactiveForeground,
        const Color(0xFF333333).withValues(alpha: 0.7),
      );
    });

    test('the inactive foreground follows a theme-set active foreground', () {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        loader.parse('''
        {
          "name": "Tab Fg",
          "type": "vs-dark",
          "colors": { "tab.activeForeground": "#FF0000" }
        }
        '''),
      );
      expect(
        theme.tabInactiveForeground,
        const Color(0xFFFF0000).withValues(alpha: 0.5),
      );
    });

    test('Dark Modern sets the strip, borders and label colours', () async {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        await loader.loadAsset('dark_modern.json'),
      );
      expect(theme.editorGroupHeaderTabsBackground, const Color(0xFF181818));
      expect(theme.tabActiveBorderTop, const Color(0xFF0078D4));
      expect(theme.tabActiveBorder, const Color(0xFF1F1F1F));
      expect(theme.tabInactiveForeground, const Color(0xFF9D9D9D));
    });

    test('the drop indicator reads tab.dragAndDropBorder, defaulting to '
        'tab.activeForeground', () {
      // theme.ts registers tab.dragAndDropBorder as tab.activeForeground in
      // dark and light themes.
      final fallback = WorkbenchTheme.fromVscodeColorMap(
        loader.parse('''
        {
          "name": "Dnd",
          "type": "vs-dark",
          "colors": { "tab.activeForeground": "#FF0000" }
        }
        '''),
      );
      expect(fallback.tabDragAndDropBorder, const Color(0xFFFF0000));

      final set = WorkbenchTheme.fromVscodeColorMap(
        loader.parse('''
        {
          "name": "Dnd",
          "type": "vs",
          "colors": { "tab.dragAndDropBorder": "#00FF00" }
        }
        '''),
      );
      expect(set.tabDragAndDropBorder, const Color(0xFF00FF00));
    });

    test('the label sits on the editor tab tier (13 / w400)', () {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      expect(theme.editorTabLabel.fontSize, 13);
      expect(theme.editorTabLabel.fontWeight, FontWeight.w400);
    });

    test('copyWith, lerp and equality carry the editor tab tokens', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      const red = Color(0xFFFF0000);
      final other = base.copyWith(
        editorGroupHeaderTabsBackground: red,
        tabActiveBorderTop: red,
        tabActiveBorder: red,
        tabDragAndDropBorder: red,
        editorTabLabel: base.editorTabLabel.copyWith(fontSize: 20),
      );
      expect(other.tabDragAndDropBorder, red);
      expect(other.editorGroupHeaderTabsBackground, red);
      expect(other.tabActiveBorderTop, red);
      expect(other.tabActiveBorder, red);
      expect(other.editorTabLabel.fontSize, 20);
      expect(
        base.copyWith(foreground: red).editorGroupHeaderTabsBackground,
        base.editorGroupHeaderTabsBackground,
      );

      final mid = base.lerp(other, 0.5);
      expect(
        mid.editorGroupHeaderTabsBackground,
        Color.lerp(base.editorGroupHeaderTabsBackground, red, 0.5),
      );
      expect(mid.tabActiveBorderTop, Color.lerp(null, red, 0.5));
      expect(
        mid.tabDragAndDropBorder,
        Color.lerp(base.tabDragAndDropBorder, red, 0.5),
      );

      for (final changed in [
        base.copyWith(tabDragAndDropBorder: red),
        base.copyWith(editorGroupHeaderTabsBackground: red),
        base.copyWith(tabActiveBorderTop: red),
        base.copyWith(tabActiveBorder: red),
        base.copyWith(editorTabLabel: other.editorTabLabel),
      ]) {
        expect(changed, isNot(base));
        expect(changed.hashCode, isNot(base.hashCode));
      }
    });
  });

  group('WorkbenchTheme Modern UI editor tab tokens '
      '(§spec:editor-tab-rendering)', () {
    WorkbenchTheme parse(String type, String colors) =>
        WorkbenchTheme.fromVscodeColorMap(
          loader.parse('{"name": "X", "type": "$type", "colors": {$colors}}'),
        );

    test('fall back to the list colours when the theme sets no tab key', () {
      // theme.ts: modernEditorTab.* registers as modernTab.*, which registers
      // as the list colours; listColors.ts: list.inactiveSelectionBackground
      // #37373D dark / #E4E6F1 light, list.hoverBackground #2A2D2E / #F0F0F0.
      final dark = parse('vs-dark', '');
      expect(dark.modernEditorTabActiveBackground, const Color(0xFF37373D));
      expect(dark.modernEditorTabHoverBackground, const Color(0xFF2A2D2E));
      expect(
        dark.modernEditorTabActiveHoverBackground,
        const Color(0xFF2A2D2E),
      );
      expect(dark.modernEditorTabActiveForeground, dark.foreground);
      expect(dark.modernEditorTabHoverForeground, dark.foreground);
      // tabs.css: color-mix(in srgb, var(--vscode-foreground) 50%,
      // transparent).
      expect(
        dark.modernEditorTabInactiveForeground,
        dark.foreground.withValues(alpha: dark.foreground.a / 2),
      );

      final light = parse('vs', '');
      expect(light.modernEditorTabActiveBackground, const Color(0xFFE4E6F1));
      expect(light.modernEditorTabHoverBackground, const Color(0xFFF0F0F0));
    });

    test('each key falls back through modernTab.* to the list colours', () {
      final list = parse('vs-dark', '''
        "list.inactiveSelectionBackground": "#010101",
        "list.inactiveSelectionForeground": "#020202",
        "list.hoverBackground": "#030303",
        "list.hoverForeground": "#040404"
      ''');
      expect(list.modernEditorTabActiveBackground, const Color(0xFF010101));
      expect(list.modernEditorTabActiveForeground, const Color(0xFF020202));
      expect(list.modernEditorTabHoverBackground, const Color(0xFF030303));
      expect(
        list.modernEditorTabActiveHoverBackground,
        const Color(0xFF030303),
      );
      expect(list.modernEditorTabHoverForeground, const Color(0xFF040404));

      final modernTab = parse('vs-dark', '''
        "list.inactiveSelectionBackground": "#010101",
        "modernTab.activeBackground": "#111111",
        "modernTab.activeForeground": "#121212",
        "modernTab.hoverBackground": "#131313",
        "modernTab.hoverForeground": "#141414"
      ''');
      expect(
        modernTab.modernEditorTabActiveBackground,
        const Color(0xFF111111),
      );
      expect(
        modernTab.modernEditorTabActiveForeground,
        const Color(0xFF121212),
      );
      expect(modernTab.modernEditorTabHoverBackground, const Color(0xFF131313));
      expect(
        modernTab.modernEditorTabActiveHoverBackground,
        const Color(0xFF131313),
      );
      expect(modernTab.modernEditorTabHoverForeground, const Color(0xFF141414));

      final editorTab = parse('vs-dark', '''
        "modernTab.activeBackground": "#111111",
        "modernEditorTab.activeBackground": "#212121",
        "modernEditorTab.activeForeground": "#222222",
        "modernEditorTab.hoverBackground": "#232323",
        "modernEditorTab.hoverForeground": "#242424"
      ''');
      expect(
        editorTab.modernEditorTabActiveBackground,
        const Color(0xFF212121),
      );
      expect(
        editorTab.modernEditorTabActiveForeground,
        const Color(0xFF222222),
      );
      expect(editorTab.modernEditorTabHoverBackground, const Color(0xFF232323));
      // theme.ts registers modernEditorTab.activeHoverBackground as
      // modernEditorTab.hoverBackground.
      expect(
        editorTab.modernEditorTabActiveHoverBackground,
        const Color(0xFF232323),
      );
      expect(editorTab.modernEditorTabHoverForeground, const Color(0xFF242424));

      final activeHover = parse('vs-dark', '''
        "modernEditorTab.activeHoverBackground": "#252525"
      ''');
      expect(
        activeHover.modernEditorTabActiveHoverBackground,
        const Color(0xFF252525),
      );
    });

    test("a theme's tab.* colours do not reach the pills", () {
      // Upstream carries tab.* onto the pills only from the user's
      // workbench.colorCustomizations (modernTabColorCustomizations.ts),
      // never from a theme file.
      final theme = parse('vs-dark', '''
        "tab.activeBackground": "#FF0000",
        "tab.hoverBackground": "#00FF00",
        "tab.activeForeground": "#0000FF",
        "tab.inactiveForeground": "#FFFF00"
      ''');
      final plain = parse('vs-dark', '');
      expect(
        theme.modernEditorTabActiveBackground,
        plain.modernEditorTabActiveBackground,
      );
      expect(
        theme.modernEditorTabHoverBackground,
        plain.modernEditorTabHoverBackground,
      );
      expect(
        theme.modernEditorTabActiveForeground,
        plain.modernEditorTabActiveForeground,
      );
      expect(
        theme.modernEditorTabInactiveForeground,
        plain.modernEditorTabInactiveForeground,
      );
    });

    test('copyWith, lerp and equality carry the tokens', () {
      final base = parse('vs-dark', '');
      const red = Color(0xFFFF0000);
      final other = base.copyWith(
        modernEditorTabActiveBackground: red,
        modernEditorTabActiveForeground: red,
        modernEditorTabInactiveForeground: red,
        modernEditorTabHoverBackground: red,
        modernEditorTabHoverForeground: red,
        modernEditorTabActiveHoverBackground: red,
      );
      expect(other.modernEditorTabActiveBackground, red);
      expect(other.modernEditorTabActiveForeground, red);
      expect(other.modernEditorTabInactiveForeground, red);
      expect(other.modernEditorTabHoverBackground, red);
      expect(other.modernEditorTabHoverForeground, red);
      expect(other.modernEditorTabActiveHoverBackground, red);

      final mid = base.lerp(other, 0.5);
      expect(
        mid.modernEditorTabActiveBackground,
        Color.lerp(base.modernEditorTabActiveBackground, red, 0.5),
      );
      expect(
        mid.modernEditorTabActiveHoverBackground,
        Color.lerp(base.modernEditorTabActiveHoverBackground, red, 0.5),
      );

      for (final changed in [
        base.copyWith(modernEditorTabActiveBackground: red),
        base.copyWith(modernEditorTabActiveForeground: red),
        base.copyWith(modernEditorTabInactiveForeground: red),
        base.copyWith(modernEditorTabHoverBackground: red),
        base.copyWith(modernEditorTabHoverForeground: red),
        base.copyWith(modernEditorTabActiveHoverBackground: red),
      ]) {
        expect(changed, isNot(base));
        expect(changed.hashCode, isNot(base.hashCode));
      }
    });
  });

  group('WorkbenchTheme editor tab scrollbar tokens '
      '(§spec:editor-tab-overflow)', () {
    test('fall back to the upstream registry defaults when omitted', () {
      // miscColors.ts: scrollbarSlider.background #797979 at 0.4 dark /
      // #646464 at 0.4 light; hoverBackground #646464 at 0.7 in both;
      // activeBackground #BFBFBF at 0.4 dark / #000000 at 0.6 light.
      final dark = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      expect(
        dark.scrollbarSliderBackground,
        const Color(0xFF797979).withValues(alpha: 0.4),
      );
      expect(
        dark.scrollbarSliderHoverBackground,
        const Color(0xFF646464).withValues(alpha: 0.7),
      );
      expect(
        dark.scrollbarSliderActiveBackground,
        const Color(0xFFBFBFBF).withValues(alpha: 0.4),
      );

      final light = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs', colors: {}),
      );
      expect(
        light.scrollbarSliderBackground,
        const Color(0xFF646464).withValues(alpha: 0.4),
      );
      expect(
        light.scrollbarSliderHoverBackground,
        const Color(0xFF646464).withValues(alpha: 0.7),
      );
      expect(
        light.scrollbarSliderActiveBackground,
        const Color(0xFF000000).withValues(alpha: 0.6),
      );
    });

    test('read the theme keys', () {
      final theme = WorkbenchTheme.fromVscodeColorMap(
        loader.parse('''
        {
          "name": "Slider",
          "type": "vs-dark",
          "colors": {
            "scrollbarSlider.background": "#010203",
            "scrollbarSlider.hoverBackground": "#040506",
            "scrollbarSlider.activeBackground": "#070809"
          }
        }
        '''),
      );
      expect(theme.scrollbarSliderBackground, const Color(0xFF010203));
      expect(theme.scrollbarSliderHoverBackground, const Color(0xFF040506));
      expect(theme.scrollbarSliderActiveBackground, const Color(0xFF070809));
    });

    test('copyWith, lerp and equality carry the tokens', () {
      final base = WorkbenchTheme.fromVscodeColorMap(
        const VscodeColorMap(name: 'X', baseType: 'vs-dark', colors: {}),
      );
      const red = Color(0xFFFF0000);
      final other = base.copyWith(
        scrollbarSliderBackground: red,
        scrollbarSliderHoverBackground: red,
        scrollbarSliderActiveBackground: red,
      );
      expect(other.scrollbarSliderBackground, red);
      expect(other.scrollbarSliderHoverBackground, red);
      expect(other.scrollbarSliderActiveBackground, red);
      expect(
        base.lerp(other, 0.5).scrollbarSliderBackground,
        Color.lerp(base.scrollbarSliderBackground, red, 0.5),
      );
      for (final changed in [
        base.copyWith(scrollbarSliderBackground: red),
        base.copyWith(scrollbarSliderHoverBackground: red),
        base.copyWith(scrollbarSliderActiveBackground: red),
      ]) {
        expect(changed, isNot(base));
        expect(changed.hashCode, isNot(base.hashCode));
      }
    });
  });

  group('WorkbenchTheme connected tab tokens (§spec:modern-ui-surfaces)', () {
    WorkbenchTheme parse(String type, String colors) =>
        WorkbenchTheme.fromVscodeColorMap(
          loader.parse('{"name": "X", "type": "$type", "colors": {$colors}}'),
        );

    test('the strip reads editorGroupHeader.connectedTabsBackground', () {
      final theme = parse(
        'vs-dark',
        '"editor.background": "#101010", '
            '"editorGroupHeader.tabsBackground": "#202020", '
            '"editorGroupHeader.connectedTabsBackground": "#2B2B2B"',
      );
      expect(theme.connectedTabStripBackground, const Color(0xFF2B2B2B));
    });

    test('the strip falls back to editorGroupHeader.tabsBackground', () {
      // theme.ts registers connectedTabsBackground as tabsBackground.
      final theme = parse(
        'vs-dark',
        '"editorGroupHeader.tabsBackground": "#202020"',
      );
      expect(theme.connectedTabStripBackground, const Color(0xFF202020));
    });

    test('a translucent strip colour is made opaque over the editor', () {
      // connectedEditorTabs.ts: stripColor.makeOpaque(editor.background).
      final theme = parse(
        'vs-dark',
        '"editor.background": "#000000", '
            '"editorGroupHeader.connectedTabsBackground": "#FFFFFF80"',
      );
      expect(
        theme.connectedTabStripBackground,
        Color.alphaBlend(const Color(0x80FFFFFF), const Color(0xFF000000)),
      );
    });

    test('the cap strokes in modernPanel.border, then surface.border', () {
      // theme.ts registers modernPanel.border as surface.border, so
      // connectedPaneTabs.css never reaches its panel.border fallback.
      expect(
        parse(
          'vs-dark',
          '"modernPanel.border": "#505050", "panel.border": "#2B2B2B"',
        ).modernPanelBorder,
        const Color(0xFF505050),
      );
      final plain = parse('vs-dark', '"panel.border": "#2B2B2B"');
      expect(plain.modernPanelBorder, plain.surfaceBorder);
    });

    test('tab.divider falls back to tab.border', () {
      // theme.ts: registerColor('tab.divider', TAB_BORDER, ...).
      expect(
        parse(
          'vs',
          '"tab.divider": "#CECECE", "tab.border": "#F3F3F3"',
        ).tabDivider,
        const Color(0xFFCECECE),
      );
      expect(
        parse('vs', '"tab.border": "#E5E5E5"').tabDivider,
        const Color(0xFFE5E5E5),
      );
    });

    test('a hovered editor tab mixes 6% foreground into the strip', () {
      // connectedEditorTabs.css: color-mix(in srgb, var(--vscode-foreground)
      // 6%, strip).
      final theme = parse(
        'vs-dark',
        '"foreground": "#FFFFFF", '
            '"editorGroupHeader.connectedTabsBackground": "#000000"',
      );
      expect(
        theme.connectedEditorTabHoverBackground,
        Color.lerp(const Color(0xFF000000), const Color(0xFFFFFFFF), 0.06),
      );
    });

    test('a hand-built theme derives the tokens it omits', () {
      final base = parse('vs-dark', '');
      expect(
        base.connectedTabStripBackground,
        base.editorGroupHeaderTabsBackground,
      );
      expect(base.tabDivider, base.tabBorder);
    });

    test('copyWith, lerp and equality carry the tokens', () {
      final base = parse('vs-dark', '');
      const red = Color(0xFFFF0000);
      for (final changed in [
        base.copyWith(connectedTabStripBackground: red),
        base.copyWith(modernPanelBorder: red),
        base.copyWith(tabDivider: red),
        base.copyWith(connectedEditorTabHoverBackground: red),
      ]) {
        expect(changed, isNot(base));
        expect(changed.hashCode, isNot(base.hashCode));
        expect(base.lerp(changed, 1), changed);
      }
    });
  });

  // Registry chains from VS Code 1.148.0 (§spec:theming). Each case builds
  // a minimal colour map that omits the key under test, so the theme
  // resolves the registered fallback rather than a theme-supplied value.
  group('WorkbenchTheme registry fallback chains', () {
    WorkbenchTheme build(
      String baseType, [
      Map<String, Color> colors = const {},
    ]) => WorkbenchTheme.fromVscodeColorMap(
      VscodeColorMap(name: 'T', baseType: baseType, colors: colors),
    );
    WorkbenchTheme dark([Map<String, Color> colors = const {}]) =>
        build('vs-dark', colors);
    WorkbenchTheme light([Map<String, Color> colors = const {}]) =>
        build('vs', colors);
    // VS Code's Color.lighten / Color.darken scale HSL lightness.
    Color lighten(Color c, double f) {
      final hsl = HSLColor.fromColor(c);
      return hsl.withLightness((hsl.lightness * (1 + f)).clamp(0, 1)).toColor();
    }

    Color darken(Color c, double f) {
      final hsl = HSLColor.fromColor(c);
      return hsl.withLightness((hsl.lightness * (1 - f)).clamp(0, 1)).toColor();
    }

    const red = Color(0xFFFF0000);
    const green = Color(0xFF00FF00);
    const blue = Color(0xFF0000FF);
    const transparent = Color(0x00000000);

    test('focusBorder defaults to #007FD4 dark and #0090F1 light', () {
      expect(dark().focusBorder, const Color(0xFF007FD4));
      expect(light().focusBorder, const Color(0xFF0090F1));
      expect(dark().sashHoverBorder, const Color(0xFF007FD4));
    });

    test('errorForeground defaults to #F48771 dark and #A1260D light', () {
      expect(dark().errorForeground, const Color(0xFFF48771));
      expect(light().errorForeground, const Color(0xFFA1260D));
    });

    test('warning, info and success resolve their registry defaults', () {
      expect(dark().warningForeground, const Color(0xFFCCA700));
      expect(light().warningForeground, const Color(0xFFBF8803));
      expect(dark().infoForeground, const Color(0xFF59A4F9));
      expect(light().infoForeground, const Color(0xFF0063D3));
      expect(dark().successForeground, const Color(0xFF73C991));
      expect(light().successForeground, const Color(0xFF73C991));
    });

    test('textLink.foreground defaults to #3794FF dark and #006AB1 light', () {
      expect(dark().accentForeground, const Color(0xFF3794FF));
      expect(light().accentForeground, const Color(0xFF006AB1));
    });

    test('progressBar.background defaults to #0E70C0, not focusBorder', () {
      expect(
        dark({'focusBorder': red}).notificationProgressFill,
        const Color(0xFF0E70C0),
      );
      expect(light().notificationProgressFill, const Color(0xFF0E70C0));
    });

    test('panelTitle.* chain from the registered active foreground', () {
      const darkActive = Color(0xFFE7E7E7);
      const lightActive = Color(0xFF424242);
      final d = dark({'foreground': red});
      expect(d.panelTitleActiveForeground, darkActive);
      expect(d.tabBarLabelColor, darkActive);
      expect(d.panelTitleInactiveForeground, darkActive.withValues(alpha: 0.6));
      expect(d.tabBarUnselectedLabelColor, darkActive.withValues(alpha: 0.6));
      expect(d.tabBarIndicatorColor, darkActive);
      final l = light();
      expect(l.panelTitleActiveForeground, lightActive);
      expect(
        l.panelTitleInactiveForeground,
        lightActive.withValues(alpha: 0.75),
      );
      expect(l.tabBarIndicatorColor, lightActive);
      // A theme that sets only the active foreground drives the other two.
      final themed = dark({'panelTitle.activeForeground': green});
      expect(themed.panelTitleInactiveForeground, green.withValues(alpha: 0.6));
      expect(themed.tabBarUnselectedLabelColor, green.withValues(alpha: 0.6));
      expect(themed.tabBarIndicatorColor, green);
    });

    test('badge.* resolve their own defaults, not activityBarBadge.*', () {
      final colors = {
        'activityBarBadge.background': red,
        'activityBarBadge.foreground': green,
      };
      expect(dark(colors).badgeBackground, const Color(0xFF4D4D4D));
      expect(dark(colors).badgeForeground, const Color(0xFFFFFFFF));
      expect(light(colors).badgeBackground, const Color(0xFFC4C4C4));
      expect(light(colors).badgeForeground, const Color(0xFF333333));
    });

    test('notification action buttons resolve button.*', () {
      final theme = light({
        'notificationCenterHeader.background': const Color(0xFFFFFFFF),
        'button.background': blue,
        'button.foreground': const Color(0xFFFFFFFF),
      });
      expect(theme.notificationActionBackground, blue);
      expect(theme.notificationActionForeground, const Color(0xFFFFFFFF));
      expect(theme.notificationActionHoverBackground, darken(blue, 0.2));
    });

    test('button.hoverBackground derives from button.background', () {
      const fill = Color(0xFF336699);
      expect(
        dark({'button.background': fill}).buttonHoverBackground,
        lighten(fill, 0.2),
      );
      expect(
        light({'button.background': fill}).buttonHoverBackground,
        darken(fill, 0.2),
      );
    });

    test(
      'notifications.background and foreground fall back to editorWidget.*',
      () {
        final theme = dark({
          'input.background': red,
          'editorWidget.background': green,
          'editorWidget.foreground': blue,
        });
        expect(theme.notificationBackground, green);
        expect(theme.notificationForeground, blue);
        expect(dark().notificationBackground, const Color(0xFF252526));
        expect(light().notificationBackground, const Color(0xFFF3F3F3));
        expect(dark({'foreground': red}).notificationForeground, red);
      },
    );

    test('notification close glyph inherits notifications.foreground', () {
      final theme = dark({
        'notificationCenter.foreground': red,
        'notifications.foreground': green,
      });
      expect(theme.notificationCloseForeground, green);
    });

    test(
      'notification card border resolves notificationToast.border, then widget.border',
      () {
        expect(dark({'widget.border': green}).notificationBorder, green);
        expect(
          dark({
            'widget.border': green,
            'notificationToast.border': blue,
          }).notificationBorder,
          blue,
        );
        // widget.border is null outside high contrast: no visible border.
        expect(dark({'panel.border': red}).notificationBorder, transparent);
      },
    );

    test(
      'notifications.border falls back to notificationCenterHeader.background',
      () {
        final theme = dark({'notificationCenterHeader.background': green});
        expect(theme.notificationProgressTrack, green.withValues(alpha: 0.3));
        const widget = Color(0xFF404040);
        expect(
          dark({'editorWidget.background': widget}).notificationProgressTrack,
          lighten(widget, 0.3).withValues(alpha: 0.3),
        );
        expect(
          light({'editorWidget.background': widget}).notificationProgressTrack,
          darken(widget, 0.05).withValues(alpha: 0.3),
        );
      },
    );

    test(
      'menu row highlight resolves list.hover*, ignoring menu.selection*',
      () {
        final theme = dark({
          'menu.selectionBackground': blue,
          'menu.selectionForeground': red,
          'list.hoverBackground': green,
          'menu.foreground': const Color(0xFFCCCCCC),
        });
        expect(theme.menuSelectionBackground, green);
        // list.hoverForeground is null: the row keeps the menu label colour.
        expect(theme.menuSelectionForeground, const Color(0xFFCCCCCC));
        expect(
          dark({'list.hoverForeground': red}).menuSelectionForeground,
          red,
        );
        expect(dark().menuSelectionBackground, const Color(0xFF2A2D2E));
        expect(light().menuSelectionBackground, const Color(0xFFF0F0F0));
      },
    );

    test('menu.border falls back to editorWidget.border', () {
      expect(dark({'editorWidget.border': green}).menuBorder, green);
      expect(dark({'foreground': red}).menuBorder, red.withValues(alpha: 0.2));
      expect(
        dark({'editorWidget.foreground': blue}).menuBorder,
        blue.withValues(alpha: 0.2),
      );
    });

    test(
      'menubar.selectionBackground falls back to toolbar.hoverBackground',
      () {
        expect(
          dark({
            'list.hoverBackground': red,
            'toolbar.hoverBackground': green,
          }).menuBarHoverBackground,
          green,
        );
        expect(dark().menuBarHoverBackground, const Color(0x505A5D5E));
      },
    );

    test('titleBar.border is null outside high contrast', () {
      expect(dark({'panel.border': red}).menuBarBorder, transparent);
    });

    test('sideBarSectionHeader.* resolve their registry defaults', () {
      expect(dark().sideBarSectionHeaderBackground, const Color(0x33808080));
      expect(light().sideBarSectionHeaderBackground, const Color(0x33808080));
      expect(dark().sideBarSectionHeaderBorder, isNull);
      expect(dark({'contrastBorder': green}).sideBarSectionHeaderBorder, green);
    });

    test('editorGroup.dropBackground light default is #2677CB at 0.18', () {
      expect(
        light().sideBarDropBackground,
        const Color(0xFF2677CB).withValues(alpha: 0.18),
      );
    });

    test('input.placeholderForeground is foreground at 0.5', () {
      expect(
        dark({
          'foreground': red,
          'descriptionForeground': green,
        }).inputPlaceholderForeground,
        red.withValues(alpha: 0.5),
      );
    });

    test('inputOption.active* resolve their registry defaults', () {
      final d = dark({'focusBorder': green});
      expect(d.inputOptionActiveBackground, green.withValues(alpha: 0.4));
      expect(d.inputOptionActiveBorder, const Color(0xFF007ACC));
      final l = light({'focusBorder': green});
      expect(l.inputOptionActiveBackground, green.withValues(alpha: 0.2));
      expect(l.inputOptionActiveBorder, const Color(0xFF007ACC));
    });

    test('button.border falls back to contrastBorder', () {
      expect(dark({'contrastBorder': green}).buttonBorder, green);
      expect(dark().buttonBorder, transparent);
    });
  });

  group('WorkbenchTheme high-contrast defaults (§spec:high-contrast)', () {
    // Registry rows from colorUtils.ts ColorDefaults {dark, light, hcDark,
    // hcLight}: baseColors.ts, inputColors.ts, miscColors.ts, menuColors.ts,
    // editorColors.ts and workbench/common/theme.ts at 1.148.0.
    WorkbenchTheme of(String type, [Map<String, Color> colors = const {}]) =>
        WorkbenchTheme.fromVscodeColorMap(
          VscodeColorMap(name: type, baseType: type, colors: colors),
        );
    const transparent = Color(0x00000000);
    const hcDarkBorder = Color(0xFF6FC3DF);
    const hcLightBorder = Color(0xFF0F4A85);

    test('carries the theme type', () {
      expect(of('vs-dark').themeType, VscodeThemeType.dark);
      expect(of('vs').themeType, VscodeThemeType.light);
      expect(of('hc-black').themeType, VscodeThemeType.highContrastDark);
      expect(of('hc-light').themeType, VscodeThemeType.highContrastLight);
      expect(of('hc-black').themeType.isDark, isTrue);
      expect(of('hc-light').themeType.isDark, isFalse);
    });

    test('contrast tokens are unset outside high contrast', () {
      for (final type in ['vs-dark', 'vs']) {
        expect(of(type).contrastBorder, isNull, reason: type);
        expect(of(type).contrastActiveBorder, isNull, reason: type);
      }
    });

    test('contrast tokens resolve their high-contrast defaults', () {
      final d = of('hc-black');
      expect(d.contrastBorder, hcDarkBorder);
      expect(d.focusBorder, const Color(0xFFF38518));
      expect(d.contrastActiveBorder, d.focusBorder);
      final l = of('hc-light');
      expect(l.contrastBorder, hcLightBorder);
      expect(l.focusBorder, const Color(0xFF006BBD));
      expect(l.contrastActiveBorder, l.focusBorder);
    });

    test('a theme that sets the contrast tokens keeps them in any type', () {
      const red = Color(0xFFFF0000);
      const green = Color(0xFF00FF00);
      final t = of('vs-dark', {
        'contrastBorder': red,
        'contrastActiveBorder': green,
      });
      expect(t.contrastBorder, red);
      expect(t.contrastActiveBorder, green);
    });

    test('chrome borders resolve to contrastBorder in high contrast', () {
      for (final (type, border) in [
        ('hc-black', hcDarkBorder),
        ('hc-light', hcLightBorder),
      ]) {
        final t = of(type);
        expect(t.activityBarBorder, border, reason: type);
        expect(t.activityBarActiveBorder, border, reason: type);
        expect(t.sideBarBorder, border, reason: type);
        expect(t.panelBorder, border, reason: type);
        expect(t.statusBarBorder, border, reason: type);
        expect(t.tabBorder, border, reason: type);
        expect(t.editorGroupBorder, border, reason: type);
        expect(t.editorGroupHeaderBorder, border, reason: type);
        expect(t.surfaceBorder, border, reason: type);
        expect(t.modernPanelBorder, border, reason: type);
        expect(t.menuBarBorder, border, reason: type);
        expect(t.menuBorder, border, reason: type);
        expect(t.notificationBorder, border, reason: type);
        expect(t.inputBorder, border, reason: type);
        expect(t.dropdownBorder, border, reason: type);
        expect(t.buttonBorder, border, reason: type);
        expect(t.sideBarSectionHeaderBorder, border, reason: type);
      }
    });

    test('editorGroupHeader.border and activityBar.activeBorder outside '
        'high contrast', () {
      final d = of('vs-dark');
      expect(d.editorGroupHeaderBorder, isNull);
      expect(d.activityBarActiveBorder, d.activityBarForeground);
      const red = Color(0xFFFF0000);
      expect(
        of('vs-dark', {'editorGroupHeader.border': red})
            .editorGroupHeaderBorder,
        red,
      );
      expect(
        of('vs-dark', {'activityBar.activeBorder': red})
            .activityBarActiveBorder,
        red,
      );
    });

    test('high-contrast dark resolves its foregrounds and fills', () {
      final t = of('hc-black');
      expect(t.foreground, const Color(0xFFFFFFFF));
      expect(t.iconForeground, const Color(0xFFFFFFFF));
      expect(t.editorBackground, const Color(0xFF000000));
      expect(t.sideBarBackground, const Color(0xFF000000));
      expect(t.activityBarBackground, const Color(0xFF000000));
      expect(t.workbenchBackdrop, const Color(0xFF000000));
      expect(t.surfaceBackground, t.sideBarBackground);
      expect(t.tabActiveForeground, const Color(0xFFFFFFFF));
      expect(t.tabInactiveForeground, const Color(0xFFFFFFFF));
      expect(t.panelTitleInactiveForeground, const Color(0xFFFFFFFF));
      expect(t.accentForeground, const Color(0xFF21A6FF));
      expect(t.warningForeground, const Color(0xFFFFD370));
      // Hover fills the registry leaves null in high contrast.
      expect(t.toolbarHoverBackground, transparent);
      expect(t.menuBarHoverBackground, transparent);
      expect(t.inputOptionHoverBackground, transparent);
      expect(t.sideBarSectionHeaderBackground, isNull);
      // list.hoverBackground keeps a 10% white fill in hcDark.
      expect(
        t.listHoverBackground,
        const Color(0xFFFFFFFF).withValues(alpha: 0.1),
      );
      // Outlines, not fills.
      expect(t.menuSelectionBorder, t.contrastActiveBorder);
      expect(t.tabDragAndDropBorder, t.contrastActiveBorder);
      expect(t.sashGripForeground, t.foreground);
      expect(t.tabActiveBorderTop, isNull);
    });

    test('high-contrast light resolves its foregrounds and fills', () {
      final t = of('hc-light');
      expect(t.foreground, const Color(0xFF292929));
      expect(t.editorBackground, const Color(0xFFFFFFFF));
      expect(t.workbenchBackdrop, const Color(0xFFFFFFFF));
      expect(t.statusBarForeground, const Color(0xFF292929));
      expect(t.activityBarForeground, const Color(0xFF292929));
      expect(t.tabActiveBorderTop, const Color(0xFFB5200D));
      expect(t.tabBarIndicatorColor, const Color(0xFFB5200D));
      expect(t.errorForeground, const Color(0xFFB5200D));
      expect(t.successForeground, const Color(0xFF007100));
      expect(t.badgeBackground, hcLightBorder);
      expect(t.buttonBackground, hcLightBorder);
      expect(t.buttonHoverBackground, t.buttonBackground);
    });

    test('a hc-light theme does not take light defaults', () {
      expect(of('hc-light').foreground, isNot(of('vs').foreground));
      expect(of('hc-light').focusBorder, isNot(of('vs').focusBorder));
    });

    test('toolbar.hoverOutline is contrastActiveBorder in high contrast', () {
      expect(of('vs-dark').toolbarHoverOutline, isNull);
      expect(of('vs').toolbarHoverOutline, isNull);
      final hc = of('hc-black');
      expect(hc.toolbarHoverOutline, hc.contrastActiveBorder);
      const red = Color(0xFFFF0000);
      expect(of('vs-dark', {'toolbar.hoverOutline': red}).toolbarHoverOutline,
          red);
    });

    test('drawsContrastOutlines follows contrastActiveBorder', () {
      expect(of('vs-dark').drawsContrastOutlines, isFalse);
      expect(of('hc-light').drawsContrastOutlines, isTrue);
      expect(
        of('vs-dark', {'contrastActiveBorder': const Color(0xFFFF0000)})
            .drawsContrastOutlines,
        isTrue,
      );
    });

    test('toolbarHoverOutline takes part in copyWith, lerp and equality', () {
      final base = of('vs-dark');
      const c = Color(0xFF654321);
      final changed = base.copyWith(toolbarHoverOutline: c);
      expect(changed.toolbarHoverOutline, c);
      expect(changed, isNot(base));
      expect(changed.hashCode, isNot(base.hashCode));
      expect(base.lerp(changed, 1).toolbarHoverOutline, c);
    });

    test('new tokens take part in copyWith, lerp and equality', () {
      final base = of('vs-dark');
      const c = Color(0xFF654321);
      final changed = base.copyWith(
        contrastBorder: c,
        contrastActiveBorder: c,
        activityBarActiveBorder: c,
        editorGroupHeaderBorder: c,
        themeType: VscodeThemeType.highContrastDark,
      );
      expect(changed.contrastBorder, c);
      expect(changed.contrastActiveBorder, c);
      expect(changed.activityBarActiveBorder, c);
      expect(changed.editorGroupHeaderBorder, c);
      expect(changed.themeType, VscodeThemeType.highContrastDark);
      expect(changed, isNot(base));
      expect(changed.hashCode, isNot(base.hashCode));
      final lerped = base.lerp(changed, 1);
      expect(lerped.contrastBorder, c);
      expect(lerped.contrastActiveBorder, c);
      expect(lerped.activityBarActiveBorder, c);
      expect(lerped.editorGroupHeaderBorder, c);
      expect(lerped.themeType, VscodeThemeType.highContrastDark);
      expect(
        base.copyWith(themeType: VscodeThemeType.light),
        isNot(base),
      );
    });
  });
}
