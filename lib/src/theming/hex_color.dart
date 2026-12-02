import 'package:flutter/painting.dart';

final RegExp _hexDigits = RegExp(r'^[0-9a-fA-F]+$');

/// Parse a VS Code hex color string: `#RGB`, `#RGBA`, `#RRGGBB` or
/// `#RRGGBBAA`, the four forms VS Code's `Color.Format.CSS.parseHex` accepts.
///
/// The short forms double each digit (`#ccc3` is `#cccccc33`). VS Code puts
/// alpha last; Dart's [Color] expects `0xAARRGGBB`, so the alpha byte moves to
/// the high byte. Returns `null` for null or structurally invalid input.
Color? parseVscodeHexColor(String? hex) {
  if (hex == null || !hex.startsWith('#')) return null;
  var digits = hex.substring(1);
  if (!_hexDigits.hasMatch(digits)) return null;
  if (digits.length == 3 || digits.length == 4) {
    digits = digits.split('').map((d) => '$d$d').join();
  }
  switch (digits.length) {
    case 6:
      return Color(0xFF000000 | int.parse(digits, radix: 16));
    case 8:
      final rgb = int.parse(digits.substring(0, 6), radix: 16);
      final alpha = int.parse(digits.substring(6, 8), radix: 16);
      return Color((alpha << 24) | rgb);
    default:
      return null;
  }
}
