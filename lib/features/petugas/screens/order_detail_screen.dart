import 'package:flutter/material.dart';
import '../../../models/order_model.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';

class OrderDetailScreen extends StatelessWidget {
  final OrderModel order;

  const OrderDetailScreen({super.key, required this.order});

  /// Ekstrak uang bayar dari notes (format: "Bayar: Rp X.XXX")
  String _getPaidAmount() {
    final notes = order.notes;
    if (notes.contains('Bayar:')) {
      final match = RegExp(r'Bayar:\s*Rp\s*([\d.]+)').firstMatch(notes);
      if (match != null) {
        return 'Rp ${match.group(1)}';
      }
    }
    return '-';
  }

  /// Ekstrak kembalian dari notes (format: "Kembali: Rp X.XXX")
  String _getChangeAmount() {
    final notes = order.notes;
    if (notes.contains('Kembali:')) {
      final match = RegExp(r'Kembali:\s*Rp\s*([\d.]+)').firstMatch(notes);
      if (match != null) {
        return 'Rp ${match.group(1)}';
      }
    }
    return '-';
  }

  /// Cek apakah pesanan manual
  bool _isManualOrder() {
    return order.notes.contains('[MANUAL]');
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pesanan'),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: AppTheme.primaryColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Card
            _buildStatusCard(isDarkMode),
            const SizedBox(height: 16),

            // Order Info Card
            _buildOrderInfoCard(isDarkMode),
            const SizedBox(height: 16),

            // Customer Info Card
            _buildCustomerInfoCard(isDarkMode),
            const SizedBox(height: 16),

            // Payment Info Card (dengan uang bayar & kembalian untuk manual)
            _buildPaymentInfoCard(isDarkMode),
            const SizedBox(height: 16),

            // Items Card (khusus manual: tampilkan keterangan)
            _buildItemsCard(isDarkMode),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(bool isDarkMode) {
    String statusLabel;
    Color statusColor;
    IconData statusIcon;

    switch (order.orderStatus) {
      case 'pending':
        statusLabel = 'Menunggu Konfirmasi';
        statusColor = Colors.orange;
        statusIcon = Icons.pending_outlined;
        break;
      case 'processing':
        statusLabel = 'Sedang Diproses';
        statusColor = Colors.blue;
        statusIcon = Icons.sync_outlined;
        break;
      case 'delivering':
        statusLabel = 'Dalam Perjalanan';
        statusColor = Colors.purple;
        statusIcon = Icons.delivery_dining_outlined;
        break;
      case 'completed':
        statusLabel = 'Selesai';
        statusColor = Colors.green;
        statusIcon = Icons.check_circle_outlined;
        break;
      case 'cancelled':
        statusLabel = 'Dibatalkan';
        statusColor = Colors.red;
        statusIcon = Icons.cancel_outlined;
        break;
      default:
        statusLabel = order.orderStatus;
        statusColor = Colors.grey;
        statusIcon = Icons.receipt_outlined;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(statusIcon, color: statusColor, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Status Pesanan',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 4),
                Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderInfoCard(bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informasi Pesanan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          _infoRow('Nomor Pesanan', order.orderNumber, isDarkMode),
          const SizedBox(height: 8),
          _infoRow(
              'Tanggal', Formatters.formatDate(order.createdAt), isDarkMode),
          const SizedBox(height: 8),
          _infoRow(
              'Metode Pengambilan',
              order.pickupMethod == 'ambil_sendiri'
                  ? 'Ambil Sendiri'
                  : 'Diantar Kurir',
              isDarkMode),
          if (order.pickupMethod == 'diantar_kurir') ...[
            const SizedBox(height: 8),
            _infoRow('Alamat Pengiriman', order.deliveryAddress, isDarkMode),
            const SizedBox(height: 8),
            _infoRow(
                'Jarak', '${order.distance.toStringAsFixed(2)} km', isDarkMode),
          ],
        ],
      ),
    );
  }

  Widget _buildCustomerInfoCard(bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informasi Customer',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          _infoRow('Nama Penerima', order.receiverName, isDarkMode),
          const SizedBox(height: 8),
          _infoRow('Nomor Telepon', order.receiverPhone, isDarkMode),
        ],
      ),
    );
  }

  Widget _buildPaymentInfoCard(bool isDarkMode) {
    final isManual = _isManualOrder();
    final paidAmount = _getPaidAmount();
    final changeAmount = _getChangeAmount();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informasi Pembayaran',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          _infoRow('Total', Formatters.formatCurrency(order.totalAmount),
              isDarkMode),
          const SizedBox(height: 8),
          _infoRow(
              'Status Bayar',
              order.paymentStatus == 'paid' ? 'Lunas' : 'Belum Dibayar',
              isDarkMode),
          const SizedBox(height: 8),
          _infoRow(
              'Metode Bayar',
              order.paymentMethod == 'tunai'
                  ? 'Tunai'
                  : (order.paymentMethod.isEmpty ? '-' : order.paymentMethod),
              isDarkMode),

          // ✅ Untuk pesanan manual, tampilkan uang bayar dan kembalian
          if (isManual && order.paymentMethod == 'tunai') ...[
            const SizedBox(height: 8),
            _infoRow('Uang Dibayar', paidAmount, isDarkMode),
            const SizedBox(height: 8),
            _infoRow('Kembalian', changeAmount, isDarkMode, highlight: true),
          ],
        ],
      ),
    );
  }

  Widget _buildItemsCard(bool isDarkMode) {
    final isManual = _isManualOrder();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Item Pesanan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          if (isManual) ...[
            // ✅ Untuk pesanan manual: tampilkan keterangan saja (tanpa overflow)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.orange.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Icon(Icons.storefront, color: Colors.orange, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pesanan Manual',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.orange,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Pesanan langsung di stasiun',
                          style: TextStyle(
                            fontSize: 12,
                            color:
                                isDarkMode ? Colors.white70 : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // ✅ Untuk pesanan dari aplikasi: tampilkan item dengan layout fleksibel
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    'Item',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: isDarkMode ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ),
                SizedBox(
                  width: 60,
                  child: Text(
                    'Qty',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: isDarkMode ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ),
                SizedBox(
                  width: 90,
                  child: Text(
                    'Harga',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: isDarkMode ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Item yang dipesan
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    'Paket Air',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(
                  width: 60,
                  child: Text(
                    'x${order.quantity}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
                SizedBox(
                  width: 90,
                  child: Text(
                    Formatters.formatCurrency(order.totalAmount),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text(
                  'Total',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 90,
                  child: Text(
                    Formatters.formatCurrency(order.totalAmount),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, bool isDarkMode,
      {bool highlight = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isDarkMode ? Colors.white54 : Colors.grey[600],
            ),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: highlight ? FontWeight.bold : FontWeight.w500,
              color: highlight
                  ? (isDarkMode ? Colors.greenAccent : Colors.green)
                  : (isDarkMode ? Colors.white : Colors.black87),
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
