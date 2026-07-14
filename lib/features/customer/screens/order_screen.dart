import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../../models/order_model.dart';
import '../../../models/package_model.dart';
import '../../../models/address_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/address_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';
import 'payment_screen.dart';
import 'address_list_screen.dart';

class OrderScreen extends StatefulWidget {
  final PackageModel selectedPackage;

  const OrderScreen({
    super.key,
    required this.selectedPackage,
  });

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  // Station location (Manado - Politeknik Negeri Manado)
  static const double STATION_LATITUDE = 1.5184;
  static const double STATION_LONGITUDE = 124.8863;

  // Shipping rates
  static const double SHIPPING_BASE = 10000;
  static const double SHIPPING_PER_KM = 2000;
  static const double FREE_SHIPPING_KM = 10;

  // State
  int _quantity = 1;
  String _pickupMethod = 'ambil_sendiri';

  LatLng? _deliveryLocation;
  AddressModel? _deliveryAddress;

  double _distance = 0;
  double _shippingCost = 0;

  final AddressService _addressService = AddressService();
  List<AddressModel> _savedAddresses = [];
  bool _isLoadingAddresses = false;

  @override
  void initState() {
    super.initState();
    print(
        '🔵 OrderScreen initialized with package: ${widget.selectedPackage.volume}');
    _quantity = _getMinOrder();
    _loadDefaultAddress();
  }

  int _getMinOrder() {
    if (_pickupMethod == 'ambil_sendiri') return 1;
    return widget.selectedPackage.minOrder;
  }

  Future<void> _loadDefaultAddress() async {
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.currentUser;

    if (user != null) {
      setState(() => _isLoadingAddresses = true);
      _savedAddresses = await _addressService.getUserAddresses(user.id);

      if (_savedAddresses.isNotEmpty) {
        final defaultAddress = _savedAddresses.firstWhere(
          (a) => a.isDefault,
          orElse: () => _savedAddresses.first,
        );
        _selectAddress(defaultAddress);
      }
      setState(() => _isLoadingAddresses = false);
    }
  }

  String _formatCurrency(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  double _calculateShippingCost(double distance) {
    if (distance <= FREE_SHIPPING_KM) {
      return SHIPPING_BASE;
    }
    final extraKm = distance - FREE_SHIPPING_KM;
    return SHIPPING_BASE + (SHIPPING_PER_KM * extraKm);
  }

  double _calculateDistance(LatLng from, LatLng to) {
    const double earthRadiusKm = 6371;

    double dLat = _degreesToRadians(to.latitude - from.latitude);
    double dLng = _degreesToRadians(to.longitude - from.longitude);

    double a = (math.sin(dLat / 2) * math.sin(dLat / 2)) +
        (math.cos(_degreesToRadians(from.latitude)) *
            math.cos(_degreesToRadians(to.latitude)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2));

    double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _degreesToRadians(double degrees) {
    return degrees * (math.pi / 180);
  }

  double _getSubtotal() {
    return (widget.selectedPackage.price * _quantity).toDouble();
  }

  double _getTotal() {
    final subtotal = _getSubtotal();
    if (_pickupMethod == 'ambil_sendiri') {
      return subtotal;
    } else {
      return subtotal + _shippingCost;
    }
  }

  void _selectAddress(AddressModel address) {
    setState(() {
      _deliveryAddress = address;
      _deliveryLocation = LatLng(address.latitude, address.longitude);

      final stationLoc = const LatLng(STATION_LATITUDE, STATION_LONGITUDE);
      final distance = _calculateDistance(stationLoc, _deliveryLocation!);
      final shipping = _calculateShippingCost(distance);
      _distance = distance;
      _shippingCost = shipping;
    });
  }

  Future<void> _openAddressList() async {
    final result = await Navigator.push<AddressModel>(
      context,
      MaterialPageRoute(
        builder: (context) => AddressListScreen(
          onAddressSelected: (address) {
            if (address != null) {
              _selectAddress(address);
            }
          },
        ),
      ),
    );

    if (result != null) {
      _selectAddress(result);
    }
  }

  void _proceedToPayment() {
    final minOrder = _getMinOrder();
    if (_quantity < minOrder) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '❌ Minimal order $minOrder untuk ${widget.selectedPackage.name}'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      if (_pickupMethod == 'diantar_kurir') {
        if (_deliveryLocation == null || _deliveryAddress == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content:
                  Text('❌ Silakan pilih alamat pengiriman terlebih dahulu'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
        if (_distance > 50) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  '❌ Jarak terlalu jauh (${_distance.toStringAsFixed(0)} km). Maximum 50km.'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }

      final authProvider = context.read<AuthProvider>();
      final user = authProvider.currentUser;

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final orderNumber = 'ORD-${timestamp.toString().substring(0, 10)}';

      final receiverName = _deliveryAddress?.fullName?.trim() ?? '';
      final receiverPhone = user?.phone ?? '';
      final deliveryAddr = _deliveryAddress?.fullAddress?.trim() ?? '';

      final finalAddress = deliveryAddr.isNotEmpty
          ? deliveryAddr
          : (_deliveryAddress?.street?.trim() ?? '');

      print('🔵 Creating order with receiver data:');
      print('   receiverName:  "$receiverName"');
      print('   receiverPhone: "$receiverPhone" (from auth)');
      print('   deliveryAddr:  "$finalAddress"');

      final order = OrderModel(
        id: 'ORDER-$timestamp',
        orderNumber: orderNumber,
        customerId: user?.id ?? '',
        packageId: widget.selectedPackage.id,
        quantity: _quantity,
        pickupMethod: _pickupMethod,
        receiverName: receiverName,
        receiverPhone: receiverPhone,
        deliveryAddress: finalAddress,
        deliveryLat: _deliveryLocation?.latitude ?? 0.0,
        deliveryLng: _deliveryLocation?.longitude ?? 0.0,
        shippingCost: _pickupMethod == 'ambil_sendiri' ? 0 : _shippingCost,
        distance: _distance,
        totalAmount: _getTotal(),
        orderStatus: 'pending',
        createdAt: DateTime.now(),
        paymentStatus: 'unpaid',
        paymentMethod: '',
        notes: '',
      );

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PaymentScreen(order: order)),
      );
    } catch (e) {
      print('❌ Error in _proceedToPayment: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Terjadi kesalahan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = _getSubtotal();
    final total = _getTotal();
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final minOrder = _getMinOrder();
    final canDeliver = widget.selectedPackage.canDeliver; // ✅ CEK BISA DIANTAR

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesan Air Minum'),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: AppTheme.primaryColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // PAKET YANG DIPILIH
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: isDarkMode ? Colors.grey[800]! : Colors.grey[200]!),
              ),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.water_drop_outlined,
                      color: AppTheme.primaryColor,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.selectedPackage.volume,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDarkMode ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Rp ${_formatCurrency(widget.selectedPackage.price.toDouble())}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: _quantity > minOrder
                              ? () => setState(() => _quantity--)
                              : null,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.remove,
                              size: 18,
                              color: _quantity > minOrder
                                  ? AppTheme.primaryColor
                                  : Colors.grey[400],
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '$_quantity',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: isDarkMode ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => setState(() => _quantity++),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.add,
                              size: 18,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (_pickupMethod == 'diantar_kurir' && minOrder > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 14, color: Colors.orange[700]),
                      const SizedBox(width: 6),
                      Text(
                        '⚠️ Minimal order $minOrder untuk ${widget.selectedPackage.name} (Diantar Kurir)',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.orange[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 24),

            // METODE PENGAMBILAN
            const Text(
              'Metode Pengambilan',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),

            _buildPickupMethodCard(
              method: 'ambil_sendiri',
              title: 'Ambil Sendiri di Toko',
              description: 'Gratis, tanpa biaya pengiriman',
              isSelected: _pickupMethod == 'ambil_sendiri',
            ),
            const SizedBox(height: 8),

            // ✅ HANYA TAMPILKAN DIANTAR KURIR JIKA canDeliver == true
            if (canDeliver) ...[
              _buildPickupMethodCard(
                method: 'diantar_kurir',
                title: 'Diantar Kurir',
                description: 'Kirim ke alamat rumah Anda',
                isSelected: _pickupMethod == 'diantar_kurir',
              ),
            ],

            if (_pickupMethod == 'diantar_kurir') ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color:
                          isDarkMode ? Colors.grey[800]! : Colors.grey[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on,
                            size: 16, color: AppTheme.primaryColor),
                        const SizedBox(width: 6),
                        const Text(
                          'Alamat Pengiriman',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: _openAddressList,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.chevron_right,
                              size: 18,
                              color: isDarkMode
                                  ? Colors.white54
                                  : Colors.grey[400],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_deliveryAddress != null)
                      _buildSelectedAddressCard(isDarkMode)
                    else
                      GestureDetector(
                        onTap: _openAddressList,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            border:
                                Border.all(color: Colors.grey.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.add_location,
                                  color: AppTheme.primaryColor),
                              const SizedBox(width: 10),
                              const Text('Pilih Alamat Pengiriman'),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            const SizedBox(height: 24),

            // RINGKASAN PESANAN
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: isDarkMode ? Colors.grey[800]! : Colors.grey[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ringkasan Pesanan',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildSummaryRow(
                    label: 'Subtotal',
                    value:
                        '${_quantity} x Rp ${_formatCurrency(widget.selectedPackage.price.toDouble())}',
                    amount: 'Rp ${_formatCurrency(subtotal)}',
                  ),
                  if (_pickupMethod == 'diantar_kurir') ...[
                    const SizedBox(height: 8),
                    _buildSummaryRow(
                      label: 'Ongkos Kirim',
                      value: _distance > 0
                          ? '${_distance.toStringAsFixed(1)} km'
                          : '-',
                      amount: _shippingCost > 0
                          ? 'Rp ${_formatCurrency(_shippingCost)}'
                          : 'Belum dihitung',
                    ),
                  ],
                  const Divider(height: 24, thickness: 1),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        'Rp ${_formatCurrency(total)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // TOMBOL LANJUT
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _proceedToPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Lanjut ke Pembayaran',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedAddressCard(bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.green.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.location_on, color: Colors.green, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _deliveryAddress?.fullName ?? '-',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isDarkMode ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _deliveryAddress?.street ?? '-',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDarkMode ? Colors.white54 : Colors.grey[500],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            '${_distance.toStringAsFixed(1)} km',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.green[700],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPickupMethodCard({
    required String method,
    required String title,
    required String description,
    required bool isSelected,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        setState(() {
          _pickupMethod = method;
          if (method == 'ambil_sendiri') {
            _deliveryLocation = null;
            _deliveryAddress = null;
            _distance = 0;
            _shippingCost = 0;
            _quantity = 1;
          } else {
            _quantity = widget.selectedPackage.minOrder;
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryColor
                : (isDarkMode ? Colors.grey[800]! : Colors.grey[200]!),
            width: isSelected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(10),
          color: isSelected
              ? AppTheme.primaryColor.withOpacity(0.05)
              : (isDarkMode ? const Color(0xFF1E1E1E) : Colors.white),
        ),
        child: Row(
          children: [
            Radio<String>(
              value: method,
              groupValue: _pickupMethod,
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _pickupMethod = value;
                    if (value == 'ambil_sendiri') {
                      _deliveryLocation = null;
                      _deliveryAddress = null;
                      _distance = 0;
                      _shippingCost = 0;
                      _quantity = 1;
                    } else {
                      _quantity = widget.selectedPackage.minOrder;
                    }
                  });
                }
              },
              activeColor: AppTheme.primaryColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDarkMode ? Colors.white54 : Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow({
    required String label,
    required String value,
    required String amount,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDarkMode ? Colors.white54 : Colors.grey[600],
            fontSize: 12,
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isDarkMode ? Colors.white54 : Colors.grey[500],
              fontSize: 11,
            ),
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 13,
            color: isDarkMode ? Colors.white : Colors.black87,
          ),
        ),
      ],
    );
  }
}
