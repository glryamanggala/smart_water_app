import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/order_model.dart';

class PdfService {
  // Format currency manual (tanpa intl)
  static String _formatCurrency(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  // Format tanggal manual (tanpa intl)
  static String _formatDate(DateTime date) {
    final months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  static Future<void> generateFinancialReport({
    required List<OrderModel> orders,
    required DateTime startDate,
    required DateTime endDate,
    required double totalRevenue,
    required int totalOrders,
    required int totalCustomers,
    List<Map<String, dynamic>>? packageReport,
    List<Map<String, dynamic>>? methodReport,
  }) async {
    final pdf = pw.Document();

    // Header
    final header = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Laporan Keuangan Smart Water System',
          style: pw.TextStyle(
            fontSize: 20,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'Periode: ${_formatDate(startDate)} - ${_formatDate(endDate)}',
          style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
        ),
        pw.Text(
          'Tanggal Cetak: ${_formatDate(DateTime.now())}',
          style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
        ),
        pw.SizedBox(height: 16),
        pw.Divider(),
      ],
    );

    // Summary Card
    final summary = pw.Container(
      padding: pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Total Pendapatan',
                style: pw.TextStyle(fontSize: 14, color: PdfColors.grey700),
              ),
              pw.Text(
                'Rp ${_formatCurrency(totalRevenue)}',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.green,
                ),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Total Transaksi',
                style: pw.TextStyle(fontSize: 14, color: PdfColors.grey700),
              ),
              pw.Text(
                '$totalOrders',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue,
                ),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Total Customer',
                style: pw.TextStyle(fontSize: 14, color: PdfColors.grey700),
              ),
              pw.Text(
                '$totalCustomers',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    // Laporan Per Paket
    final packageSection = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(height: 20),
        pw.Text(
          'Laporan Penjualan Per Paket',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        pw.Container(
          padding: pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey200,
            borderRadius: pw.BorderRadius.circular(4),
          ),
          child: pw.Row(
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Text('Paket',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text('Terjual',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.center),
              ),
              pw.Expanded(
                flex: 3,
                child: pw.Text('Pendapatan',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right),
              ),
            ],
          ),
        ),
        ...?packageReport?.map((item) {
          return pw.Container(
            padding: pw.EdgeInsets.all(6),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(item['name'] as String),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text('${item['total_quantity']} pcs',
                      textAlign: pw.TextAlign.center),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Rp ${_formatCurrency(item['total_revenue'] as double)}',
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );

    // Laporan Per Metode
    final methodSection = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(height: 20),
        pw.Text(
          'Laporan Per Metode Pembayaran',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        pw.Container(
          padding: pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey200,
            borderRadius: pw.BorderRadius.circular(4),
          ),
          child: pw.Row(
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Text('Metode',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text('Transaksi',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.center),
              ),
              pw.Expanded(
                flex: 3,
                child: pw.Text('Pendapatan',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right),
              ),
            ],
          ),
        ),
        ...?methodReport?.map((item) {
          return pw.Container(
            padding: pw.EdgeInsets.all(6),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(item['name'] as String),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text('${item['total_orders']} transaksi',
                      textAlign: pw.TextAlign.center),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Rp ${_formatCurrency(item['total_revenue'] as double)}',
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );

    // Table Header untuk detail transaksi
    final tableHeader = pw.Container(
      padding: pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.blue,
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              'Tanggal',
              style: pw.TextStyle(
                  color: PdfColors.white, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              'No. Order',
              style: pw.TextStyle(
                  color: PdfColors.white, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              'Customer',
              style: pw.TextStyle(
                  color: PdfColors.white, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Expanded(
            flex: 1,
            child: pw.Text(
              'Paket',
              style: pw.TextStyle(
                  color: PdfColors.white, fontWeight: pw.FontWeight.bold),
              textAlign: pw.TextAlign.center,
            ),
          ),
          pw.Expanded(
            flex: 1,
            child: pw.Text(
              'Total',
              style: pw.TextStyle(
                  color: PdfColors.white, fontWeight: pw.FontWeight.bold),
              textAlign: pw.TextAlign.right,
            ),
          ),
        ],
      ),
    );

    // Table Rows
    final tableRows = <pw.Widget>[];
    for (var i = 0; i < orders.length && i < 50; i++) {
      final order = orders[i];
      final isEven = i % 2 == 0;

      tableRows.add(
        pw.Container(
          padding: pw.EdgeInsets.all(8),
          color: isEven ? PdfColors.grey100 : PdfColors.white,
          child: pw.Row(
            children: [
              pw.Expanded(
                flex: 2,
                child: pw.Text(_formatDate(order.createdAt)),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(order.orderNumber),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                    order.receiverName.isNotEmpty ? order.receiverName : '-'),
              ),
              pw.Expanded(
                flex: 1,
                child: pw.Text(
                  '${order.quantity} pcs',
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.Expanded(
                flex: 1,
                child: pw.Text(
                  'Rp ${_formatCurrency(order.totalAmount)}',
                  textAlign: pw.TextAlign.right,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Footer
    final footer = pw.Column(
      children: [
        pw.SizedBox(height: 24),
        pw.Divider(),
        pw.SizedBox(height: 8),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Dicetak oleh: Administrator',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
            ),
            pw.Text(
              'Smart Water System © ${DateTime.now().year}',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
            ),
          ],
        ),
      ],
    );

    // Add page
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(20),
        build: (pw.Context context) {
          return [
            header,
            pw.SizedBox(height: 20),
            summary,
            pw.SizedBox(height: 20),
            pw.Text(
              'Detail Transaksi',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 10),
            tableHeader,
            ...tableRows,
            pw.SizedBox(height: 16),
            pw.Container(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                'Total: Rp ${_formatCurrency(totalRevenue)}',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            packageSection,
            methodSection,
            footer,
          ];
        },
      ),
    );

    // Print / Save PDF
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename:
          'laporan_keuangan_${_formatDate(startDate)}_${_formatDate(endDate)}.pdf',
    );
  }
}
