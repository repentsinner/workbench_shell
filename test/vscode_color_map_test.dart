import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/workbench_shell.dart';

void main() {
  const loader = VscodeColorThemeLoader();

  group('VscodeColorThemeLoader.parseHexColor', () {
    test('parses #RRGGBB format', () {
      expect(
        VscodeColorThemeLoader.parseHexColor('#1F1F1F'),
        const Color(0xFF1F1F1F),
      );
    });

    test('parses #RRGGBBAA format', () {
      // #FFFFFF1A → RGBA(255,255,255, 0x1A alpha)
      // Dart Color: 0x1AFFFFFF
      expect(
        VscodeColorThemeLoader.parseHexColor('#FFFFFF1A'),
        const Color(0x1AFFFFFF),
      );
    });

    test('parses fully opaque #RRGGBBAA', () {
      expect(
        VscodeColorThemeLoader.parseHexColor('#FF0000FF'),
        const Color(0xFFFF0000),
      );
    });

    test('returns null for invalid input', () {
      expect(VscodeColorThemeLoader.parseHexColor('invalid'), isNull);
      expect(VscodeColorThemeLoader.parseHexColor('#GG0000'), isNull);
      expect(VscodeColorThemeLoader.parseHexColor('#12345'), isNull);
    });

    test('returns null for empty hash', () {
      expect(VscodeColorThemeLoader.parseHexColor('#'), isNull);
    });
  });

  group('VscodeColorThemeLoader.parse', () {
    test('parses minimal dark theme JSON', () {
      const json = '''
      {
        "name": "Test Dark",
        "type": "vs-dark",
        "colors": {
          "editor.background": "#1E1E1E",
          "editor.foreground": "#CCCCCC"
        }
      }
      ''';
      final map = loader.parse(json);

      expect(map.name, 'Test Dark');
      expect(map.baseType, 'vs-dark');
      expect(map.isDark, isTrue);
      expect(map['editor.background'], const Color(0xFF1E1E1E));
      expect(map['editor.foreground'], const Color(0xFFCCCCCC));
    });

    test('parses minimal light theme JSON', () {
      const json = '''
      {
        "name": "Test Light",
        "type": "vs",
        "colors": {
          "editor.background": "#FFFFFF"
        }
      }
      ''';
      final map = loader.parse(json);

      expect(map.name, 'Test Light');
      expect(map.baseType, 'vs');
      expect(map.isDark, isFalse);
    });

    test('absent tokens stay absent in the parsed map', () {
      // The loader records only what the theme JSON sets. Semantic
      // fallbacks live in [WorkbenchTheme.fromVscodeColorMap], not
      // in the loader — this matches VS Code's split between the
      // theme file and the color registry.
      const json = '''
      {
        "name": "Sparse",
        "type": "vs-dark",
        "colors": {}
      }
      ''';
      final map = loader.parse(json);

      expect(map['editor.background'], isNull);
      expect(map['activityBar.background'], isNull);
      expect(map['statusBar.background'], isNull);
    });

    test('explicit tokens round-trip through parse', () {
      const json = '''
      {
        "name": "Custom",
        "type": "vs-dark",
        "colors": {
          "editor.background": "#FF0000"
        }
      }
      ''';
      final map = loader.parse(json);

      expect(map['editor.background'], const Color(0xFFFF0000));
    });

    test('resolve returns fallback for missing tokens', () {
      const json = '''
      {
        "name": "Minimal",
        "type": "vs-dark",
        "colors": {}
      }
      ''';
      final map = loader.parse(json);

      expect(
        map.resolve('nonexistent.token', const Color(0xFFABCDEF)),
        const Color(0xFFABCDEF),
      );
    });

    test('infers base type from uiTheme field', () {
      const json = '''
      {
        "name": "VSIX Theme",
        "uiTheme": "vs-dark",
        "colors": {}
      }
      ''';
      final map = loader.parse(json);

      expect(map.baseType, 'vs-dark');
      expect(map.isDark, isTrue);
    });

    test('infers base type from name as fallback', () {
      const json = '''
      {
        "name": "My Light Theme",
        "colors": {}
      }
      ''';
      final map = loader.parse(json);

      expect(map.baseType, 'vs');
      expect(map.isDark, isFalse);
    });

    test('defaults to vs-dark when base type cannot be inferred', () {
      const json = '''
      {
        "name": "Ambiguous",
        "colors": {}
      }
      ''';
      final map = loader.parse(json);

      expect(map.baseType, 'vs-dark');
    });

    // colorThemeData.ts maps the four base types to four ColorSchemes, and
    // theme.ts counts high-contrast dark as dark (§spec:high-contrast).
    test('keeps hc-black as the high-contrast dark type', () {
      final map = loader.parse(
        '{"name": "HC", "type": "hc-black", "colors": {}}',
      );
      expect(map.baseType, 'hc-black');
      expect(map.themeType, VscodeThemeType.highContrastDark);
      expect(map.isDark, isTrue);
      expect(map.isHighContrast, isTrue);
    });

    test('keeps hc-light as the high-contrast light type', () {
      final map = loader.parse(
        '{"name": "HC Light", "type": "hc-light", "colors": {}}',
      );
      expect(map.baseType, 'hc-light');
      expect(map.themeType, VscodeThemeType.highContrastLight);
      expect(map.isDark, isFalse);
      expect(map.isHighContrast, isTrue);
    });

    test('infers a high-contrast type from uiTheme', () {
      expect(
        loader.parse('{"name": "X", "uiTheme": "hc-black"}').themeType,
        VscodeThemeType.highContrastDark,
      );
      expect(
        loader.parse('{"name": "X", "uiTheme": "hc-light"}').themeType,
        VscodeThemeType.highContrastLight,
      );
    });

    test('dark and light themes are not high contrast', () {
      final dark = loader.parse('{"name": "D", "type": "dark"}');
      final light = loader.parse('{"name": "L", "type": "vs"}');
      expect(dark.themeType, VscodeThemeType.dark);
      expect(dark.isHighContrast, isFalse);
      expect(light.themeType, VscodeThemeType.light);
      expect(light.isHighContrast, isFalse);
    });

    test('high-contrast token theme defaults to the registry foreground', () {
      // editorColors.ts: editor.foreground is white in hcDark and
      // `foreground` (#292929) in hcLight.
      expect(
        loader.parse('{"name": "X", "type": "hc-black"}')
            .resolvedTokenTheme
            .defaultForeground,
        const Color(0xFFFFFFFF),
      );
    });

    test('handles colors with alpha channel', () {
      const json = '''
      {
        "name": "Alpha Test",
        "type": "vs-dark",
        "colors": {
          "button.border": "#FFFFFF1A",
          "button.background": "#0078D4"
        }
      }
      ''';
      final map = loader.parse(json);

      final border = map['button.border']!;
      expect(border.a, closeTo(0x1A / 255.0, 0.01));

      final bg = map['button.background']!;
      expect(bg.a, closeTo(1.0, 0.01));
    });
  });

  group('VscodeColorThemeLoader.parse — malformed input', () {
    // A host loading community/user-supplied theme JSON must not crash
    // the app on structurally invalid input. Wrong-typed fields are
    // skipped or defaulted; only a non-object root is rejected, and with
    // a documented FormatException rather than a raw TypeError.

    test('throws FormatException (not TypeError) on a non-object root', () {
      expect(() => loader.parse('[]'), throwsFormatException);
      expect(() => loader.parse('42'), throwsFormatException);
      expect(() => loader.parse('"x"'), throwsFormatException);
    });

    test('non-string name falls back to Untitled', () {
      final map = loader.parse('{"name": 7, "type": "vs-dark", "colors": {}}');
      expect(map.name, 'Untitled');
    });

    test('non-object colors is treated as empty', () {
      final map = loader.parse('{"name": "X", "type": "vs-dark", "colors": []}');
      expect(map['editor.background'], isNull);
    });

    test('non-string color values are skipped, valid ones retained', () {
      final map = loader.parse('''
      {
        "name": "X",
        "type": "vs-dark",
        "colors": {
          "editor.foreground": 16777215,
          "editor.background": "#1E1E1E"
        }
      }''');
      expect(map['editor.foreground'], isNull);
      expect(map['editor.background'], const Color(0xFF1E1E1E));
    });

    test('non-list tokenColors is treated as empty', () {
      final map = loader.parse(
        '{"name": "X", "type": "vs-dark", "colors": {}, "tokenColors": {}}',
      );
      expect(map.tokenTheme, isNotNull);
    });

    test('non-string type field falls through to inference', () {
      final map = loader.parse(
        '{"name": "My Light", "type": 3, "colors": {}}',
      );
      expect(map.baseType, 'vs');
    });

    test('malformed token rule does not abort the parse', () {
      // A single bad rule (settings as a list, foreground as a number)
      // must not throw; valid rules in the same array still resolve.
      final map = loader.parse('''
      {
        "name": "X",
        "type": "vs-dark",
        "colors": {"editor.foreground": "#CCCCCC"},
        "tokenColors": [
          {"scope": "broken", "settings": []},
          {"scope": "number", "settings": {"foreground": 123}},
          {"scope": "comment", "settings": {"foreground": "#6A9955"}}
        ]
      }''');
      expect(
        map.resolvedTokenTheme.resolve('comment').foreground,
        const Color(0xFF6A9955),
      );
    });
  });

  group('bundled theme assets (§spec:vscode-theme-format)', () {
    // The bundled themes are flattened snapshots of upstream's include chains,
    // so they go stale silently: a token upstream adds is simply absent here
    // and the shell falls back to a computed value instead. That is how
    // Solarized Dark came to draw a card hairline lighter than its fill, where
    // upstream's own `surface.border` is darker.
    const bundled = [
      '2026_dark',
      '2026_light',
      'dark_modern',
      'light_modern',
      'dark_plus',
      'light_plus',
      'monokai',
      'solarized_dark',
      'solarized_light',
    ];

    // The high-contrast themes set only a handful of colours and take the
    // rest, `surface.border` included, from the registry's high-contrast
    // defaults (§spec:high-contrast).
    const highContrast = {
      'hc_black': VscodeThemeType.highContrastDark,
      'hc_light': VscodeThemeType.highContrastLight,
    };

    Map<String, dynamic> jsonOf(String name) =>
        jsonDecode(File('assets/themes/$name.json').readAsStringSync())
            as Map<String, dynamic>;

    Map<String, dynamic> colorsOf(String name) =>
        jsonOf(name)['colors'] as Map<String, dynamic>;

    test('every bundled theme is in the controller list', () {
      final filenames = WorkbenchThemeController.defaultAvailableThemes
          .map((e) => e.filename);
      expect(
        filenames,
        unorderedEquals([
          for (final name in [...bundled, ...highContrast.keys]) '$name.json',
        ]),
      );
    });

    test('the high-contrast themes load as their own theme types', () {
      // package.json gives the type as uiTheme; the snapshot carries it as
      // `type` because the loader reads the theme file alone.
      const loader = VscodeColorThemeLoader();
      for (final MapEntry(key: name, value: type) in highContrast.entries) {
        final map = loader.parseJson(jsonOf(name));
        expect(map.themeType, type, reason: name);
        expect(jsonOf(name), isNot(contains('include')), reason: name);
      }
    });

    test('Dark High Contrast resolves high-contrast registry defaults', () {
      const loader = VscodeColorThemeLoader();
      final theme = WorkbenchTheme.fromVscodeColorMap(
        loader.parseJson(jsonOf('hc_black')),
      );
      expect(theme.editorBackground, const Color(0xFF000000));
      expect(theme.contrastBorder, const Color(0xFF6FC3DF));
      expect(theme.contrastActiveBorder, const Color(0xFFF38518));
      expect(theme.drawsContrastOutlines, isTrue);
    });

    test('every bundled theme carries the Modern UI surface tokens', () {
      // Upstream sets these on every theme the package bundles. A missing one
      // means the asset predates the token and the treatment renders a
      // computed approximation (§spec:modern-ui-surfaces).
      for (final name in bundled) {
        expect(
          colorsOf(name),
          contains('surface.border'),
          reason: '$name is stale against upstream',
        );
      }
    });

    test('Solarized Dark draws its hairline darker than the editor it frames', () {
      // The reported symptom, pinned as an ordering rather than a literal.
      // The editor is the card the seam reads against; upstream's own
      // `surface.border` sits below it, where the fallback the shell computes
      // when the token is absent — `foreground` at 15% over the surface — sits
      // above it and reads as a light rule on a dark theme.
      final colors = colorsOf('solarized_dark');
      Color at(String key) =>
          VscodeColorThemeLoader.parseHexColor(colors[key] as String)!;
      double luma(Color c) => 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;

      final border = at('surface.border');
      expect(luma(border), lessThan(luma(at('editor.background'))));

      // And the fallback would not have been: this is the comparison that
      // makes the token's presence load-bearing rather than cosmetic.
      final surface = at('sideBar.background');
      final fallback = Color.alphaBlend(
        at('editor.foreground').withValues(alpha: 0.15),
        surface,
      );
      expect(luma(fallback), greaterThan(luma(at('editor.background'))));
    });
  });
}
