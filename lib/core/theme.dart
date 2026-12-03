import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Central design tokens for the CareNest app.
class AppColors {
  static const primary = Color(0xFF5B5CF6);
  static const primaryDeep = Color(0xFF3B2FC9);
  static const teal = Color(0xFF10B9A5);
  static const rose = Color(0xFFF43F5E);
  static const amber = Color(0xFFF59E0B);
  static const sky = Color(0xFF0EA5E9);
  static const violet = Color(0xFF8B5CF6);
  static const green = Color(0xFF22C55E);
  static const orange = Color(0xFFFB7185);

  static const bg = Color(0xFFF3F5FC);
  static const ink = Color(0xFF0F172A);
  static const sub = Color(0xFF64748B);
  static const line = Color(0xFFE2E8F0);
}

class AppGradients {
  static const primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6D6AFE), Color(0xFF3B2FC9)],
  );
  static const teal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2DD4BF), Color(0xFF0E9384)],
  );
  static const rose = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF6B8B), Color(0xFFE11D48)],
  );
  static const sunset = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFB347), Color(0xFFF97316)],
  );
  static const ocean = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
  );
  static const violet = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFC084FC), Color(0xFF7C3AED)],
  );
  static const mint = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4ADE80), Color(0xFF16A34A)],
  );
  static const night = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF312E81), Color(0xFF1E1B4B)],
  );

  static const all = [primary, teal, rose, sunset, ocean, violet, mint];

  static LinearGradient of(int i) => all[i.abs() % all.length];
}

List<BoxShadow> softShadow([
  Color color = AppColors.primary,
  double o = 0.12,
]) => [
  BoxShadow(
    color: color.withValues(alpha: o),
    blurRadius: 30,
    offset: const Offset(0, 14),
  ),
  BoxShadow(
    color: Colors.black.withValues(alpha: 0.03),
    blurRadius: 6,
    offset: const Offset(0, 2),
  ),
];

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: AppColors.bg,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF5F6FB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      labelStyle: const TextStyle(color: AppColors.sub),
    ),
  );
}

class T {
  static const h1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
    letterSpacing: -0.6,
  );
  static const h2 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
    letterSpacing: -0.4,
  );
  static const h3 = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    letterSpacing: -0.2,
  );
  static const body = TextStyle(
    fontSize: 15,
    color: AppColors.ink,
    height: 1.4,
  );
  static const sub = TextStyle(
    fontSize: 13.5,
    color: AppColors.sub,
    height: 1.35,
  );
  static const tiny = TextStyle(
    fontSize: 11.5,
    color: AppColors.sub,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.4,
  );
}

/// Metadata for each vital sign type.
class VitalMeta {
  final String key;
  final String label;
  final String unit;
  final IconData icon;
  final LinearGradient gradient;
  final double low;
  final double high;
  final bool dual;
  const VitalMeta(
    this.key,
    this.label,
    this.unit,
    this.icon,
    this.gradient,
    this.low,
    this.high, {
    this.dual = false,
  });

  static const bp = VitalMeta(
    'bp',
    'Blood Pressure',
    'mmHg',
    Icons.bloodtype_rounded,
    AppGradients.rose,
    90,
    130,
    dual: true,
  );
  static const glucose = VitalMeta(
    'glucose',
    'Glucose',
    'mg/dL',
    Icons.water_drop_rounded,
    AppGradients.sunset,
    70,
    140,
  );
  static const heart = VitalMeta(
    'heart',
    'Heart Rate',
    'bpm',
    Icons.favorite_rounded,
    AppGradients.violet,
    60,
    100,
  );
  static const spo2 = VitalMeta(
    'spo2',
    'SpO₂',
    '%',
    Icons.air_rounded,
    AppGradients.ocean,
    95,
    100,
  );
  static const temp = VitalMeta(
    'temp',
    'Temperature',
    '°F',
    Icons.thermostat_rounded,
    AppGradients.teal,
    97,
    99.5,
  );
  static const weight = VitalMeta(
    'weight',
    'Weight',
    'kg',
    Icons.monitor_weight_rounded,
    AppGradients.mint,
    0,
    999,
  );

  static const all = [bp, glucose, heart, spo2, temp, weight];

  static VitalMeta of(String key) =>
      all.firstWhere((m) => m.key == key, orElse: () => heart);

  /// [v2] is the diastolic value for blood pressure.
  String status(double v, [double? v2]) {
    if (key == 'weight') return 'Tracked';
    if (v < low) return 'Low';
    if (v > high || (dual && v2 != null && v2 >= 90)) return 'High';
    return 'Normal';
  }
}

Color statusColor(String s) => switch (s) {
  'High' => AppColors.rose,
  'Low' => AppColors.amber,
  _ => AppColors.green,
};
