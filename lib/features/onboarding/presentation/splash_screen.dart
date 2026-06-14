import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/supabase_service.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    final supabase = ref.read(supabaseServiceProvider);
    final session = supabase.currentSession;

    if (session == null) {
      context.go('/login');
    } else {
      try {
        final userId = session.user.id;
        final response = await supabase.client
            .from('users')
            .select('role, is_active')
            .eq('id', userId)
            .single();

        final isActive = response['is_active'] as bool? ?? false;
        if (!isActive) {
          context.go('/pending');
          return;
        }

        // Check if role is kader, and fetch status in kaders table
        final kaderResponse = await supabase.client
            .from('kaders')
            .select('status')
            .eq('user_id', userId)
            .maybeSingle();

        if (kaderResponse != null) {
          final status = kaderResponse['status'] as String? ?? 'verifikasi';
          if (status == 'aktif') {
            context.go('/home');
          } else {
            context.go('/pending');
          }
        } else {
          // If no kader profile is linked but user is active, go to home
          context.go('/home');
        }
      } catch (_) {
        // Safe fallback to home if lookup fails but session exists
        context.go('/home');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              AppAssets.logo,
              width: 120,
              height: 120,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.local_hospital,
                  color: AppColors.primary,
                  size: 80,
                );
              },
            ),
            const SizedBox(height: 24),
            Text(
              AppConstants.appName,
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: AppColors.primary,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Stop TB Partnership Indonesia',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    letterSpacing: 0.5,
                  ),
            ),
            const SizedBox(height: 48),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
