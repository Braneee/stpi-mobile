import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/hive_service.dart';
import '../../../core/services/supabase_service.dart';

class ScreeningFormScreen extends ConsumerStatefulWidget {
  final String kegiatanId;
  const ScreeningFormScreen({super.key, required this.kegiatanId});

  @override
  ConsumerState<ScreeningFormScreen> createState() => _ScreeningFormScreenState();
}

class _ScreeningFormScreenState extends ConsumerState<ScreeningFormScreen> {
  final _formKey = GlobalKey<FormState>();
  int _currentStep = 0;
  bool _isLoading = false;

  // Warga controllers
  final _nikController = TextEditingController();
  final _namaController = TextEditingController();
  final _alamatController = TextEditingController();
  final _catatanController = TextEditingController();
  DateTime? _tanggalLahir;
  String _jenisKelamin = 'L';
  bool _consentVerbal = false;

  // Questionnaire responses
  final Map<String, bool> _answers = {
    'batuk_2_minggu': false,
    'demam_2_minggu': false,
    'keringat_malam': false,
    'bb_turun': false,
    'batuk_darah': false,
    'kontak_serumah': false,
    'dm_hiv': false,
    'merokok_aktif': false,
    'lingkungan_padat': false,
  };

  @override
  void dispose() {
    _nikController.dispose();
    _namaController.dispose();
    _alamatController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(1980),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _tanggalLahir) {
      setState(() {
        _tanggalLahir = picked;
      });
    }
  }

  Future<void> _lookupWarga(String nik) async {
    if (nik.length != 16) return;
    setState(() => _isLoading = true);

    try {
      // 1. Try local cache in Hive first
      final hive = ref.read(hiveServiceProvider);
      final cachedWargas = hive.getWargas();
      final localMatch = cachedWargas.cast<Map<String, dynamic>?>().firstWhere(
            (w) => w?['nik'] == nik,
            orElse: () => null,
          );

      if (localMatch != null) {
        _fillWargaData(localMatch);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data ditemukan di cache lokal.')),
        );
        return;
      }

      // 2. Try remote lookup in Supabase
      final supabase = ref.read(supabaseServiceProvider);
      final response = await supabase.client
          .from('wargas')
          .select('nik, nama_lengkap, alamat, tanggal_lahir, jenis_kelamin')
          .eq('nik', nik)
          .maybeSingle();

      if (response != null) {
        _fillWargaData(response);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data ditemukan di database online.')),
        );
      }
    } catch (_) {
      // Fail silently, let user fill manually
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _fillWargaData(Map<String, dynamic> data) {
    setState(() {
      _namaController.text = data['nama_lengkap'] ?? '';
      _alamatController.text = data['alamat'] ?? '';
      _jenisKelamin = data['jenis_kelamin'] ?? 'L';
      final tgl = data['tanggal_lahir'];
      if (tgl != null) {
        _tanggalLahir = DateTime.tryParse(tgl);
      }
    });
  }

  // Risk logic calculation (replicating TbRiskScoringService)
  Map<String, dynamic> _calculateRisk() {
    // 1. Check if any gate symptom is checked
    final hasGate = _answers['batuk_2_minggu']! ||
        _answers['demam_2_minggu']! ||
        _answers['keringat_malam']! ||
        _answers['bb_turun']!;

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
      if (_answers[question.code] == true) {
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

  Future<void> _submitScreening() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_consentVerbal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Persetujuan verbal warga wajib disetujui.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    
    final risk = _calculateRisk();
    final String nik = _nikController.text.trim();
    final String name = _namaController.text.trim();
    final String address = _alamatController.text.trim();
    final String? dob = _tanggalLahir != null ? DateFormat('yyyy-MM-dd').format(_tanggalLahir!) : null;

    final wargaData = {
      'nik': nik,
      'nama_lengkap': name,
      'alamat': address,
      'tanggal_lahir': dob,
      'jenis_kelamin': _jenisKelamin,
      'consent_verbal': true,
      'consent_at': DateTime.now().toIso8601String(),
    };

    final screeningData = {
      'sesi_id': 1, // Default or mock session id
      'warga_nik': nik,
      'jawaban_gejala': _answers,
      'skor_total': risk['score'],
      'level_risiko': risk['level'],
      'rekomendasi_tindakan': risk['recommendation'],
      'catatan_kader': _catatanController.text.trim(),
      'diperiksa_pada': DateTime.now().toIso8601String(),
    };

    final hive = ref.read(hiveServiceProvider);
    final supabase = ref.read(supabaseServiceProvider);

    // Save to Hive (local cache) first for offline durability
    await hive.saveWarga(nik, wargaData);
    await hive.saveResult(nik, screeningData);

    try {
      // Try to save to Supabase
      await supabase.client.from('wargas').upsert(wargaData);
      await supabase.client.from('screening_results').upsert(screeningData);
      
      // If upload succeeded, delete local cache to avoid duplicates in list
      await hive.deleteResult(nik);
      await hive.deleteWarga(nik);
    } catch (_) {
      // Keep in local cache (marked as offline/unsynced) if failed or offline
    }

    setState(() => _isLoading = false);

    // Go to result screen
    context.push(
      '/screening/result',
      extra: {
        'warga': wargaData,
        'risk': risk,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Skrining TB Baru')),
      body: Form(
        key: _formKey,
        child: Stepper(
          type: StepperType.vertical,
          currentStep: _currentStep,
          onStepContinue: () {
            if (_currentStep == 0) {
              if (_formKey.currentState!.validate()) {
                setState(() => _currentStep += 1);
              }
            } else if (_currentStep < 3) {
              setState(() => _currentStep += 1);
            } else {
              _submitScreening();
            }
          },
          onStepCancel: () {
            if (_currentStep > 0) {
              setState(() => _currentStep -= 1);
            }
          },
          controlsBuilder: (context, details) {
            return Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : details.onStepContinue,
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(_currentStep == 3 ? 'Kirim Skrining' : 'Lanjut'),
                    ),
                  ),
                  if (_currentStep > 0) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: details.onStepCancel,
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: const Text('Kembali', style: TextStyle(color: AppColors.text)),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
          steps: [
            Step(
              title: const Text('Warga'),
              isActive: _currentStep >= 0,
              state: _currentStep > 0 ? StepState.complete : StepState.editing,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildLabel('NIK Warga (16 digit)'),
                  TextFormField(
                    controller: _nikController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Masukkan NIK untuk auto-lookup',
                      suffixIcon: Icon(Icons.search),
                    ),
                    onChanged: _lookupWarga,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'NIK wajib diisi';
                      if (v.length != 16) return 'NIK harus 16 digit';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Nama Lengkap Warga'),
                  TextFormField(
                    controller: _namaController,
                    decoration: const InputDecoration(hintText: 'Nama lengkap sesuai KTP'),
                    validator: (v) => v == null || v.isEmpty ? 'Nama wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Alamat Rumah'),
                  TextFormField(
                    controller: _alamatController,
                    maxLines: 2,
                    decoration: const InputDecoration(hintText: 'Alamat tinggal warga'),
                    validator: (v) => v == null || v.isEmpty ? 'Alamat wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Tanggal Lahir'),
                            InkWell(
                              onTap: () => _selectDate(context),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.backgroundSoft,
                                  border: Border.all(color: AppColors.border),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _tanggalLahir == null
                                          ? 'Pilih tanggal'
                                          : DateFormat('dd MMM yyyy').format(_tanggalLahir!),
                                      style: TextStyle(
                                        color: _tanggalLahir == null ? AppColors.textMuted : AppColors.text,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const Icon(Icons.calendar_today, size: 16, color: AppColors.textMuted),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Jenis Kelamin'),
                            DropdownButtonFormField<String>(
                              value: _jenisKelamin,
                              isExpanded: true,
                              decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 12)),
                              items: const [
                                DropdownMenuItem(value: 'L', child: Text('Laki-laki', overflow: TextOverflow.ellipsis)),
                                DropdownMenuItem(value: 'P', child: Text('Perempuan', overflow: TextOverflow.ellipsis)),
                              ],
                              onChanged: (v) => setState(() => _jenisKelamin = v!),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Step(
              title: const Text('Persetujuan'),
              isActive: _currentStep >= 1,
              state: _currentStep > 1 ? StepState.complete : StepState.editing,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Lembar Persetujuan Verbal',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Text(
                      'Dengan mencentang persetujuan ini, kader menyatakan bahwa warga telah diberikan penjelasan mengenai skrining TBC ini dan warga secara sukarela setuju (verbal consent) untuk diperiksa gejalanya dan dicatat datanya untuk keperluan rujukan medis dan tindak lanjut dinas kesehatan.',
                      style: TextStyle(height: 1.5, color: AppColors.textLight, fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 20),
                  CheckboxListTile(
                    value: _consentVerbal,
                    activeColor: AppColors.primary,
                    title: const Text(
                      'Warga menyetujui secara verbal untuk dilakukan skrining.',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    onChanged: (v) => setState(() => _consentVerbal = v!),
                  ),
                ],
              ),
            ),
            Step(
              title: const Text('Gejala'),
              isActive: _currentStep >= 2,
              state: _currentStep > 2 ? StepState.complete : StepState.editing,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Gejala Utama (Wajib ada minimal salah satu)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ...AppConstants.scoringQuestions.where((q) => q.isGate).map((q) {
                    return SwitchListTile(
                      activeColor: AppColors.primary,
                      title: Text(q.label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                      subtitle: Text('Skor: +${q.score}', style: const TextStyle(color: AppColors.textMuted)),
                      value: _answers[q.code]!,
                      onChanged: (v) => setState(() => _answers[q.code] = v),
                    );
                  }).toList(),
                ],
              ),
            ),
            Step(
              title: const Text('Faktor'),
              isActive: _currentStep >= 3,
              state: StepState.editing,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Faktor Pemberat (Faktor risiko tambahan)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ...AppConstants.scoringQuestions.where((q) => !q.isGate).map((q) {
                    return SwitchListTile(
                      activeColor: AppColors.primary,
                      title: Text(q.label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                      subtitle: Text('Skor: +${q.score}', style: const TextStyle(color: AppColors.textMuted)),
                      value: _answers[q.code]!,
                      onChanged: (v) => setState(() => _answers[q.code] = v),
                    );
                  }).toList(),
                  const Divider(height: 24),
                  _buildLabel('Catatan Kader (Opsional)'),
                  TextFormField(
                    controller: _catatanController,
                    maxLines: 2,
                    decoration: const InputDecoration(hintText: 'Catatan tambahan kondisi warga'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 4),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text, fontSize: 14),
      ),
    );
  }
}
