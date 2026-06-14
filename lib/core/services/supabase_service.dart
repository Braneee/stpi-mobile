import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SupabaseService {
  late final SupabaseClient client;

  Future<void> initialize() async {
    // Attempt to load .env, fall back if not available or configure placeholders
    String url = 'https://your-supabase-url.supabase.co';
    String anonKey = 'your-supabase-anon-key-placeholder';
    
    try {
      await dotenv.load(fileName: ".env");
      url = dotenv.get('SUPABASE_URL', fallback: url);
      anonKey = dotenv.get('SUPABASE_ANON_KEY', fallback: anonKey);
    } catch (_) {
      // .env not loaded or variables missing, use fallback
    }

    if (url.contains('your-supabase-url')) {
      // Log warning but don't crash to let mock data or setup continue
      print("Warning: Supabase credentials are still placeholders. Please update .env");
    }

    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
    );
    client = Supabase.instance.client;
  }

  // Auth Methods
  User? get currentUser => client.auth.currentUser;
  Session? get currentSession => client.auth.currentSession;
  Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange;

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    return await client.auth.signUp(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  // Database helper shortcuts
  SupabaseQueryBuilder from(String table) => client.from(table);
}

final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return SupabaseService();
});

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return ref.watch(supabaseServiceProvider).client;
});
