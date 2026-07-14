/// App Constants
class AppConstants {
  // API
  static const Duration apiTimeout = Duration(seconds: 30);

  // Validation
  static const int minPasswordLength = 6;
  static const int minPhoneLength = 10;

  // Storage Keys
  static const String keyFirebaseUid = 'firebase_uid';
  static const String keyUserId = 'user_id';
  static const String keyUserRole = 'user_role';
  static const String keyEmail = 'email';
  static const String keyIdToken = 'id_token';

  // Status
  static const String statusActive = 'active';
  static const String statusInactive = 'inactive';
  static const String statusSuspended = 'suspended';

  // Roles
  static const String roleCustomer = 'customer';
  static const String roleKurir = 'kurir';
  static const String rolePetugas = 'petugas';
  static const String roleAdmin = 'admin';

  // Order Status
  static const String orderStatusPending = 'pending';
  static const String orderStatusProcessing = 'processing';
  static const String orderStatusInDelivery = 'in_delivery';
  static const String orderStatusCompleted = 'completed';
  static const String orderStatusCancelled = 'cancelled';

  // Payment Status
  static const String paymentStatusPending = 'pending';
  static const String paymentStatusPaid = 'paid';
  static const String paymentStatusFailed = 'failed';

  // Pickup Methods
  static const String pickupSelfPickup = 'self_pickup';
  static const String pickupDelivery = 'delivery';

  // Payment Methods
  static const String paymentDigital = 'digital';
  static const String paymentCod = 'cod';
  static const String paymentWalkin = 'walk_in';
}
