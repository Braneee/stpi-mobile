import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/supabase_service.dart';

class PendingScreen extends ConsumerStatefulWidget {
  const PendingScreen({super.key});

  @override
  ConsumerState<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends ConsumerState<PendingScreen> {
  bool _isChecking = false;

  Future<void> _checkStatus() async {
    setState(() => _isChecking = true);
    try {
      final supabase = ref.read(supabaseServiceProvider);
      final userId = supabase.currentUser?.id;
      if (userId == null) {
        context.go('/login');
        return;
      }

      // Check if user is active
      final userResponse = await supabase.client
          .from('users')
          .select('is_active')
          .eq('id', userId)
          .single();

      final isActive = userResponse['is_active'] as bool? ?? false;
      if (!isActive) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Akun Anda dinonaktifkan oleh admin.')),
        );
        return;
      }

      final response = await supabase.client
          .from('kaders')
          .select('status')
          .eq('user_id', userId)
          .maybeSingle();

      if (response != null) {
        final status = response['status'] as String? ?? 'verifikasi';
        if (status == 'aktif') {
          context.go('/home');
        } else if (status == 'ditolak') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pendaftaran Anda ditolak. Hubungi admin.')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pendaftaran masih menunggu verifikasi admin.')),
          );
        }
      } else {
        // Fallback
        context.go('/home');
      }
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memeriksa status. Coba lagi.')),
      );
    } finally {
      setState(() => _isChecking = false);
    }
  }

  Future<void> _logout() async {
    try {
      await ref.read(supabaseServiceProvider).signOut();
      context.go('/login');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    color: AppColors.primary,
                    size: 80,
                  ),
                ),
              ),
              const SizedBox(height: 40),
              Text(
                'Menunggu Verifikasi',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 16),
              Text(
                'Terima kasih telah mendaftar sebagai kader. Pendaftaran Anda sedang dalam proses verifikasi oleh tim administrator STPI.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textMuted,
                      height: 1.5,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                'Silakan periksa kembali beberapa saat lagi atau hubungi administrator jika memerlukan bantuan.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      height: 1.5,
                    ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: _isChecking ? null : _checkStatus,
                child: _isChecking
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Periksa Status'),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _logout,
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: const Text('Log Out', style: TextStyle(color: AppColors.text)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
