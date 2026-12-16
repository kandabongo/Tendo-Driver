import 'package:flutter/material.dart';

/// SHARED RIDES (driver) — explicit, high-contrast colours for the shared offer
/// sheet and the Shared Trip page.
///
/// The app's dark theme derives its colour scheme from a light swatch, so
/// default buttons render dark-green-on-grey and the app-bar title renders
/// black-on-dark — unreadable while driving. These screens therefore set every
/// colour explicitly instead of inheriting them. Solid filled buttons with
/// white labels stay legible in light mode, dark mode and bright sunlight.
class SharedUi {
  SharedUi._();

  static const Color accept = Color(0xFF1E8E3E); // green 600
  static const Color action = Color(0xFF1565C0); // blue 800
  static const Color danger = Color(0xFFC62828); // red 800
  static const Color disabledBg = Color(0xFF757575);
  static const Color disabledFg = Color(0xDDFFFFFF);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color surface(BuildContext context) =>
      isDark(context) ? const Color(0xFF242424) : Colors.white;

  static Color text(BuildContext context) =>
      isDark(context) ? Colors.white : const Color(0xDE000000);

  static Color mutedText(BuildContext context) =>
      isDark(context) ? Colors.white70 : const Color(0xFF616161);

  static ButtonStyle filled(Color background) => ElevatedButton.styleFrom(
        backgroundColor: background,
        foregroundColor: Colors.white,
        disabledBackgroundColor: disabledBg,
        disabledForegroundColor: disabledFg,
        minimumSize: const Size.fromHeight(48),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      );
}
