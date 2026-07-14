import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class UserService {
  final _supabase = Supabase.instance.client;

  // ✅ FIXED: Get user by auth_uid OR id (robust)
  Future<UserModel?> getUserByAuthUid(String uid) async {
    try {
      print('🔵 Getting user by Auth UID: $uid');

      // ✅ STEP 1: Try by auth_uid
      final response1 = await _supabase
          .from('users')
          .select()
          .eq('auth_uid', uid)
          .maybeSingle();

      if (response1 != null) {
        print('✅ User found by auth_uid');
        print('   Name: ${response1['name']}');
        print('   Role: ${response1['role']}');
        return UserModel.fromJson(response1);
      }

      // ✅ STEP 2: Fallback - try by id
      print('🔄 Trying by id...');
      final response2 =
          await _supabase.from('users').select().eq('id', uid).maybeSingle();

      if (response2 != null) {
        print('✅ User found by id');
        print('   Name: ${response2['name']}');
        print('   Role: ${response2['role']}');
        return UserModel.fromJson(response2);
      }

      print('❌ User not found for UID: $uid');
      return null;
    } catch (e) {
      print('❌ Error getting user: $e');
      return null;
    }
  }

  // ✅ Get user by ID
  Future<UserModel?> getUserById(String userId) async {
    try {
      final response =
          await _supabase.from('users').select().eq('id', userId).maybeSingle();

      if (response == null) return null;
      return UserModel.fromJson(response);
    } catch (e) {
      print('❌ Error getting user by ID: $e');
      return null;
    }
  }

  // ✅ Get user by email
  Future<UserModel?> getUserByEmail(String email) async {
    try {
      final response = await _supabase
          .from('users')
          .select()
          .eq('email', email)
          .maybeSingle();

      if (response == null) return null;
      return UserModel.fromJson(response);
    } catch (e) {
      print('❌ Error getting user by email: $e');
      return null;
    }
  }

  // ✅ Get all users (admin only)
  Future<List<UserModel>> getAllUsers() async {
    try {
      final response = await _supabase
          .from('users')
          .select()
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => UserModel.fromJson(json))
          .toList();
    } catch (e) {
      print('❌ Error getting all users: $e');
      return [];
    }
  }

  // ✅ Get users by role
  Future<List<UserModel>> getUsersByRole(String role) async {
    try {
      final response =
          await _supabase.from('users').select().eq('role', role).order('name');

      return (response as List)
          .map((json) => UserModel.fromJson(json))
          .toList();
    } catch (e) {
      print('❌ Error getting users by role: $e');
      return [];
    }
  }

  // ✅ Create user
  Future<UserModel?> createUser({
    required String id,
    required String authUid,
    required String email,
    required String name,
    required String phone,
    required String role,
    required String status,
  }) async {
    try {
      print('🔵 Creating user: $email (role: $role)');

      final data = {
        'id': id,
        'auth_uid': authUid,
        'email': email,
        'name': name,
        'phone': phone,
        'role': role,
        'status': status,
        'wallet_balance': 0,
        'created_at': DateTime.now().toIso8601String(),
      };

      final response =
          await _supabase.from('users').insert(data).select().single();

      print('✅ User created: $name');
      return UserModel.fromJson(response);
    } catch (e) {
      print('❌ Error creating user: $e');
      return null;
    }
  }

  // ✅ Update profile
  Future<bool> updateUserProfile({
    required String userId,
    String? name,
    String? phone,
  }) async {
    try {
      final Map<String, dynamic> updates = {};
      if (name != null) updates['name'] = name;
      if (phone != null) updates['phone'] = phone;

      if (updates.isEmpty) return true;

      await _supabase.from('users').update(updates).eq('id', userId);

      print('✅ Profile updated for: $userId');
      return true;
    } catch (e) {
      print('❌ Error updating profile: $e');
      return false;
    }
  }

  // ✅ Update wallet balance
  Future<bool> updateWalletBalance(String userId, double newBalance) async {
    try {
      await _supabase
          .from('users')
          .update({'wallet_balance': newBalance}).eq('id', userId);

      print('✅ Wallet updated: Rp $newBalance');
      return true;
    } catch (e) {
      print('❌ Error updating wallet: $e');
      return false;
    }
  }

  // ✅ Update user status (admin only)
  Future<bool> updateUserStatus(String userId, String status) async {
    try {
      await _supabase.from('users').update({'status': status}).eq('id', userId);

      print('✅ Status updated: $status');
      return true;
    } catch (e) {
      print('❌ Error updating status: $e');
      return false;
    }
  }

  // ============================================
  // ✅ TAMBAHAN METHOD UNTUK DELETE USER
  // ============================================

  // ✅ DELETE user from public.users (histori pesanan tetap ada karena ON DELETE SET NULL)
  // ✅ DELETE user from public.users (with debug)
  Future<bool> deleteUser(String userId, String email) async {
    try {
      print('🔵 ========== DELETE USER DEBUG ==========');
      print('🔵 userId: $userId');
      print('🔵 email: $email');
      print('🔵 =======================================');

      // Cek dulu apakah user ada
      final checkUser = await _supabase
          .from('users')
          .select('id, email')
          .eq('id', userId)
          .maybeSingle();

      if (checkUser == null) {
        print('❌ User not found with ID: $userId');
        return false;
      }

      print('✅ User found: ${checkUser['email']}');

      // Hapus dari public.users
      await _supabase.from('users').delete().eq('id', userId);

      print('✅ User deleted from public.users');
      return true;
    } catch (e) {
      print('❌ Error deleting user: $e');
      return false;
    }
  }
}
