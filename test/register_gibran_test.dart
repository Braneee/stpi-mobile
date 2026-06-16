import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';

class MyGotrueAsyncStorage extends GotrueAsyncStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> getItem({required String key}) async => _data[key];

  @override
  Future<void> removeItem({required String key}) async => _data.remove(key);

  @override
  Future<void> setItem({required String key, required String value}) async => _data[key] = value;
}

void main() {
  test('Register Gibran as Kader in Supabase', () async {
    print("=== START REGISTRATION OF GIBRAN ===");
    try {
      final envFile = File('.env');
      expect(envFile.existsSync(), true, reason: "File .env must exist");
      
      final lines = envFile.readAsLinesSync();
      String url = '';
      String anonKey = '';
      for (var line in lines) {
        if (line.trim().startsWith('#') || line.trim().isEmpty) continue;
        final parts = line.split('=');
        if (parts.length >= 2) {
          final key = parts[0].trim();
          final val = parts.sublist(1).join('=').trim();
          if (key == 'SUPABASE_URL') url = val;
          if (key == 'SUPABASE_ANON_KEY') anonKey = val;
        }
      }

      print("URL: $url");
      
      // Initialize pure SupabaseClient with in-memory storage
      final supabase = SupabaseClient(
        url,
        anonKey,
        authOptions: AuthClientOptions(
          pkceAsyncStorage: MyGotrueAsyncStorage(),
        ),
      );
      print("Supabase Initialized!");

      final email = 'raishilmy0@gmail.com';
      final password = 'password123';
      final name = 'Gibran';
      final nik = '3329111212990001'; // 16 digits
      final hp = '081234567890';

      print("Auth: Signing up user $email...");
      AuthResponse authResponse;
      try {
        authResponse = await supabase.auth.signUp(
          email: email,
          password: password,
        );
        print("Auth sign up successful!");
      } catch (authError) {
        print("Sign up error: $authError");
        print("Attempting log in instead...");
        authResponse = await supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
        print("Auth sign in successful!");
      }

      final user = authResponse.user;
      expect(user, isNotNull, reason: "User must not be null");
      print("Auth successful! ID: ${user!.id}");

      print("Inserting to public.users...");
      try {
        await supabase.from('users').upsert({
          'id': user.id,
          'name': name,
          'email': email,
          'phone_number': hp,
          'role': 'kader',
          'is_active': true,
        });
        print("Insert public.users: SUCCESS");
      } catch (e) {
        print("Insert public.users: FAILED: $e");
      }

      print("Inserting to public.kaders...");
      try {
        await supabase.from('kaders').upsert({
          'user_id': user.id,
          'nama': name,
          'nik': nik,
          'hp': hp,
          'email': email,
          'tempat_lahir': 'Brebes',
          'tanggal_lahir': '1999-12-12',
          'jenis_kelamin': 'L',
          'alamat': 'Jl. Brebes No. 12',
          'provinsi': 'Jawa Tengah',
          'kab_kota': 'Brebes',
          'kecamatan': 'Brebes',
          'pekerjaan': 'Swasta',
          'pendidikan': 'S1',
          'motivasi': 'Membantu pencegahan TBC',
          'pengalaman_tb': 'Tidak Ada',
          'ketersediaan': 'Full-time',
          'status': 'verifikasi',
        });
        print("Insert public.kaders: SUCCESS");
      } catch (e) {
        print("Insert public.kaders: FAILED: $e");
      }

      print("=== REGISTRATION OF GIBRAN COMPLETED ===");
    } catch (e) {
      print("Global error in test: $e");
      fail("Test failed: $e");
    }
  });
}
