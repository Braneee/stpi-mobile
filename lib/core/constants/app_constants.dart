import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFFD50000);
  static const Color primaryHover = Color(0xFFB30000);
  static const Color primaryLight = Color(0x12D50000);
  static const Color text = Color(0xFF181818);
  static const Color textMuted = Color(0xFF7F7F7F);
  static const Color textLight = Color(0xFF676767);
  static const Color white = Colors.white;
  static const Color background = Color(0xFFFFFFFF);
  static const Color backgroundSoft = Color(0xFFFCFCFC);
  static const Color border = Color(0xFFE5E5E5);
  static const Color shadow = Color(0xFFE7E7E7);

  // Risk Levels
  static const Color riskLow = Color(0xFF10B981); // Emerald Green
  static const Color riskMedium = Color(0xFFF59E0B); // Amber/Yellow
  static const Color riskHigh = Color(0xFFEF4444); // Red
}

class AppAssets {
  static const String logo = 'assets/image/icon-stpi.png';
  static const String heroBg = 'assets/image/Hero-bg.png';
  static const String heroCard1 = 'assets/image/hero-card-1.png';
  static const String heroCard2 = 'assets/image/hero-card-2.png';
  static const String heroCard3 = 'assets/image/hero-card-3.png';
  static const String news1 = 'assets/image/news-1.png';
  static const String news2 = 'assets/image/news-2.png';
  
  // Stats
  static const String stats1 = 'assets/image/stats-1.png';
  static const String stats2 = 'assets/image/stats-2.png';
  static const String stats3 = 'assets/image/stats-3.png';
  static const String stats4 = 'assets/image/stats-4.png';
}

class ScoringQuestion {
  final String code;
  final String label;
  final String group;
  final int score;
  final bool isGate;

  const ScoringQuestion({
    required this.code,
    required this.label,
    required this.group,
    required this.score,
    required this.isGate,
  });
}

class AppConstants {
  static const String appName = 'STPI Mobile';

  // Scoring Rules cached statically in app for offline capability
  static const List<ScoringQuestion> scoringQuestions = [
    ScoringQuestion(
      code: 'batuk_2_minggu',
      label: 'Batuk terus-menerus ≥ 2 minggu',
      group: 'gejala_utama',
      score: 3,
      isGate: true,
    ),
    ScoringQuestion(
      code: 'demam_2_minggu',
      label: 'Demam > 2 minggu',
      group: 'gejala_utama',
      score: 2,
      isGate: true,
    ),
    ScoringQuestion(
      code: 'keringat_malam',
      label: 'Keringat malam tanpa aktivitas',
      group: 'gejala_utama',
      score: 2,
      isGate: true,
    ),
    ScoringQuestion(
      code: 'bb_turun',
      label: 'Penurunan berat badan signifikan',
      group: 'gejala_utama',
      score: 2,
      isGate: true,
    ),
    ScoringQuestion(
      code: 'batuk_darah',
      label: 'Batuk darah atau hemoptisis',
      group: 'faktor_pemberat',
      score: 3,
      isGate: false,
    ),
    ScoringQuestion(
      code: 'kontak_serumah',
      label: 'Kontak serumah dengan pasien TBC aktif',
      group: 'faktor_pemberat',
      score: 3,
      isGate: false,
    ),
    ScoringQuestion(
      code: 'dm_hiv',
      label: 'Penyakit penyerta DM atau HIV',
      group: 'faktor_pemberat',
      score: 2,
      isGate: false,
    ),
    ScoringQuestion(
      code: 'merokok_aktif',
      label: 'Merokok aktif',
      group: 'faktor_pemberat',
      score: 1,
      isGate: false,
    ),
    ScoringQuestion(
      code: 'lingkungan_padat',
      label: 'Tinggal di lingkungan padat atau kumuh',
      group: 'faktor_pemberat',
      score: 1,
      isGate: false,
    ),
  ];
}
