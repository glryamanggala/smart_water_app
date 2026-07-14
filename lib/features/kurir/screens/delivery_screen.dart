import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../models/order_model.dart';
import '../../../services/order_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/package_helper.dart';

class DeliveryScreen extends StatefulWidget {
  final OrderModel order;
  const DeliveryScreen({super.key, required this.order});

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen>
    with TickerProviderStateMixin {
  final _orderService = OrderService();
  late OrderModel _order;
  StreamSubscription? _realtimeSub;
  bool _isUpdating = false;

  late AnimationController _pulseCtrl;
  late AnimationController _slideCtrl;
  late Animation<double> _pulseAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    _setupAnimations();
    _startRealtime();
  }

  void _setupAnimations() {
    _pulseCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);
    _slideCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _pulseAnim = Tween<double>(begin: 0.97, end: 1.03)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut));
    _slideCtrl.forward();
  }

  void _startRealtime() {
    _realtimeSub = _orderService.listenOrderDetail(_order.id).listen((updated) {
      if (!mounted || updated == null) return;
      setState(() => _order = updated);
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _slideCtrl.dispose();
    _realtimeSub?.cancel();
    super.dispose();
  }

  String get _receiverName =>
      _order.receiverName.isNotEmpty ? _order.receiverName : '-';
  String get _receiverPhone =>
      _order.receiverPhone.isNotEmpty ? _order.receiverPhone : '-';
  String get _deliveryAddr =>
      _order.deliveryAddress.isNotEmpty ? _order.deliveryAddress : '-';
  String get _packageDisplay =>
      PackageHelper.getDisplay(_order.packageId, _order.quantity);

  String _fmt(double val) {
    return val.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  Future<void> _completeDelivery() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Selesaikan Pengiriman?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.07),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _dialogInfo('Pesanan', _order.orderNumber),
                  const SizedBox(height: 6),
                  _dialogInfo('Penerima', _receiverName),
                  const SizedBox(height: 6),
                  _dialogInfo(
                      'Komisi', 'Rp ${_fmt(_order.shippingCost * 0.8)}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Konfirmasi bahwa pesanan sudah diterima pelanggan.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    setState(() => _isUpdating = true);
    final ok = await _orderService.kurirCompleteDelivery(_order.id);
    setState(() => _isUpdating = false);
    if (ok && mounted) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('🎉 Pengiriman selesai! Komisi ditambahkan.'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ));
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) Navigator.pop(context, true);
    }
  }

  Widget _dialogInfo(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
            width: 65,
            child: Text('$label:',
                style: TextStyle(color: Colors.grey[600], fontSize: 12))),
        Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 13))),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final isProcessing = _order.orderStatus == 'processing';
    final isDelivering = _order.orderStatus == 'delivering';
    final isCompleted = _order.orderStatus == 'completed';

    return Scaffold(
      backgroundColor:
          isDarkMode ? const Color(0xFF121212) : const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Detail Pengiriman'),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: AppTheme.primaryColor,
        elevation: 0,
      ),
      body: SlideTransition(
        position: _slideAnim,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildStatusStepper(isDarkMode),
              const SizedBox(height: 16),

              // QR Code hanya muncul saat status processing
              if (isProcessing) _buildQRCard(isDarkMode),
              if (isProcessing) const SizedBox(height: 16),

              _buildDeliveryInfoCard(isDarkMode),
              const SizedBox(height: 16),
              _buildEarningsCard(isDarkMode),
              const SizedBox(height: 24),

              // Tombol aksi sesuai status
              if (isDelivering) _buildCompleteDeliveryButton(isDarkMode),
              if (isCompleted) _buildCompletedCard(isDarkMode),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusStepper(bool isDarkMode) {
    final steps = [
      {'label': 'Diterima', 'icon': Icons.check_circle_outline},
      {'label': 'Di Stasiun', 'icon': Icons.store_outlined},
      {'label': 'Selesai', 'icon': Icons.home_outlined},
    ];
    final statusOrder = ['processing', 'delivering', 'completed'];
    final curIdx = statusOrder.indexOf(_order.orderStatus);
    if (curIdx == -1) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            final done = i ~/ 2 < curIdx;
            return Expanded(
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  color: done
                      ? AppTheme.primaryColor
                      : (isDarkMode ? Colors.grey[800] : Colors.grey[200]),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }
          final idx = i ~/ 2;
          final step = steps[idx];
          final done = idx <= curIdx;
          final isCur = idx == curIdx;
          return Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: isCur ? 44 : 36,
                height: isCur ? 44 : 36,
                decoration: BoxDecoration(
                  color: done
                      ? AppTheme.primaryColor
                      : (isDarkMode ? Colors.grey[800] : Colors.grey[200]),
                  shape: BoxShape.circle,
                  boxShadow: isCur
                      ? [
                          BoxShadow(
                              color: AppTheme.primaryColor.withOpacity(0.35),
                              blurRadius: 10,
                              spreadRadius: 2)
                        ]
                      : null,
                ),
                child: Icon(step['icon'] as IconData,
                    color: done
                        ? Colors.white
                        : (isDarkMode ? Colors.white54 : Colors.grey[400]),
                    size: isCur ? 22 : 18),
              ),
              const SizedBox(height: 5),
              Text(step['label'] as String,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isCur ? FontWeight.bold : FontWeight.normal,
                    color: done
                        ? AppTheme.primaryColor
                        : (isDarkMode ? Colors.white54 : Colors.grey[400]),
                  )),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildQRCard(bool isDarkMode) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF1565C0), const Color(0xFF1E88E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('PESANAN AKTIF',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w600)),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(_order.statusLabel,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          ScaleTransition(
            scale: _pulseAnim,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                _order.orderNumber,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.qr_code_2, size: 16, color: Colors.blue[700]),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Tunjukkan ke Petugas untuk Dipindai',
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.blue[700],
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                QrImageView(
                  data: _order.orderNumber,
                  version: QrVersions.auto,
                  size: 180,
                  eyeStyle: QrEyeStyle(
                      eyeShape: QrEyeShape.square, color: Colors.blue[800]),
                  dataModuleStyle: QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Colors.black87),
                  backgroundColor: Colors.white,
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    _order.orderNumber,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[700],
                        letterSpacing: 1.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: _order.orderNumber));
              HapticFeedback.lightImpact();
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: const Text('Nomor pesanan disalin!'),
                duration: const Duration(seconds: 1),
                behavior: SnackBarBehavior.floating,
              ));
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 18),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white.withOpacity(0.3)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.copy, color: Colors.white, size: 15),
                  SizedBox(width: 6),
                  Text('Salin Nomor',
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryInfoCard(bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on, color: AppTheme.primaryColor, size: 20),
              const SizedBox(width: 8),
              const Text('Info Pengiriman',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
          const Divider(height: 20),
          _infoRow(Icons.person_outline, 'Penerima', _receiverName, isDarkMode),
          const SizedBox(height: 10),
          _infoRow(Icons.phone_outlined, 'Telepon', _receiverPhone, isDarkMode),
          const SizedBox(height: 10),
          _infoRow(Icons.home_outlined, 'Alamat', _deliveryAddr, isDarkMode),
          const SizedBox(height: 10),
          _infoRow(Icons.straighten, 'Jarak',
              '${_order.distance.toStringAsFixed(2)} km', isDarkMode),
          const SizedBox(height: 10),
          _infoRow(Icons.shopping_bag_outlined, 'Paket', _packageDisplay,
              isDarkMode),
        ],
      ),
    );
  }

  Widget _buildEarningsCard(bool isDarkMode) {
    final commission = _order.shippingCost * 0.8;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.payments, color: Colors.green, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Komisi Anda (80%)',
                    style: TextStyle(color: Colors.green, fontSize: 12)),
                Text('Rp ${_fmt(commission)}',
                    style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 22)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('Ongkir: Rp ${_fmt(_order.shippingCost)}',
                  style: TextStyle(
                      fontSize: 11,
                      color: isDarkMode ? Colors.white54 : Colors.grey[600])),
              Text('Total: Rp ${_fmt(_order.totalAmount)}',
                  style: TextStyle(
                      fontSize: 11,
                      color: isDarkMode ? Colors.white54 : Colors.grey[600])),
            ],
          ),
        ],
      ),
    );
  }

  // ✅ Tombol "SELESAI DIANTAR" (tanpa tombol "SAMPAI DI STASIUN")
  Widget _buildCompleteDeliveryButton(bool isDarkMode) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.purple.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.purple.withOpacity(0.25)),
          ),
          child: Row(
            children: [
              Icon(Icons.delivery_dining, color: Colors.purple, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Antar pesanan ke alamat penerima, klik Selesai setelah diterima.',
                  style: TextStyle(fontSize: 12, color: Colors.purple),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isUpdating ? null : _completeDelivery,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green[700],
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(
              _isUpdating ? 'Memproses...' : 'SELESAI DIANTAR',
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 1),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompletedCard(bool isDarkMode) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.withOpacity(0.3)),
      ),
      child: const Column(
        children: [
          Icon(Icons.check_circle, color: Colors.green, size: 52),
          SizedBox(height: 10),
          Text('Pengiriman Selesai! 🎉',
              style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 18)),
          SizedBox(height: 4),
          Text('Komisi telah ditambahkan ke akun Anda',
              style: TextStyle(color: Colors.green, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, bool isDarkMode) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon,
            size: 16, color: isDarkMode ? Colors.white54 : Colors.grey[500]),
        const SizedBox(width: 8),
        Text('$label: ',
            style: TextStyle(
                color: isDarkMode ? Colors.white54 : Colors.grey[500],
                fontSize: 13)),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDarkMode ? Colors.white : Colors.black87),
            maxLines: 3,
          ),
        ),
      ],
    );
  }
}
