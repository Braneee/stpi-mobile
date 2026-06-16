import 'package:flutter_test/flutter_test.dart';
import 'package:stpi_mobile/core/constants/app_constants.dart';

// Replicated risk scoring function for programmatic unit testing
Map<String, dynamic> calculateRisk(Map<String, bool> answers) {
  // 1. Check if any gate symptom is checked
  final hasGate = answers['batuk_2_minggu'] == true ||
      answers['demam_2_minggu'] == true ||
      answers['keringat_malam'] == true ||
      answers['bb_turun'] == true;

  if (!hasGate) {
    return {
      'score': 0,
      'level': 'rendah',
      'recommendation': 'Edukasi pencegahan TBC, catat data warga, jadwalkan skrining ulang 6 bulan kemudian.',
    };
  }

  // 2. Sum scores
  int score = 0;
  for (final question in AppConstants.scoringQuestions) {
    if (answers[question.code] == true) {
      score += question.score;
    }
  }

  String level;
  if (score >= 8) {
    level = 'tinggi';
  } else if (score >= 4) {
    level = 'sedang';
  } else {
    level = 'rendah';
  }

  String recommendation;
  if (level == 'tinggi') {
    recommendation = 'Segera arahkan ke klinik/faskes untuk pemeriksaan dahak atau rontgen dada.';
  } else if (level == 'sedang') {
    recommendation = 'Catat dan pantau, sarankan ke Puskesmas terdekat, jadwalkan skrining ulang 1 bulan kemudian.';
  } else {
    recommendation = 'Edukasi pencegahan TBC, catat data warga, jadwalkan skrining ulang 6 bulan kemudian.';
  }

  return {
    'score': score,
    'level': level,
    'recommendation': recommendation,
  };
}

void main() {
  group('TB Risk Scoring Logic Tests', () {
    test('Low Risk: No gate symptoms present', () {
      final answers = {
        'batuk_2_minggu': false,
        'demam_2_minggu': false,
        'keringat_malam': false,
        'bb_turun': false,
        'batuk_darah': true, // Weight symptom present
        'kontak_serumah': true,
        'dm_hiv': false,
        'merokok_aktif': false,
        'lingkungan_padat': false,
      };

      final result = calculateRisk(answers);
      expect(result['score'], equals(0));
      expect(result['level'], equals('rendah'));
    });

    test('Medium Risk: Gate symptom + small weight symptom', () {
      final answers = {
        'batuk_2_minggu': true, // Gate (score 3)
        'demam_2_minggu': false,
        'keringat_malam': false,
        'bb_turun': false,
        'batuk_darah': false,
        'kontak_serumah': false,
        'dm_hiv': false,
        'merokok_aktif': true, // Weight (score 1)
        'lingkungan_padat': false,
      };

      final result = calculateRisk(answers);
      expect(result['score'], equals(4)); // 3 + 1
      expect(result['level'], equals('sedang'));
    });

    test('High Risk: Multiple gate symptoms and weights', () {
      final answers = {
        'batuk_2_minggu': true, // Gate (score 3)
        'demam_2_minggu': true, // Gate (score 2)
        'keringat_malam': false,
        'bb_turun': false,
        'batuk_darah': false,
        'kontak_serumah': true, // Weight (score 3)
        'dm_hiv': false,
        'merokok_aktif': false,
        'lingkungan_padat': false,
      };

      final result = calculateRisk(answers);
      expect(result['score'], equals(8)); // 3 + 2 + 3
      expect(result['level'], equals('tinggi'));
    });
  });
}
