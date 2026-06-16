import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/hive_service.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _namaController = TextEditingController();
  final _hpController = TextEditingController();
  final _tempatLahirController = TextEditingController();
  final _alamatController = TextEditingController();
  final _pekerjaanController = TextEditingController();
  final _motivasiController = TextEditingController();
  
  DateTime? _tanggalLahir;
  String _jenisKelamin = 'L';
  String _pendidikan = 'SMA';
  String _pengalamanTb = 'Tidak Ada';
  String _ketersediaan = 'Part-time';
  
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentProfile();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hpController.dispose();
    _tempatLahirController.dispose();
    _alamatController.dispose();
    _pekerjaanController.dispose();
    _motivasiController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentProfile() async {
    setState(() => _isLoading = true);
    try {
      final supabase = ref.read(supabaseServiceProvider);
      final userId = supabase.currentUser?.id;
      if (userId == null) return;

      final response = await supabase.client
          .from('kaders')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (response != null) {
        _namaController.text = response['nama'] ?? '';
        _hpController.text = response['hp'] ?? '';
        _tempatLahirController.text = response['tempat_lahir'] ?? '';
        _alamatController.text = response['alamat'] ?? '';
        _pekerjaanController.text = response['pekerjaan'] ?? '';
        _motivasiController.text = response['motivasi'] ?? '';
        _jenisKelamin = response['jenis_kelamin'] ?? 'L';
        _pendidikan = response['pendidikan'] ?? 'SMA';
        _pengalamanTb = response['pengalaman_tb'] ?? 'Tidak Ada';
        _ketersediaan = response['ketersediaan'] ?? 'Part-time';
        
        final tgl = response['tanggal_lahir'];
        if (tgl != null) {
          _tanggalLahir = DateTime.tryParse(tgl);
        }
      } else {
        _loadMockData();
      }
    } catch (_) {
      _loadMockData();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _loadMockData() {
    _namaController.text = 'Ibu Sari';
    _hpController.text = '08123456789';
    _tempatLahirController.text = 'Bogor';
    _alamatController.text = 'Jl. Raya Cisarua No. 10, RT 01/RW 03, Bogor';
    _pekerjaanController.text = 'Ibu Rumah Tangga';
    _motivasiController.text = 'Ingin membantu lingkungan sekitar terbebas dari TBC.';
    _tanggalLahir = DateTime(1985, 5, 20);
    _jenisKelamin = 'P';
    _pendidikan = 'SMA';
    _pengalamanTb = 'Pernah Mendampingi';
    _ketersediaan = 'Part-time';
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _tanggalLahir ?? DateTime(1990),
      firstDate: DateTime(1940),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _tanggalLahir) {
      setState(() {
        _tanggalLahir = picked;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    
    final supabase = ref.read(supabaseServiceProvider);
    final userId = supabase.currentUser?.id;
    
    final updateData = {
      'nama': _namaController.text.trim(),
      'hp': _hpController.text.trim(),
      'tempat_lahir': _tempatLahirController.text.trim(),
      'tanggal_lahir': _tanggalLahir != null ? DateFormat('yyyy-MM-dd').format(_tanggalLahir!) : null,
      'jenis_kelamin': _jenisKelamin,
      'alamat': _alamatController.text.trim(),
      'pekerjaan': _pekerjaanController.text.trim(),
      'pendidikan': _pendidikan,
      'motivasi': _motivasiController.text.trim(),
      'pengalaman_tb': _pengalamanTb,
      'ketersediaan': _ketersediaan,
    };

    try {
      if (userId != null) {
        await supabase.client
            .from('kaders')
            .update(updateData)
            .eq('user_id', userId);
            
        // Also update name in public.users table
        await supabase.client
            .from('users')
            .update({'name': _namaController.text.trim()})
            .eq('id', userId);
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      // Offline fallback: save locally
      final hive = ref.read(hiveServiceProvider);
      await hive.saveSession('local_kader_profile', updateData);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil disimpan secara lokal (Offline).')),
      );
      Navigator.of(context).pop(true);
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
        title: const Text('Edit Profil'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildLabel('Nama Lengkap'),
                    TextFormField(
                      controller: _namaController,
                      decoration: const InputDecoration(hintText: 'Nama lengkap Anda'),
                      validator: (v) => v == null || v.isEmpty ? 'Nama wajib diisi' : null,
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Nomor HP / WhatsApp'),
                    TextFormField(
                      controller: _hpController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(hintText: '08xxxxxxxxxx'),
                      validator: (v) => v == null || v.isEmpty ? 'Nomor HP wajib diisi' : null,
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Tempat Lahir'),
                              TextFormField(
                                controller: _tempatLahirController,
                                decoration: const InputDecoration(hintText: 'Kota kelahiran'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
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
                      ],
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Jenis Kelamin'),
                    DropdownButtonFormField<String>(
                      value: _jenisKelamin,
                      isExpanded: true,
                      decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                      items: const [
                        DropdownMenuItem(value: 'L', child: Text('Laki-laki', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'P', child: Text('Perempuan', overflow: TextOverflow.ellipsis)),
                      ],
                      selectedItemBuilder: (BuildContext context) {
                        return const [
                          Text('Laki-laki', overflow: TextOverflow.ellipsis),
                          Text('Perempuan', overflow: TextOverflow.ellipsis),
                        ];
                      },
                      onChanged: (v) => setState(() => _jenisKelamin = v!),
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Pendidikan Terakhir'),
                    DropdownButtonFormField<String>(
                      value: _pendidikan,
                      isExpanded: true,
                      decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                      items: const [
                        DropdownMenuItem(value: 'SD', child: Text('SD', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'SMP', child: Text('SMP', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'SMA', child: Text('SMA/SMK', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'D3', child: Text('D3 Diploma', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'S1', child: Text('S1 Sarjana', overflow: TextOverflow.ellipsis)),
                      ],
                      selectedItemBuilder: (BuildContext context) {
                        return const [
                          Text('SD', overflow: TextOverflow.ellipsis),
                          Text('SMP', overflow: TextOverflow.ellipsis),
                          Text('SMA/SMK', overflow: TextOverflow.ellipsis),
                          Text('D3 Diploma', overflow: TextOverflow.ellipsis),
                          Text('S1 Sarjana', overflow: TextOverflow.ellipsis),
                        ];
                      },
                      onChanged: (v) => setState(() => _pendidikan = v!),
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Pekerjaan'),
                    TextFormField(
                      controller: _pekerjaanController,
                      decoration: const InputDecoration(hintText: 'Pekerjaan saat ini'),
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Alamat Rumah'),
                    TextFormField(
                      controller: _alamatController,
                      maxLines: 2,
                      decoration: const InputDecoration(hintText: 'Alamat tinggal saat ini'),
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Motivasi Bergabung'),
                    TextFormField(
                      controller: _motivasiController,
                      maxLines: 3,
                      decoration: const InputDecoration(hintText: 'Tuliskan motivasi Anda'),
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Pengalaman Pendampingan TBC'),
                    DropdownButtonFormField<String>(
                      value: _pengalamanTb,
                      isExpanded: true,
                      decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                      items: const [
                        DropdownMenuItem(value: 'Tidak Ada', child: Text('Tidak Ada', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'Pernah Mendampingi', child: Text('Pernah Mendampingi', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'Penyintas TBC', child: Text('Saya adalah penyintas TBC', overflow: TextOverflow.ellipsis)),
                      ],
                      selectedItemBuilder: (BuildContext context) {
                        return const [
                          Text('Tidak Ada', overflow: TextOverflow.ellipsis),
                          Text('Pernah Mendampingi', overflow: TextOverflow.ellipsis),
                          Text('Saya adalah penyintas TBC', overflow: TextOverflow.ellipsis),
                        ];
                      },
                      onChanged: (v) => setState(() => _pengalamanTb = v!),
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Ketersediaan Waktu'),
                    DropdownButtonFormField<String>(
                      value: _ketersediaan,
                      isExpanded: true,
                      decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                      items: const [
                        DropdownMenuItem(value: 'Part-time', child: Text('Part-time (Beberapa jam per minggu)', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'Full-time', child: Text('Full-time (Aktif setiap hari)', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'Kondisional', child: Text('Kondisional (Tergantung penugasan)', overflow: TextOverflow.ellipsis)),
                      ],
                      selectedItemBuilder: (BuildContext context) {
                        return const [
                          Text('Part-time (Beberapa jam per minggu)', overflow: TextOverflow.ellipsis),
                          Text('Full-time (Aktif setiap hari)', overflow: TextOverflow.ellipsis),
                          Text('Kondisional (Tergantung penugasan)', overflow: TextOverflow.ellipsis),
                        ];
                      },
                      onChanged: (v) => setState(() => _ketersediaan = v!),
                    ),
                    const SizedBox(height: 32),

                    ElevatedButton(
                      onPressed: _isSaving ? null : _saveProfile,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Simpan Perubahan'),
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
