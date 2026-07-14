import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // ============================================
  // STREAM AUTH STATE CHANGES
  // ============================================

  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  // ============================================
  // CURRENT USER & SESSION
  // ============================================

  User? get currentUser => _supabase.auth.currentUser;
  Session? get currentSession => _supabase.auth.currentSession;
  bool get isAuthenticated => currentUser != null;

  String? get userId => currentUser?.id;
  String? get userEmail => currentUser?.email;
  String? getUserMetadata(String key) {
    return currentUser?.userMetadata?[key] as String?;
  }

  // ============================================
  // SIGN UP
  // ============================================

  Future<AuthResult> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
  }) async {
    try {
      print('\n╔══════════════════════════════════════════════════════╗');
      print('║         SIGN UP ATTEMPT START                         ║');
      print('╚══════════════════════════════════════════════════════╝');

      print('🔵 Name: $name');
      print('🔵 Email: $email');
      print('🔵 Phone: $phone');

      // Validation
      if (name.isEmpty || email.isEmpty || phone.isEmpty) {
        print('❌ Validation failed: data not complete');
        return AuthResult(success: false, message: 'Data tidak lengkap');
      }

      if (password.length < 6) {
        print('❌ Validation failed: password < 6');
        return AuthResult(
          success: false,
          message: 'Password minimal 6 karakter',
        );
      }

      if (password != confirmPassword) {
        print('❌ Validation failed: passwords not match');
        return AuthResult(success: false, message: 'Password tidak cocok');
      }

      print('\n📱 STEP 1: Supabase Sign Up');
      print('🔵 Calling supabase.auth.signUp...');

      final response = await _supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'name': name,
          'phone': phone,
          'role': 'customer',
          'status': 'active',
          'wallet_balance': 0,
        },
      );

      if (response.user == null) {
        print('❌ Supabase user is NULL');
        return AuthResult(success: false, message: 'Registrasi gagal');
      }

      final userId = response.user!.id;
      print('✅ Supabase sign-up successful');
      print('   UID: $userId');

      // Simpan session ke secure storage
      await _storage.write(key: 'user_id', value: userId);
      await _storage.write(key: 'email', value: email);
      await _storage.write(key: 'user_role', value: 'customer');

      print('\n✅ ╔══════════════════════════════════════════════════════╗');
      print('✅ ║         SIGN UP SUCCESS!                             ║');
      print('✅ ╚══════════════════════════════════════════════════════╝\n');

      return AuthResult(
        success: true,
        message: 'Registrasi berhasil. Silakan login.',
        userId: userId,
        role: 'customer',
      );
    } on AuthException catch (e) {
      print('\n❌ ╔══════════════════════════════════════════════════════╗');
      print('❌ ║         SUPABASE AUTH EXCEPTION                      ║');
      print('❌ ╚══════════════════════════════════════════════════════╝');
      print('Message: ${e.message}');
      print('Full: $e');

      return AuthResult(
        success: false,
        message: _getErrorMessage(e.message),
      );
    } catch (e) {
      print('\n❌ ╔══════════════════════════════════════════════════════╗');
      print('❌ ║         UNEXPECTED ERROR                            ║');
      print('❌ ╚══════════════════════════════════════════════════════╝');
      print('Type: ${e.runtimeType}');
      print('Message: $e');

      return AuthResult(
        success: false,
        message: 'Error: ${e.toString()}',
      );
    }
  }

  // ============================================
  // SIGN IN
  // ============================================

  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    try {
      print('\n╔══════════════════════════════════════════════════════╗');
      print('║         SIGN IN ATTEMPT START                         ║');
      print('╚══════════════════════════════════════════════════════╝');

      print('🔵 Email: $email');

      print('\n📱 STEP 1: Supabase Sign In');
      print('🔵 Calling supabase.auth.signInWithPassword...');

      final response = await _supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      if (response.user == null) {
        print('❌ Supabase user is NULL');
        return AuthResult(success: false, message: 'Login gagal: user null');
      }

      final userId = response.user!.id;
      final userMetadata = response.user!.userMetadata;
      final role = userMetadata?['role'] as String? ?? 'customer';
      final status = userMetadata?['status'] as String? ?? 'active';

      print('✅ Supabase sign-in successful');
      print('   UID: $userId');
      print('   Role: $role');
      print('   Status: $status');

      // Check Status
      if (status == 'suspended') {
        await _supabase.auth.signOut();
        return AuthResult(
          success: false,
          message: 'Akun telah dinonaktifkan',
        );
      }

      // Save Session
      print('\n💾 STEP 2: Saving to Secure Storage');
      try {
        await _storage.write(key: 'user_id', value: userId);
        await _storage.write(key: 'email', value: email);
        await _storage.write(key: 'user_role', value: role);
        print('✅ Session saved to secure storage');
      } catch (e) {
        print('❌ Secure storage error: $e');
        rethrow;
      }

      print('\n✅ ╔══════════════════════════════════════════════════════╗');
      print('✅ ║         SIGN IN SUCCESS!                             ║');
      print('✅ ╚══════════════════════════════════════════════════════╝\n');

      return AuthResult(
        success: true,
        message: 'Login berhasil',
        userId: userId,
        role: role,
        user: response.user,
      );
    } on AuthException catch (e) {
      print('\n❌ ╔══════════════════════════════════════════════════════╗');
      print('❌ ║         SUPABASE AUTH EXCEPTION                      ║');
      print('❌ ╚══════════════════════════════════════════════════════╝');
      print('Message: ${e.message}');

      return AuthResult(
        success: false,
        message: _getErrorMessage(e.message),
      );
    } catch (e) {
      print('\n❌ ╔══════════════════════════════════════════════════════╗');
      print('❌ ║         UNEXPECTED ERROR                            ║');
      print('❌ ╚══════════════════════════════════════════════════════╝');
      print('Type: ${e.runtimeType}');
      print('Message: $e');

      return AuthResult(
        success: false,
        message: 'Error: ${e.toString()}',
      );
    }
  }

  // ============================================
  // SIGN OUT
  // ============================================

  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
      await _storage.deleteAll();
      print('✅ Sign out successful');
    } catch (e) {
      print('❌ Sign out error: $e');
      rethrow;
    }
  }

  // ============================================
  // PASSWORD RESET
  // ============================================

  Future<AuthResult> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email.trim());
      return AuthResult(
        success: true,
        message: 'Email reset password telah dikirim ke $email',
      );
    } on AuthException catch (e) {
      return AuthResult(success: false, message: _getErrorMessage(e.message));
    } catch (e) {
      return AuthResult(success: false, message: 'Error: $e');
    }
  }

  // ============================================
  // SESSION MANAGEMENT
  // ============================================

  Future<bool> checkLoginStatus() async {
    try {
      // Cek dari secure storage
      final userId = await _storage.read(key: 'user_id');
      if (userId == null || userId.isEmpty) return false;

      // Cek dari Supabase session
      final session = currentSession;
      return session != null;
    } catch (e) {
      return false;
    }
  }

  Future<String?> getUserId() async {
    // Prioritaskan dari Supabase
    if (currentUser != null) return currentUser!.id;
    // Fallback ke secure storage
    return await _storage.read(key: 'user_id');
  }

  Future<String?> getUserRole() async {
    // Coba dari secure storage dulu
    final role = await _storage.read(key: 'user_role');
    if (role != null) return role;

    // Fallback ke user metadata
    return currentUser?.userMetadata?['role'] as String? ?? 'customer';
  }

  // ============================================
  // UPDATE PROFILE
  // ============================================

  Future<bool> updateProfile({
    required String userId,
    String? name,
    String? phone,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (name != null) data['name'] = name;
      if (phone != null) data['phone'] = phone;

      if (data.isNotEmpty) {
        await _supabase.auth.updateUser(UserAttributes(data: data));
      }

      return true;
    } catch (e) {
      print('❌ Update profile error: $e');
      return false;
    }
  }

  // ============================================
  // HELPER
  // ============================================

  String _getErrorMessage(String message) {
    final lowerMessage = message.toLowerCase();

    if (lowerMessage.contains('invalid login credentials') ||
        lowerMessage.contains('invalid credentials')) {
      return 'Email atau password salah';
    }
    if (lowerMessage.contains('user not found')) {
      return 'Email tidak terdaftar';
    }
    if (lowerMessage.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi';
    }
    if (lowerMessage.contains('password') && lowerMessage.contains('weak')) {
      return 'Password terlalu lemah';
    }
    if (lowerMessage.contains('already registered')) {
      return 'Email sudah terdaftar';
    }
    return message;
  }
}

// ============================================
// AUTH RESULT MODEL
// ============================================

class AuthResult {
  final bool success;
  final String message;
  final String? userId;
  final String? role;
  final User? user;

  AuthResult({
    required this.success,
    required this.message,
    this.userId,
    this.role,
    this.user,
  });
}
