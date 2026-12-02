import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_shell/workbench_shell.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Codicons', () {
    test('glyphs resolve to the bundled codicon font in this package', () {
      expect(Codicons.close.fontFamily, 'codicon');
      expect(Codicons.close.fontPackage, 'workbench_shell');
    });

    test('code points match @vscode/codicons', () {
      // Spot checks against codiconsLibrary.ts at the pinned version.
      expect(Codicons.close.codePoint, 0xea76);
      expect(Codicons.closeSmall.codePoint, 0xecee);
      expect(Codicons.circleFilled.codePoint, 0xea71);
      expect(Codicons.chevronDown.codePoint, 0xeab4);
      expect(Codicons.chevronRight.codePoint, 0xeab6);
    });

    test('aliases share their glyph', () {
      // `more` is the name `Codicon.toolBarMore` resolves to.
      expect(Codicons.more, Codicons.ellipsis);
      expect(Codicons.plus, Codicons.add);
    });

    test('the font is declared in the font manifest', () async {
      final manifest =
          jsonDecode(await rootBundle.loadString('FontManifest.json'))
              as List<dynamic>;
      final families = {
        for (final entry in manifest.cast<Map<String, dynamic>>())
          entry['family'] as String: entry['fonts'],
      };
      expect(families, contains('codicon'));
      final bytes = await rootBundle.load('assets/fonts/codicon.ttf');
      expect(bytes.lengthInBytes, greaterThan(0));
    });
  });
}
