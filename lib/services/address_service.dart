import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/address_model.dart';

class AddressService {
  final _supabase = Supabase.instance.client;

  /// Get all addresses for a user
  Future<List<AddressModel>> getUserAddresses(String userId) async {
    try {
      final response = await _supabase
          .from('addresses')
          .select()
          .eq('user_id', userId)
          .order('is_default', ascending: false)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => AddressModel.fromJson(json))
          .toList();
    } catch (e) {
      print('❌ Error getting addresses: $e');
      return [];
    }
  }

  /// Get default address for a user
  Future<AddressModel?> getDefaultAddress(String userId) async {
    try {
      final response = await _supabase
          .from('addresses')
          .select()
          .eq('user_id', userId)
          .eq('is_default', true)
          .maybeSingle();

      if (response == null) return null;
      return AddressModel.fromJson(response);
    } catch (e) {
      print('❌ Error getting default address: $e');
      return null;
    }
  }

  /// Save address to database
  Future<AddressModel?> saveAddress(AddressModel address) async {
    try {
      // If this is the first address or set as default, update others
      if (address.isDefault) {
        await _supabase
            .from('addresses')
            .update({'is_default': false}).eq('user_id', address.userId);
      }

      final response =
          await _supabase.from('addresses').insert(address.toJson()).select();

      if (response.isEmpty) return null;
      return AddressModel.fromJson(response.first);
    } catch (e) {
      print('❌ Error saving address: $e');
      return null;
    }
  }

  /// Update existing address
  Future<AddressModel?> updateAddress(AddressModel address) async {
    try {
      if (address.isDefault) {
        await _supabase
            .from('addresses')
            .update({'is_default': false}).eq('user_id', address.userId);
      }

      final response = await _supabase
          .from('addresses')
          .update(address.toJson())
          .eq('id', address.id)
          .select();

      if (response.isEmpty) return null;
      return AddressModel.fromJson(response.first);
    } catch (e) {
      print('❌ Error updating address: $e');
      return null;
    }
  }

  /// Delete address
  Future<bool> deleteAddress(String addressId) async {
    try {
      await _supabase.from('addresses').delete().eq('id', addressId);
      return true;
    } catch (e) {
      print('❌ Error deleting address: $e');
      return false;
    }
  }

  /// Set address as default
  Future<bool> setDefaultAddress(String userId, String addressId) async {
    try {
      // Remove default from all addresses
      await _supabase
          .from('addresses')
          .update({'is_default': false}).eq('user_id', userId);

      // Set new default
      await _supabase
          .from('addresses')
          .update({'is_default': true}).eq('id', addressId);

      return true;
    } catch (e) {
      print('❌ Error setting default address: $e');
      return false;
    }
  }
}
