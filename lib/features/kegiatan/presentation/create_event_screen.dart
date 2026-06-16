import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/hive_service.dart';

class CreateEventScreen extends ConsumerStatefulWidget {
  const CreateEventScreen({super.key});

  @override
  ConsumerState<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends ConsumerState<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _judulController = TextEditingController();
  final _lokasiController = TextEditingController();
  final _deskripsiController = TextEditingController();
  
  DateTime? _tanggal;
  TimeOfDay? _jamMulai;
  TimeOfDay? _jamSelesai;
  
  bool _isSaving = false;

  @override
  void dispose() {
    _judulController.dispose();
    _lokasiController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null && picked != _tanggal) {
      setState(() {
        _tanggal = picked;
      });
    }
  }

  Future<void> _selectTime(BuildContext context, bool isStart) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isStart 
          ? const TimeOfDay(hour: 8, minute: 0)
          : const TimeOfDay(hour: 12, minute: 0),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _jamMulai = picked;
        } else {
          _jamSelesai = picked;
        }
      });
    }
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute:00';
  }

  String _slugify(String text) {
    final clean = text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .replaceAll(RegExp(r'\s+'), '-')
        .replaceAll(RegExp(r'-+'), '-');
    return '$clean-${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<void> _submitProposal() async {
    if (!_formKey.currentState!.validate()) return;
    if (_tanggal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanggal kegiatan wajib dipilih')),
      );
      return;
    }
    if (_jamMulai == null || _jamSelesai == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jam Mulai dan Jam Selesai wajib diisi')),
      );
      return;
    }

    setState(() => _isSaving = true);
    
    final supabase = ref.read(supabaseServiceProvider);
    final userId = supabase.currentUser?.id;
    
    final eventData = {
      'judul': _judulController.text.trim(),
      'slug': _slugify(_judulController.text.trim()),
      'tanggal': DateFormat('yyyy-MM-dd').format(_tanggal!),
      'jam_mulai': _formatTimeOfDay(_jamMulai!),
      'jam_selesai': _formatTimeOfDay(_jamSelesai!),
      'lokasi': _lokasiController.text.trim(),
      'deskripsi': _deskripsiController.text.trim(),
      'status': 'draft', // Draft status signifies proposed/pending event
      'created_by': userId,
    };

    try {
      if (userId == null) {
        throw Exception("Sesi pengguna tidak valid.");
      }
      
      await supabase.client.from('kegiatan_sosial').insert(eventData);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Usulan kegiatan berhasil diajukan dan menunggu persetujuan admin.')),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      // Offline fallback: save locally
      try {
        final hive = ref.read(hiveServiceProvider);
        final key = 'local_event_${DateTime.now().millisecondsSinceEpoch}';
        await hive.saveSession(key, eventData);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Usulan kegiatan disimpan secara lokal (Offline).')),
          );
          Navigator.of(context).pop(true);
        }
      } catch (hiveErr) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menyimpan usulan: ${e.toString()}')),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Usulkan Kegiatan Baru'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Card Info
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppColors.primary),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Setiap usulan kegiatan sosial baru akan dikirimkan ke Admin STPI untuk divalidasi sebelum dipublikasikan.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              _buildLabel('Judul Kegiatan / Event'),
              TextFormField(
                controller: _judulController,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Skrining TBC Warga RT 03 Desa Cihideung',
                ),
                validator: (v) => v == null || v.isEmpty ? 'Judul kegiatan wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              _buildLabel('Tanggal Pelaksanaan'),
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
                        _tanggal == null
                            ? 'Pilih tanggal pelaksanaan'
                            : DateFormat('dd MMMM yyyy').format(_tanggal!),
                        style: TextStyle(
                          color: _tanggal == null ? AppColors.textMuted : AppColors.text,
                          fontSize: 14,
                        ),
                      ),
                      const Icon(Icons.calendar_today, size: 18, color: AppColors.textMuted),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('Jam Mulai'),
                        InkWell(
                          onTap: () => _selectTime(context, true),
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
                                  _jamMulai == null
                                      ? 'Mulai'
                                      : _jamMulai!.format(context),
                                  style: TextStyle(
                                    color: _jamMulai == null ? AppColors.textMuted : AppColors.text,
                                    fontSize: 14,
                                  ),
                                ),
                                const Icon(Icons.access_time, size: 18, color: AppColors.textMuted),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('Jam Selesai'),
                        InkWell(
                          onTap: () => _selectTime(context, false),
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
                                  _jamSelesai == null
                                      ? 'Selesai'
                                      : _jamSelesai!.format(context),
                                  style: TextStyle(
                                    color: _jamSelesai == null ? AppColors.textMuted : AppColors.text,
                                    fontSize: 14,
                                  ),
                                ),
                                const Icon(Icons.access_time, size: 18, color: AppColors.textMuted),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              _buildLabel('Lokasi Pelaksanaan'),
              TextFormField(
                controller: _lokasiController,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Balai Warga RT 03, Cisarua',
                ),
                validator: (v) => v == null || v.isEmpty ? 'Lokasi wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              _buildLabel('Deskripsi & Rencana Kegiatan'),
              TextFormField(
                controller: _deskripsiController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Tuliskan deskripsi singkat kegiatan, sasaran warga, dan kebutuhan pendataan...',
                ),
                validator: (v) => v == null || v.isEmpty ? 'Deskripsi wajib diisi' : null,
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _isSaving ? null : _submitProposal,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Kirim Usulan Kegiatan'),
              ),
            ],
          ),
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
