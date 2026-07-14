import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:provider/provider.dart';
import '../../../models/order_model.dart';
import '../../../services/order_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/app_loader.dart';
import '../../../providers/auth_provider.dart';

class OrderTrackingScreen extends StatefulWidget {
  final String orderId;

  const OrderTrackingScreen({
    super.key,
    required this.orderId,
  });

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final OrderService _orderService = OrderService();
  late Stream<OrderModel?> _orderStream;
  Position? _kurirPosition;
  bool _isProcessing = false;

  // Koordinat stasiun (Politeknik Negeri Manado)
  static const double STATION_LAT = 1.5184;
  static const double STATION_LNG = 124.8863;

  @override
  void initState() {
    super.initState();
    _orderStream = _orderService.listenOrderDetail(widget.orderId);
  }

  String _fmt(double v) {
    return v.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  Future<void> _showCancelDialog(OrderModel order) async {
    if (_isProcessing) return;

    final isDigital = order.paymentMethod == 'digital';
    final double refundAmount = isDigital ? order.totalAmount : 0.0;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Batalkan Pesanan?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Apakah Anda yakin ingin membatalkan pesanan ini?',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.orange.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.receipt,
                            size: 16, color: Colors.orange),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Order: ${order.orderNumber}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.payments,
                            size: 16, color: Colors.orange),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Metode: ${order.paymentMethod == 'digital' ? 'Dompet Digital' : 'COD'}',
                          ),
                        ),
                      ],
                    ),
                    if (isDigital) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.undo, size: 16, color: Colors.green),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Dana akan dikembalikan ke saldo Anda',
                              style: TextStyle(color: Colors.green),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Tidak')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _cancelOrder(order, isDigital, refundAmount);
    }
  }

  Future<void> _cancelOrder(
      OrderModel order, bool isDigital, double refundAmount) async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('⏳ Memproses pembatalan...'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 2),
      ),
    );

    try {
      final success =
          await _orderService.updateOrderStatus(order.id, 'cancelled');

      if (!success) {
        throw Exception('Gagal mengupdate status pesanan');
      }

      if (isDigital && refundAmount > 0) {
        final user = context.read<AuthProvider>().currentUser;
        if (user != null) {
          final refundSuccess = await _orderService.refundWallet(
            user.id,
            refundAmount,
            orderId: order.id,
          );

          if (refundSuccess) {
            final newBalance = (user.walletBalance ?? 0) + refundAmount;
            await context
                .read<AuthProvider>()
                .updateWalletBalance(user.id, newBalance);
            print('✅ Refund processed: Rp ${_fmt(refundAmount)}');
          } else {
            print('❌ Refund failed or already processed');
          }
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isDigital
                  ? '✅ Pesanan dibatalkan! Dana Rp ${_fmt(refundAmount)} telah dikembalikan ke saldo Anda.'
                  : '✅ Pesanan berhasil dibatalkan!',
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 4),
          ),
        );

        setState(() {});
        _orderStream = _orderService.listenOrderDetail(widget.orderId);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal membatalkan pesanan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _updateCODToPaid(OrderModel order) async {
    if (order.paymentMethod == 'cod' && order.paymentStatus != 'paid') {
      final success = await _orderService.updatePaymentStatus(order.id, 'paid');
      if (success) {
        print(
            '✅ COD payment status updated to paid for order: ${order.orderNumber}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tracking Pesanan'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.primaryColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.primaryColor),
          onPressed: () {
            Navigator.pushNamedAndRemoveUntil(
              context,
              '/customer_main',
              (route) => false,
            );
          },
        ),
      ),
      body: StreamBuilder<OrderModel?>(
        stream: _orderStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoader();
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text('Pesanan tidak ditemukan'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                    ),
                    child: const Text('Kembali'),
                  ),
                ],
              ),
            );
          }

          final order = snapshot.data!;

          if (order.orderStatus == 'completed' &&
              order.paymentMethod == 'cod' &&
              order.paymentStatus != 'paid') {
            _updateCODToPaid(order);
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatusTimeline(order),
                const SizedBox(height: 24),
                _buildOrderDetails(order),
                const SizedBox(height: 24),
                if (order.pickupMethod == 'ambil_sendiri' &&
                    order.orderStatus == 'pending') ...[
                  const Text(
                    'QR Code Pengambilan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Column(
                      children: [
                        QrImageView(
                          data: order.orderNumber,
                          version: QrVersions.auto,
                          size: 180,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Tunjukkan QR Code ini ke petugas',
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                // ❌ LOKASI PENGIRIMAN (MAPS) DIHAPUS
                if (order.pickupMethod == 'diantar_kurir') ...[
                  const Text(
                    'Alamat Pengiriman',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey[200]!),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Lokasi:',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            order.deliveryAddress,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(Icons.location_on,
                                  size: 16, color: Colors.red),
                              const SizedBox(width: 8),
                              Text(
                                'Jarak: ${order.distance.toStringAsFixed(2)} km',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey[200]!),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Informasi Pembayaran',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total Pesanan:'),
                            Text(
                              Formatters.formatCurrency(order.totalAmount),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Metode Bayar:'),
                            Text(
                              order.paymentMethod == 'digital'
                                  ? 'Saldo Digital'
                                  : 'COD',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Status:'),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _getStatusColor(order.orderStatus)
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _getStatusLabel(order.orderStatus),
                                style: TextStyle(
                                  color: _getStatusColor(order.orderStatus),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (order.orderStatus == 'pending') ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _showCancelDialog(order),
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text(
                        'Batalkan Pesanan',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusTimeline(OrderModel order) {
    List<String> statuses;
    Map<String, String> statusLabels;

    if (order.pickupMethod == 'ambil_sendiri') {
      statuses = ['pending', 'completed'];
      statusLabels = {
        'pending': 'Menunggu Konfirmasi',
        'completed': 'Selesai',
      };
    } else {
      statuses = ['pending', 'processing', 'delivering', 'completed'];
      statusLabels = {
        'pending': 'Menunggu Konfirmasi',
        'processing': 'Sedang Diproses',
        'delivering': 'Dalam Perjalanan',
        'completed': 'Selesai',
      };
    }

    final currentIndex = statuses.indexOf(order.orderStatus);
    if (currentIndex == -1) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Status Pesanan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        Column(
          children: List.generate(statuses.length, (index) {
            final statusKey = statuses[index];
            final label = statusLabels[statusKey]!;

            final isCompleted = index < currentIndex;
            final isActive = index == currentIndex;
            final activeColor = _getStatusColor(statusKey);

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isCompleted
                          ? AppTheme.primaryColor
                          : (isActive ? activeColor : Colors.grey[200]),
                    ),
                    child: Center(
                      child: isCompleted
                          ? const Icon(Icons.check,
                              color: Colors.white, size: 20)
                          : Text(
                              (index + 1).toString(),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color:
                                    isActive ? Colors.white : Colors.grey[500],
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontWeight:
                                isActive ? FontWeight.w600 : FontWeight.w400,
                            fontSize: isActive ? 16 : 14,
                            color: isCompleted
                                ? AppTheme.primaryColor
                                : (isActive ? activeColor : Colors.black87),
                          ),
                        ),
                        if (isActive && order.pickupMethod == 'ambil_sendiri')
                          const Text(
                            'Tunjukkan QR Code ke petugas',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        if (isActive &&
                            order.pickupMethod == 'diantar_kurir' &&
                            statusKey == 'delivering')
                          const Text(
                            'Kurir sedang dalam perjalanan',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        if (isActive &&
                            order.pickupMethod == 'diantar_kurir' &&
                            statusKey == 'processing')
                          const Text(
                            'Kurir sedang menuju stasiun',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        if (isActive &&
                            order.pickupMethod == 'diantar_kurir' &&
                            statusKey == 'pending')
                          const Text(
                            'Menunggu kurir menerima pesanan',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildOrderDetails(OrderModel order) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detail Pesanan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Nomor Pesanan:'),
                Text(
                  order.orderNumber,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Tanggal:'),
                Text(Formatters.formatDate(order.createdAt)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Metode Pengambilan:'),
                Text(
                  order.pickupMethod == 'ambil_sendiri'
                      ? 'Ambil Sendiri'
                      : 'Diantar Kurir',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Menunggu Konfirmasi';
      case 'processing':
        return 'Sedang Diproses';
      case 'delivering':
        return 'Dalam Perjalanan';
      case 'completed':
        return 'Selesai';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'delivering':
        return Colors.purple;
      case 'completed':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}
