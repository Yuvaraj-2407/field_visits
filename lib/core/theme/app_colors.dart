import 'package:flutter/material.dart';

abstract final class AppColors {
  static const brand = Color(0xFF4F46E5); // indigo

  // Status colors, shared by badges, banners and progress
  static const success = Color(0xFF16A34A);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFDC2626);
  static const info = Color(0xFF2563EB);
  static const neutral = Color(0xFF64748B);

  // Light surfaces
  static const lightBackground = Color(0xFFF6F7FB);
  static const lightSurface = Colors.white;
  static const lightBorder = Color(0xFFE5E7EB);

  // Dark surfaces
  static const darkBackground = Color(0xFF0F1117);
  static const darkSurface = Color(0xFF181B24);
  static const darkBorder = Color(0xFF2A2F3A);
}
