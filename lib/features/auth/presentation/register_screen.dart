import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/supabase_service.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _hpController = TextEditingController();
  final _nikController = TextEditingController();
  final _tempatLahirController = TextEditingController();
  final _alamatController = TextEditingController();
  final _provinsiController = TextEditingController();
  final _kabKotaController = TextEditingController();
  final _kecamatanController = TextEditingController();
  final _pekerjaanController = TextEditingController();
  final _motivasiController = TextEditingController();

  DateTime? _tanggalLahir;
  String _jenisKelamin = 'L';
  String _pendidikan = 'SMA';
  String _pengalamanTb = 'Tidak Ada';
  String _ketersediaan = 'Part-time';

  int _currentStep = 0;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _hpController.dispose();
    _nikController.dispose();
    _tempatLahirController.dispose();
    _alamatController.dispose();
    _provinsiController.dispose();
    _kabKotaController.dispose();
    _kecamatanController.dispose();
    _pekerjaanController.dispose();
    _motivasiController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _tanggalLahir) {
      setState(() {
        _tanggalLahir = picked;
      });
    }
  }

  Future<void> _submitRegister() async {
    if (!_formKey.currentState!.validate()) return;
    if (_tanggalLahir == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanggal lahir wajib diisi')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final supabase = ref.read(supabaseServiceProvider);

      // 1. Sign up user in auth
      final authResponse = await supabase.signUpWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final user = authResponse.user;
      if (user == null) {
        throw Exception('Registrasi gagal. Coba lagi.');
      }

      // 2. Insert into public.users
      await supabase.client.from('users').insert({
        'id': user.id,
        'name': _namaController.text.trim(),
        'email': _emailController.text.trim(),
        'phone_number': _hpController.text.trim(),
        'role': 'kader',
        'is_active': true,
      });

      // 3. Insert into public.kaders (status = verifikasi)
      await supabase.client.from('kaders').insert({
        'user_id': user.id,
        'nama': _namaController.text.trim(),
        'nik': _nikController.text.trim(),
        'hp': _hpController.text.trim(),
        'email': _emailController.text.trim(),
        'tempat_lahir': _tempatLahirController.text.trim(),
        'tanggal_lahir': DateFormat('yyyy-MM-dd').format(_tanggalLahir!),
        'jenis_kelamin': _jenisKelamin,
        'alamat': _alamatController.text.trim(),
        'provinsi': _provinsiController.text.trim(),
        'kab_kota': _kabKotaController.text.trim(),
        'kecamatan': _kecamatanController.text.trim(),
        'pekerjaan': _pekerjaanController.text.trim(),
        'pendidikan': _pendidikan,
        'motivasi': _motivasiController.text.trim(),
        'pengalaman_tb': _pengalamanTb,
        'ketersediaan': _ketersediaan,
        'status': 'verifikasi',
      });

      context.go('/pending');
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Pendaftaran Kader Baru'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: Stepper(
          type: StepperType.vertical,
          currentStep: _currentStep,
          onStepContinue: () {
            if (_currentStep < 2) {
              setState(() => _currentStep += 1);
            } else {
              _submitRegister();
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
                          : Text(_currentStep == 2 ? 'Kirim Pendaftaran' : 'Lanjut'),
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
              title: const Text('Akun'),
              isActive: _currentStep >= 0,
              state: _currentStep > 0 ? StepState.complete : StepState.editing,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_errorMessage != null) ...[
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: AppColors.riskHigh, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _buildLabel('Nama Lengkap'),
                  TextFormField(
                    controller: _namaController,
                    decoration: const InputDecoration(hintText: 'Nama lengkap sesuai KTP'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Nama wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Nomor Induk Kependudukan (NIK)'),
                  TextFormField(
                    controller: _nikController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: '16 digit NIK'),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'NIK wajib diisi';
                      if (v.length != 16) return 'NIK harus 16 digit';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Email'),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(hintText: 'contoh@email.com'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Email wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Password'),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(hintText: 'Minimal 6 karakter'),
                    validator: (v) => v == null || v.length < 6 ? 'Password minimal 6 karakter' : null,
                  ),
                ],
              ),
            ),
            Step(
              title: const Text('Profil'),
              isActive: _currentStep >= 1,
              state: _currentStep > 1 ? StepState.complete : StepState.editing,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildLabel('No. Handphone / WhatsApp'),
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
                              validator: (v) => v == null || v.isEmpty ? 'Wajib diisi' : null,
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
                                      ),
                                    ),
                                    const Icon(Icons.calendar_today, size: 18, color: AppColors.textMuted),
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
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('Laki-laki'),
                          value: 'L',
                          groupValue: _jenisKelamin,
                          onChanged: (v) => setState(() => _jenisKelamin = v!),
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('Perempuan'),
                          value: 'P',
                          groupValue: _jenisKelamin,
                          onChanged: (v) => setState(() => _jenisKelamin = v!),
                        ),
                      ),
                    ],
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
                    validator: (v) => v == null || v.isEmpty ? 'Wajib diisi' : null,
                  ),
                ],
              ),
            ),
            Step(
              title: const Text('Alamat & Minat'),
              isActive: _currentStep >= 2,
              state: StepState.editing,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildLabel('Provinsi'),
                  TextFormField(
                    controller: _provinsiController,
                    decoration: const InputDecoration(hintText: 'Contoh: Jawa Barat'),
                    validator: (v) => v == null || v.isEmpty ? 'Provinsi wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Kabupaten / Kota'),
                  TextFormField(
                    controller: _kabKotaController,
                    decoration: const InputDecoration(hintText: 'Contoh: Bogor'),
                    validator: (v) => v == null || v.isEmpty ? 'Kabupaten/Kota wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Kecamatan'),
                  TextFormField(
                    controller: _kecamatanController,
                    decoration: const InputDecoration(hintText: 'Contoh: Cisarua'),
                    validator: (v) => v == null || v.isEmpty ? 'Kecamatan wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Alamat Rumah'),
                  TextFormField(
                    controller: _alamatController,
                    maxLines: 2,
                    decoration: const InputDecoration(hintText: 'Alamat lengkap beserta RT/RW'),
                    validator: (v) => v == null || v.isEmpty ? 'Alamat wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Motivasi Bergabung'),
                  TextFormField(
                    controller: _motivasiController,
                    maxLines: 3,
                    decoration: const InputDecoration(hintText: 'Mengapa Anda ingin bergabung menjadi kader STPI?'),
                    validator: (v) => v == null || v.isEmpty ? 'Motivasi wajib diisi' : null,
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
