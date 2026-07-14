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

  // ✅ GETTERS
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _currentUser != null;
  bool get isAuthenticated => _authService.isAuthenticated;

  AuthProvider() {
    _initializeAuthListener();
  }

  // ✅ Initialize auth listener with Supabase
  void _initializeAuthListener() {
    try {
      _authSubscription = _authService.authStateChanges.listen(
        (authState) async {
          print('🔵 Auth state changed: ${authState.event}');

          if (authState.event == AuthChangeEvent.signedIn) {
            // User logged in
            print('✅ User signed in');
            await _loadUserData();
          } else if (authState.event == AuthChangeEvent.signedOut) {
            // User logged out
            print('👋 User signed out');
            _currentUser = null;
            notifyListeners();
          } else if (authState.event == AuthChangeEvent.tokenRefreshed) {
            // Token refreshed - no action needed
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

  // ✅ Load user data from Supabase
  Future<void> _loadUserData() async {
    try {
      final userId = _authService.userId;
      print('🔵 Loading user data for UID: $userId');

      if (userId == null) {
        _currentUser = null;
        notifyListeners();
        return;
      }

      final userModel = await _userService.getUserByFirebaseUid(userId);
      _currentUser = userModel;
      print('✅ User data loaded: ${_currentUser?.name}');
      notifyListeners();
    } catch (e) {
      print('❌ Error loading user data: $e');
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  // ✅ Check login status
  Future<bool> checkLoginStatus() async {
    try {
      _isLoading = true;
      notifyListeners();

      final isLoggedIn = await _authService.checkLoginStatus();
      if (isLoggedIn) {
        await _loadUserData();
      }

      _isLoading = false;
      notifyListeners();
      return isLoggedIn;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Error: $e';
      notifyListeners();
      return false;
    }
  }

  // ✅ Get user role
  Future<String?> getUserRole() async {
    return await _authService.getUserRole();
  }

  // ✅ Login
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
        await _loadUserData();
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

  // ✅ Register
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

      final result = await _authService.signUp(
        name: name,
        email: email,
        phone: phone,
        password: password,
        confirmPassword: confirmPassword,
      );

      _isLoading = false;
      if (result.success) {
        _errorMessage = null;
        print('✅ Register successful');
      } else {
        _errorMessage = result.message;
        print('❌ Register failed: ${result.message}');
      }
      notifyListeners();
      return result.success;
    } catch (e) {
      _errorMessage = 'Error: $e';
      _isLoading = false;
      notifyListeners();
      print('❌ Register error: $e');
      return false;
    }
  }

  // ✅ Reset password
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

  // ✅ Logout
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

  // ✅ Update profile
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

  // ✅ Update wallet balance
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

  // ✅ Clear error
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
