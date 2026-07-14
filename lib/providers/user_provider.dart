import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/user_service.dart';

class UserProvider extends ChangeNotifier {
  final UserService _userService = UserService();

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadUser(String userId) async {
    try {
      _isLoading = true;
      notifyListeners();

      _currentUser = await _userService.getUserById(userId);
      print(
          '✅ UserProvider loaded user: ${_currentUser?.name} (Role: ${_currentUser?.role})');
    } catch (e) {
      _error = e.toString();
      print('❌ UserProvider error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateUserProfile({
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

      if (result && _currentUser != null) {
        _currentUser = _currentUser!.copyWith(
          name: name,
          phone: phone,
        );
      }

      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateWalletBalance(String userId, double newBalance) async {
    try {
      _isLoading = true;
      notifyListeners();

      final result = await _userService.updateWalletBalance(userId, newBalance);

      if (result && _currentUser != null) {
        _currentUser = _currentUser!.copyWith(
          walletBalance: newBalance,
        );
      }

      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
