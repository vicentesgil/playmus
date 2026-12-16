import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color seed = Color(0xFF007F5F);
  static const Color primary = Color(0xFF00875A);
  static const Color primaryLight = Color(0xFF00C37A);
  static const Color primaryDark = Color(0xFF005C3F);
  static const Color secondary = Color(0xFF00B37A);
  static const Color accent = Color(0xFF34D399);
  static const Color background = Color(0xFFF6F8FB);
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFF0F4F8);
  static const Color textDark = Color(0xFF1A1D21);
  static const Color textMedium = Color(0xFF4A5568);
  static const Color textLight = Colors.white;
  static const Color grayLight = Color(0xFFE2E8F0);
  static const Color grayMedium = Color(0xFFA0AEC0);
  static const Color grayDark = Color(0xFF4A5568);

  static const Color success = Color(0xFF38A169);
  static const Color successLight = Color(0xFFC6F6D5);
  static const Color warning = Color(0xFFED8936);
  static const Color warningLight = Color(0xFFFEFCBF);
  static const Color danger = Color(0xFFE53E3E);
  static const Color dangerLight = Color(0xFFFED7D7);
  static const Color info = Color(0xFF3182CE);
  static const Color infoLight = Color(0xFFBEE3F8);

  static const Color neutral = grayMedium;
  static const Color neutralStrong = grayDark;
  static const Color neutralBorder = grayLight;
  static const Color badge = Color(0xFFE53E3E);
  static const Color lightSurface = background;
  static const Color avatarPlaceholder = Color(0xFFE2E8F0);

  static const LinearGradient headerGradient = LinearGradient(
    colors: [Color(0xFF005C3F), Color(0xFF00B37A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF00875A), Color(0xFF34D399)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient loginGradient = LinearGradient(
    colors: [Color(0xFF003D29), Color(0xFF005C3F), Color(0xFF00875A)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const Color shimmer = Color(0xFFE2E8F0);
  static const Color shimmerHighlight = Color(0xFFF7FAFC);

  static const Color white = Colors.white;

  static const Color teamA = Color(0xFF3182CE);
  static const Color teamALight = Color(0xFFBEE3F8);
  static const Color teamB = Color(0xFFED8936);
  static const Color teamBLight = Color(0xFFFEEBC8);

  static const Color chatBubbleMine = Color(0xFFDCF8C6);
  static const Color chatBubblePeer = Color(0xFFFFFFFF);

  static const Color onlineGreen = Color(0xFF48BB78);
}
