import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../../services/order_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController();
  final OrderService _orderService = OrderService();
  final TextEditingController _manualOrderController = TextEditingController();

  bool _isScanning = true;
  bool _isLoading = false;
  String? _lastScannedCode;

  @override
  void dispose() {
    _scannerController.dispose();
    _manualOrderController.dispose();
    super.dispose();
  }

  Future<void> _processQRCode(String code) async {
    if (!_isScanning) return;
    if (_lastScannedCode == code) return;

    setState(() {
      _isScanning = false;
      _lastScannedCode = code;
    });

    await _processOrder(code);
  }

  Future<void> _processManualOrder() async {
    final orderNumber = _manualOrderController.text.trim();
    if (orderNumber.isEmpty) {
      _showSnackbar('Masukkan nomor pesanan', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    await _processOrder(orderNumber);
    setState(() => _isLoading = false);
    _manualOrderController.clear();
  }

  Future<void> _processOrder(String orderNumber) async {
    try {
      final order = await _orderService.getOrderByNumber(orderNumber);

      if (order == null) {
        _showResultDialog(
          title: 'QR Code Tidak Valid',
          message: 'Pesanan dengan nomor $orderNumber tidak ditemukan',
          isError: true,
        );
        return;
      }

      if (order.orderStatus == 'completed') {
        _showResultDialog(
          title: 'Pesanan Sudah Selesai',
          message: 'Pesanan ${order.orderNumber} sudah selesai diproses',
          isError: true,
        );
        return;
      }

      if (order.orderStatus == 'cancelled') {
        _showResultDialog(
          title: 'Pesanan Dibatalkan',
          message: 'Pesanan ${order.orderNumber} telah dibatalkan',
          isError: true,
        );
        return;
      }

      // Untuk pesanan dengan metode "diantar_kurir"
      if (order.pickupMethod == 'diantar_kurir') {
        if (order.orderStatus != 'processing') {
          _showResultDialog(
            title: 'Tidak Bisa Diproses',
            message:
                'Pesanan ${order.orderNumber} belum siap diambil kurir.\nStatus saat ini: ${order.statusLabel}',
            isError: true,
          );
          return;
        }

        final success =
            await _orderService.updateOrderStatus(order.id, 'delivering');

        if (success) {
          _showResultDialog(
            title: '✓ Berhasil',
            message:
                'Pesanan ${order.orderNumber} telah diserahkan ke kurir.\nStatus: Sedang Diantar',
            isError: false,
            order: order,
          );
        } else {
          _showResultDialog(
            title: 'Gagal',
            message: 'Gagal memproses pesanan',
            isError: true,
          );
        }
        return;
      }

      // Untuk pesanan "ambil_sendiri"
      if (order.pickupMethod == 'ambil_sendiri') {
        if (order.orderStatus != 'pending') {
          _showResultDialog(
            title: 'Tidak Bisa Diproses',
            message:
                'Pesanan ${order.orderNumber} tidak bisa diproses.\nStatus saat ini: ${order.statusLabel}',
            isError: true,
          );
          return;
        }

        final success =
            await _orderService.updateOrderStatus(order.id, 'completed');

        if (success) {
          _showResultDialog(
            title: '✓ Berhasil',
            message: 'Pesanan ${order.orderNumber} telah selesai',
            isError: false,
            order: order,
          );
        } else {
          _showResultDialog(
            title: 'Gagal',
            message: 'Gagal memproses pesanan',
            isError: true,
          );
        }
        return;
      }

      _showResultDialog(
        title: 'Tidak Bisa Diproses',
        message: 'Metode pengambilan tidak dikenali',
        isError: true,
      );
    } catch (e) {
      _showResultDialog(
        title: 'Error',
        message: 'Terjadi kesalahan: $e',
        isError: true,
      );
    }
  }

  void _showResultDialog({
    required String title,
    required String message,
    required bool isError,
    dynamic order,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: isError ? Colors.red : Colors.green,
              size: 28,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(title)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (order != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Order: ${order.orderNumber}'),
                    const SizedBox(height: 4),
                    Text(
                        'Total: ${Formatters.formatCurrency(order.totalAmount)}'),
                    const SizedBox(height: 4),
                    Text('Customer: ${order.receiverName}'),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _resetScanner();
            },
            child: const Text('Scan Lagi'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _resetScanner();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isError ? Colors.red : AppTheme.primaryColor,
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _resetScanner() {
    setState(() {
      _isScanning = true;
      _lastScannedCode = null;
    });
  }

  void _showSnackbar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.black : Colors.black,
      appBar: AppBar(
        title: const Text(''),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: AppTheme.primaryColor,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Scanner Area - Mengambil sisa ruang secara fleksibel
            Expanded(
              flex: 3,
              child: Stack(
                children: [
                  MobileScanner(
                    controller: _scannerController,
                    onDetect: (capture) {
                      final List<Barcode> barcodes = capture.barcodes;
                      for (final barcode in barcodes) {
                        final code = barcode.rawValue;
                        if (code != null && _isScanning) {
                          _processQRCode(code);
                        }
                      }
                    },
                  ),
                  // Scanner Overlay
                  Center(
                    child: Container(
                      width: MediaQuery.of(context).size.width * 0.6,
                      height: MediaQuery.of(context).size.width * 0.6,
                      constraints: const BoxConstraints(
                        minWidth: 200,
                        minHeight: 200,
                        maxWidth: 280,
                        maxHeight: 280,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 2),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryColor.withOpacity(0.5),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Info Text
                  Positioned(
                    bottom: 20,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.qr_code_scanner,
                                color: Colors.white, size: 14),
                            SizedBox(width: 6),
                            Text(
                              'Arahkan QR Code ke kamera',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Divider "ATAU"
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                      child: Divider(
                          color: isDarkMode
                              ? Colors.grey[700]
                              : Colors.grey[300])),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'ATAU',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDarkMode ? Colors.white54 : Colors.grey[500],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Expanded(
                      child: Divider(
                          color: isDarkMode
                              ? Colors.grey[700]
                              : Colors.grey[300])),
                ],
              ),
            ),

            // Manual Input Area - Mengambil sisa ruang secara fleksibel
            Expanded(
              flex: 2,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Masukkan Nomor Pesanan Manual',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _manualOrderController,
                            decoration: InputDecoration(
                              hintText: 'Contoh: ORD-1234567890',
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color: isDarkMode
                                    ? Colors.white54
                                    : Colors.grey[400],
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: isDarkMode
                                      ? Colors.grey[700]!
                                      : Colors.grey[300]!,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: isDarkMode
                                      ? Colors.grey[700]!
                                      : Colors.grey[300]!,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                    color: AppTheme.primaryColor),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                            ),
                            style: TextStyle(
                              fontSize: 13,
                              color: isDarkMode ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _processManualOrder,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white),
                                  ),
                                )
                              : const Text('Proses'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 14,
                          color: isDarkMode ? Colors.white54 : Colors.grey[500],
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Masukkan nomor pesanan dari customer',
                          style: TextStyle(
                            fontSize: 11,
                            color:
                                isDarkMode ? Colors.white54 : Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
