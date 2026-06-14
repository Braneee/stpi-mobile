import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import './core/constants/app_constants.dart';
import './core/theme/app_theme.dart';
import './core/services/supabase_service.dart';
import './core/services/hive_service.dart';
import './routes/app_routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Services via a simple bootstrapper
  final supabaseService = SupabaseService();
  final hiveService = HiveService();

  // Run initialization in parallel for fast start times
  await Future.wait([
    supabaseService.initialize(),
    hiveService.initialize(),
  ]);

  runApp(
    ProviderScope(
      overrides: [
        supabaseServiceProvider.overrideWithValue(supabaseService),
        hiveServiceProvider.overrideWithValue(hiveService),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: AppRoutes.router,
    );
  }
}
