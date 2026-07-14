import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/order_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../services/order_service.dart';
import '../../../services/payment_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';

class PaymentScreen extends StatefulWidget {
  final OrderModel order;

  const PaymentScreen({
    super.key,
    required this.order,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final OrderService _orderService = OrderService();
  final PaymentService _paymentService = PaymentService();

  bool _isProcessing = false;
  String _selectedPaymentMethod = 'digital';
  double _currentBalance = 500000;

  late int _packageId;
  late int _quantity;
  late String _pickupMethod;
  late double _deliveryLat;
  late double _deliveryLng;
  late double _distance;
  late double _shippingCost;
  late double _totalAmount;

  @override
  void initState() {
    super.initState();
    _loadOrderData();
    _loadBalance();
    _debugPrintOrderInfo();
  }

  void _loadOrderData() {
    final order = widget.order;

    _packageId = int.tryParse(order.packageId) ?? 0;
    _quantity = order.quantity;
    _pickupMethod = order.pickupMethod;
    _deliveryLat = order.deliveryLat;
    _deliveryLng = order.deliveryLng;
    _distance = order.distance ?? 0;
    _shippingCost = order.shippingCost ?? 0;
    _totalAmount = order.totalAmount;

    print('✅ Order data loaded');
    print('   Delivery Lat: $_deliveryLat');
    print('   Delivery Lng: $_deliveryLng');
  }

  void _debugPrintOrderInfo() {
    print('🔵 PaymentScreen initialized');
    print('   Order ID: ${widget.order.id}');
    print('   Order Number: ${widget.order.orderNumber}');
    print('   Pickup method: ${widget.order.pickupMethod}');
    print('   Delivery lat: ${widget.order.deliveryLat}');
    print('   Delivery lng: ${widget.order.deliveryLng}');
    print('   Distance: ${widget.order.distance} km');
    print('   Total: Rp ${widget.order.totalAmount}');
  }

  Future<void> _loadBalance() async {
    try {
      final authProvider = context.read<AuthProvider>();
      if (authProvider.currentUser != null) {
        final balance = await _paymentService
            .getWalletBalance(authProvider.currentUser!.id);
        setState(() => _currentBalance = balance);
      }
    } catch (e) {
      print('Error loading balance: $e');
    }
  }

  Future<void> _confirmPayment() async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final user = authProvider.currentUser;

      if (user == null) {
        _showError('User data tidak ditemukan');
        setState(() => _isProcessing = false);
        return;
      }

      if (_selectedPaymentMethod == 'digital') {
        if (_currentBalance < _totalAmount) {
          _showError('Saldo tidak cukup');
          setState(() => _isProcessing = false);
          return;
        }
      }

      final order = OrderModel(
        id: widget.order.id,
        orderNumber: widget.order.orderNumber,
        customerId: user.id,
        packageId: _packageId.toString(),
        quantity: _quantity,
        pickupMethod: _pickupMethod,
        receiverName: widget.order.receiverName,
        receiverPhone: widget.order.receiverPhone,
        deliveryAddress: _pickupMethod == 'diantar_kurir'
            ? widget.order.deliveryAddress
            : '',
        deliveryLat: _deliveryLat,
        deliveryLng: _deliveryLng,
        shippingCost: _shippingCost,
        distance: _distance,
        totalAmount: _totalAmount,
        orderStatus: 'pending',
        createdAt: DateTime.now(),
        paymentStatus: _selectedPaymentMethod == 'digital' ? 'paid' : 'pending',
        paymentMethod: _selectedPaymentMethod,
        notes: '',
      );

      print('🔵 Sending order to database...');
      print('   Order ID: ${order.id}');
      print('   Order Number: ${order.orderNumber}');
      print('   Receiver Name: ${order.receiverName}');
      print('   Receiver Phone: ${order.receiverPhone}');

      final result = await _orderService.createOrder(order);

      if (result != null && mounted) {
        if (_selectedPaymentMethod == 'digital') {
          await _paymentService.deductBalance(
            userId: user.id,
            amount: _totalAmount,
          );
          await _loadBalance();
        }

        _showSuccess('✅ Pesanan berhasil dibuat!');

        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          // ✅ Setelah sukses, ke halaman tracking
          Navigator.pushReplacementNamed(context, '/customer_tracking',
              arguments: widget.order.id);
        }
      } else {
        _showError('Gagal membuat pesanan');
      }
    } catch (e) {
      _showError('Error: ${e.toString()}');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('❌ $message'),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ $message'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Widget _buildLocationInfo() {
    if (widget.order.pickupMethod == 'ambil_sendiri') {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(
          children: [
            Icon(Icons.store, color: Colors.green),
            SizedBox(width: 8),
            Text(
              'Ambil Sendiri di Toko',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.blue.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.delivery_dining, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  'Diantar Kurir',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (widget.order.deliveryAddress.isNotEmpty)
              Text('📍 ${widget.order.deliveryAddress}'),
            const SizedBox(height: 4),
            Text('📏 Jarak: ${widget.order.distance.toStringAsFixed(2)} km'),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembayaran'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // ✅ PERBAIKAN: Kembali ke halaman sebelumnya (OrderScreen)
            Navigator.pop(context);
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLocationInfo(),
            const SizedBox(height: 24),
            _buildSection(
              'Ringkasan Pesanan',
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Order Number:'),
                      Text(
                        widget.order.orderNumber,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Package ID:'),
                      Text(
                        _packageId.toString(),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Jumlah:'),
                      Text(
                        '$_quantity pcs',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Subtotal:'),
                      Text(
                        Formatters.formatCurrency(_totalAmount - _shippingCost),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  if (_pickupMethod == 'diantar_kurir') ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Ongkir:'),
                        Text(
                          Formatters.formatCurrency(_shippingCost),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        Formatters.formatCurrency(_totalAmount),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildSection(
              'Metode Pembayaran',
              Column(
                children: [
                  _buildPaymentMethodCard(
                    method: 'digital',
                    icon: Icons.account_balance_wallet,
                    title: 'Dompet Digital',
                    subtitle:
                        'Saldo: ${Formatters.formatCurrency(_currentBalance)}',
                    isSelected: _selectedPaymentMethod == 'digital',
                  ),
                  const SizedBox(height: 12),
                  _buildPaymentMethodCard(
                    method: 'cod',
                    icon: Icons.money,
                    title: 'COD (Cash on Delivery)',
                    subtitle: 'Bayar saat kurir tiba',
                    isSelected: _selectedPaymentMethod == 'cod',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _confirmPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isProcessing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Konfirmasi Pembayaran',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info, color: Colors.blue, size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Pembayaran dapat dilakukan melalui Dompet Digital atau Cash on Delivery',
                      style: TextStyle(fontSize: 12),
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

  Widget _buildPaymentMethodCard({
    required String method,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPaymentMethod = method;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
          color: isSelected ? AppTheme.primaryColor.withOpacity(0.1) : null,
        ),
        child: Row(
          children: [
            Radio<String>(
              value: method,
              groupValue: _selectedPaymentMethod,
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedPaymentMethod = value;
                  });
                }
              },
              activeColor: AppTheme.primaryColor,
            ),
            const SizedBox(width: 8),
            Icon(icon, color: AppTheme.primaryColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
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

  Widget _buildSection(String title, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: child,
        ),
      ],
    );
  }
}
