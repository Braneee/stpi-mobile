import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/onboarding/presentation/splash_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/pending_screen.dart';
import '../features/home/presentation/main_navigation_hub.dart';
import '../features/artikel/presentation/article_detail_screen.dart';
import '../features/kegiatan/presentation/kegiatan_detail_screen.dart';
import '../features/screening/presentation/screening_form_screen.dart';
import '../features/screening/presentation/screening_result_screen.dart';
import '../features/kader/presentation/rekap_sosialisasi_screen.dart';
import '../features/profile/presentation/edit_profile_screen.dart';
import '../features/profile/presentation/change_password_screen.dart';
import '../features/profile/presentation/help_faq_screen.dart';
import '../features/kegiatan/presentation/create_event_screen.dart';
import '../features/kegiatan/presentation/documents_screen.dart';

class AppRoutes {
  static final GoRouter router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/pending',
        builder: (context, state) => const PendingScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) {
          final tabQuery = state.uri.queryParameters['tab'];
          final initialTab = int.tryParse(tabQuery ?? '0') ?? 0;
          return MainNavigationHub(initialTab: initialTab);
        },
      ),
      GoRoute(
        path: '/artikel/:slug',
        builder: (context, state) {
          final slug = state.pathParameters['slug'] ?? '';
          return ArticleDetailScreen(slug: slug);
        },
      ),
      GoRoute(
        path: '/kegiatan/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return KegiatanDetailScreen(id: id);
        },
      ),
      GoRoute(
        path: '/screening/kegiatan/:kegiatanId',
        builder: (context, state) {
          final kegiatanId = state.pathParameters['kegiatanId'] ?? '';
          return ScreeningFormScreen(kegiatanId: kegiatanId);
        },
      ),
      GoRoute(
        path: '/screening/result',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final warga = extra['warga'] as Map<String, dynamic>? ?? {};
          final risk = extra['risk'] as Map<String, dynamic>? ?? {};
          return ScreeningResultScreen(warga: warga, risk: risk);
        },
      ),
      GoRoute(
        path: '/rekap/:kegiatanId',
        builder: (context, state) {
          final kegiatanId = state.pathParameters['kegiatanId'] ?? '';
          return RekapSosialisasiScreen(kegiatanId: kegiatanId);
        },
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/change-password',
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: '/help-faq',
        builder: (context, state) => const HelpFaqScreen(),
      ),
      GoRoute(
        path: '/create-event',
        builder: (context, state) => const CreateEventScreen(),
      ),
      GoRoute(
        path: '/documents',
        builder: (context, state) => const DocumentsScreen(),
      ),
    ],
  );
}
