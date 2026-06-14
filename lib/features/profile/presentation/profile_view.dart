import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/supabase_service.dart';

class ProfileView extends ConsumerStatefulWidget {
  const ProfileView({super.key});

  @override
  ConsumerState<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends ConsumerState<ProfileView> {
  Map<String, dynamic>? _kaderProfile;
  bool _isLoading = false;
  int _totalScreenings = 0;

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    setState(() => _isLoading = true);
    try {
      final supabase = ref.read(supabaseServiceProvider);
      final userId = supabase.currentUser?.id;
      if (userId == null) return;

      // 1. Fetch from kaders table
      final response = await supabase.client
          .from('kaders')
          .select('nama, nik, hp, email, kab_kota, status')
          .eq('user_id', userId)
          .maybeSingle();

      if (response != null) {
        setState(() {
          _kaderProfile = Map<String, dynamic>.from(response);
        });
        
        // 2. Fetch total screenings for this user
        final screeningCount = await supabase.client
            .from('screening_sessions')
            .select('id')
            .eq('kader_id', userId); // For simple demo we count sessions or results
            
        setState(() {
          _totalScreenings = (screeningCount as List?)?.length ?? 0;
        });
      } else {
        _setMockProfile(userId);
      }
    } catch (_) {
      _setMockProfile('dummy');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _setMockProfile(String userId) {
    _kaderProfile = {
      'nama': 'Ibu Sari',
      'nik': '3201010101010001',
      'hp': '08123456789',
      'email': 'kader@gmail.com',
      'kab_kota': 'Bogor',
      'status': 'aktif',
    };
    _totalScreenings = 12;
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Log Out'),
          content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal', style: TextStyle(color: AppColors.textMuted)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Log Out', style: TextStyle(color: AppColors.primary)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await ref.read(supabaseServiceProvider).signOut();
      if (mounted) {
        context.go('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final String name = _kaderProfile?['nama'] ?? 'Kader STPI';
    final String nik = _kaderProfile?['nik'] ?? '-';
    final String location = _kaderProfile?['kab_kota'] ?? '-';

    return Scaffold(
      backgroundColor: AppColors.backgroundSoft,
      appBar: AppBar(
        title: const Text('Profil Saya'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile Card
            Container(
              color: AppColors.background,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Column(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.primaryLight,
                    radius: 40,
                    child: const Icon(
                      Icons.person,
                      color: AppColors.primary,
                      size: 50,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    name,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'NIK: $nik',
                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Kader Komunitas • $location',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            
            // Statistics Card
            _buildStatsCard(),
            const SizedBox(height: 12),

            // Profile Menus
            _buildMenuSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard() {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('Total Skrining', '$_totalScreenings Kali'),
          Container(height: 30, width: 1, color: AppColors.border),
          _buildStatItem('Status Kader', 'Aktif'),
        ],
      ),
    );
  }

  Widget _buildStatItem(String title, String value) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.text),
        )
      ],
    );
  }

  Widget _buildMenuSection() {
    return Container(
      color: AppColors.background,
      child: Column(
        children: [
          _buildMenuItem(Icons.edit_outlined, 'Edit Profil', () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Fitur edit profil segera hadir.')),
            );
          }),
          const Divider(height: 1, indent: 56),
          _buildMenuItem(Icons.lock_outline, 'Ubah Password', () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Fitur ubah password segera hadir.')),
            );
          }),
          const Divider(height: 1, indent: 56),
          _buildMenuItem(Icons.help_outline, 'Bantuan & FAQ', () {
             ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Halaman bantuan segera hadir.')),
            );
          }),
          const Divider(height: 1, indent: 56),
          _buildMenuItem(
            Icons.logout,
            'Keluar Akun',
            _logout,
            textColor: AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(
    IconData icon,
    String title,
    VoidCallback onTap, {
    Color textColor = AppColors.text,
  }) {
    return ListTile(
      leading: Icon(icon, color: textColor == AppColors.primary ? AppColors.primary : AppColors.textLight),
      title: Text(
        title,
        style: TextStyle(color: textColor, fontWeight: FontWeight.w600, fontSize: 15),
      ),
      trailing: const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
      onTap: onTap,
    );
  }
}
