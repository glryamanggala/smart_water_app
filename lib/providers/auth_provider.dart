import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  late StreamSubscription<AuthState> _authSubscription;

  // GETTERS
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _currentUser != null;
  bool get isAuthenticated => _authService.isAuthenticated;

  AuthProvider() {
    _initializeAuthListener();
  }

  // Initialize auth listener with Supabase
  void _initializeAuthListener() {
    try {
      _authSubscription = _authService.authStateChanges.listen(
        (authState) async {
          print('🔵 Auth state changed: ${authState.event}');

          if (authState.event == AuthChangeEvent.signedIn) {
            print('✅ User signed in');
            await _loadUserData();
          } else if (authState.event == AuthChangeEvent.signedOut) {
            print('👋 User signed out');
            _currentUser = null;
            notifyListeners();
          } else if (authState.event == AuthChangeEvent.tokenRefreshed) {
            print('🔄 Token refreshed');
          }
        },
        onError: (error) {
          print('❌ Auth listener error: $error');
          _errorMessage = error.toString();
          notifyListeners();
        },
      );

      // ✅ Load user data saat app start
      _loadUserData();
    } catch (e) {
      print('❌ Error initializing auth listener: $e');
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  // ✅ TAMBAHKAN METHOD INI (public)
  Future<void> loadCurrentUser() async {
    await _loadUserData();
  }

  // ✅ Load user data (TANPA AUTO-CREATE)
  Future<void> _loadUserData() async {
    try {
      _isLoading = true;
      notifyListeners();

      final userId = _authService.userId;
      print('🔵 Loading user data for Auth UID: $userId');

      if (userId == null) {
        _currentUser = null;
        _isLoading = false;
        notifyListeners();
        return;
      }

      final userModel = await _userService.getUserByAuthUid(userId);

      if (userModel == null) {
        print('⚠️ User not found in users table');
        _currentUser = null;
        // ✅ Logout otomatis jika user tidak ditemukan
        await _authService.signOut();
        _isLoading = false;
        notifyListeners();
        return;
      }

      _currentUser = userModel;
      print(
          '✅ User data loaded: ${_currentUser?.name} (Role: ${_currentUser?.role})');

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      print('❌ Error loading user data: $e');
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // ✅ PERBAIKI checkLoginStatus
  Future<bool> checkLoginStatus() async {
    try {
      _isLoading = true;
      notifyListeners();

      final isLoggedIn = await _authService.checkLoginStatus();
      print('🔵 checkLoginStatus: isLoggedIn = $isLoggedIn');

      if (isLoggedIn) {
        await _loadUserData();
        print('✅ User loaded: ${_currentUser?.name}');
      } else {
        _currentUser = null;
      }

      _isLoading = false;
      notifyListeners();
      return isLoggedIn;
    } catch (e) {
      print('❌ checkLoginStatus error: $e');
      _isLoading = false;
      _errorMessage = 'Error: $e';
      notifyListeners();
      return false;
    }
  }

  // Get user role
  Future<String?> getUserRole() async {
    return await _authService.getUserRole();
  }

  // Login
  Future<bool> login(String email, String password) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      print('🔵 Login attempt for: $email');

      final result = await _authService.signIn(
        email: email,
        password: password,
      );

      if (result.success && result.user != null) {
        // ✅ Tunggu loadUserData selesai
        await _loadUserData();

        // Cek status user setelah load
        if (_currentUser == null) {
          print('❌ User not found after login');
          await _authService.signOut();
          _errorMessage = 'Akun tidak ditemukan. Silakan registrasi ulang.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        if (_currentUser?.status != 'active') {
          print('❌ Akun tidak aktif. Status: ${_currentUser?.status}');
          await _authService.signOut();
          _errorMessage = 'Akun Anda telah dinonaktifkan. Hubungi admin.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        _isLoading = false;
        notifyListeners();
        print('✅ Login successful');
        return true;
      } else {
        _errorMessage = result.message;
        _isLoading = false;
        notifyListeners();
        print('❌ Login failed: ${result.message}');
        return false;
      }
    } catch (e) {
      _errorMessage = 'Error: $e';
      _isLoading = false;
      notifyListeners();
      print('❌ Login error: $e');
      return false;
    }
  }

  // Register (Customer only)
  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      print('🔵 Register attempt for: $email');

      // 1. Register ke Supabase Auth
      final result = await _authService.signUp(
        name: name,
        email: email,
        phone: phone,
        password: password,
        confirmPassword: confirmPassword,
      );

      if (!result.success || result.user == null) {
        _errorMessage = result.message;
        _isLoading = false;
        notifyListeners();
        print('❌ Register failed: ${result.message}');
        return false;
      }

      final uid = result.userId!;
      print('✅ Auth registered: $uid');

      // 2. Buat user di tabel users
      final newUser = await _userService.createUser(
        id: uid,
        authUid: uid,
        email: email,
        name: name,
        phone: phone,
        role: 'customer',
        status: 'active',
      );

      if (newUser == null) {
        print('❌ Failed to create user in database');
        _errorMessage = 'Gagal menyimpan data user';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      print('✅ User created in database: ${newUser.name}');

      // ✅ Logout dari auth setelah register (biar user login manual)
      await _authService.signOut();

      // ✅ Clear current user
      _currentUser = null;

      _isLoading = false;
      notifyListeners();

      print('✅ Register successful, please login');
      return true;
    } catch (e) {
      _errorMessage = 'Error: $e';
      _isLoading = false;
      notifyListeners();
      print('❌ Register error: $e');
      return false;
    }
  }

  // Sign Up untuk Admin membuat akun
  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String role,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      print('🔵 SignUp attempt for: $email with role: $role');

      final result = await _authService.signUp(
        name: name,
        email: email,
        phone: phone,
        password: password,
        confirmPassword: password,
      );

      if (!result.success || result.user == null) {
        _errorMessage = result.message;
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final uid = result.userId!;

      final newUser = await _userService.createUser(
        id: uid,
        authUid: uid,
        email: email,
        name: name,
        phone: phone,
        role: role,
        status: 'active',
      );

      if (newUser == null) {
        _errorMessage = 'Gagal menyimpan data user ke database';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _currentUser = newUser;
      _isLoading = false;
      notifyListeners();

      print('✅ SignUp successful for role: $role');
      return true;
    } catch (e) {
      _errorMessage = 'Error: $e';
      _isLoading = false;
      notifyListeners();
      print('❌ SignUp error: $e');
      return false;
    }
  }

  // ============================================
  // ✅ TAMBAH: ADMIN RESET PASSWORD
  // ============================================
  Future<bool> adminResetPassword({
    required String userId,
    required String newPassword,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      print('🔵 Admin reset password for user: $userId');

      final success = await _authService.resetPasswordByAdmin(
        userId: userId,
        newPassword: newPassword,
      );

      _isLoading = false;
      notifyListeners();

      if (success) {
        print('✅ Password reset successful by admin');
      } else {
        print('❌ Password reset failed');
        _errorMessage = 'Gagal merubah password';
      }

      return success;
    } catch (e) {
      _errorMessage = 'Error: $e';
      _isLoading = false;
      notifyListeners();
      print('❌ Admin reset password error: $e');
      return false;
    }
  }

  // Reset password (customer sendiri)
  Future<bool> resetPassword(String email) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final result = await _authService.resetPassword(email);

      _isLoading = false;
      if (result.success) {
        _errorMessage = null;
      } else {
        _errorMessage = result.message;
      }
      notifyListeners();
      return result.success;
    } catch (e) {
      _errorMessage = 'Error: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      _isLoading = true;
      notifyListeners();

      await _authService.signOut();
      _currentUser = null;
      _errorMessage = null;

      _isLoading = false;
      notifyListeners();
      print('✅ Logout successful');
    } catch (e) {
      _errorMessage = 'Error: $e';
      _isLoading = false;
      notifyListeners();
      print('❌ Logout error: $e');
    }
  }

  // Update profile
  Future<bool> updateProfile({
    required String userId,
    String? name,
    String? phone,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final result = await _userService.updateUserProfile(
        userId: userId,
        name: name,
        phone: phone,
      );

      if (result) {
        await _loadUserData();
      }

      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Update wallet balance
  Future<bool> updateWalletBalance(String userId, double newBalance) async {
    try {
      _isLoading = true;
      notifyListeners();

      final result = await _userService.updateWalletBalance(userId, newBalance);

      if (result) {
        await _loadUserData();
      }

      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Clear error
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }
}
