import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Builds files from the same completed response displayed in Order Report.
class OrderReportExport {
  OrderReportExport(Map<String, dynamic> data)
    : from = data['from'].toString(),
      to = data['to'].toString(),
      currency = (data['currency'] ?? 'USD').toString(),
      summary = Map<String, dynamic>.from(data['summary'] as Map),
      sales = (data['sales'] as List)
          .map((sale) => Map<String, dynamic>.from(sale as Map))
          .toList();

  final String from;
  final String to;
  final String currency;
  final Map<String, dynamic> summary;
  final List<Map<String, dynamic>> sales;

  String get filename => 'order-report_${from}_$to';

  static String paidAt(dynamic value) {
    final raw = (value ?? '').toString();
    final match = RegExp(r'^(\d{4}-\d{2}-\d{2})T(\d{2}:\d{2})').firstMatch(raw);
    return match == null ? raw : '${match[1]} ${match[2]}';
  }

  double _amount(dynamic value) => double.tryParse('$value') ?? 0;

  static String productNames(Map<String, dynamic> sale) {
    final items = sale['order_items'];
    if (items is! List || items.isEmpty) return '-';
    return items
        .whereType<Map>()
        .map((item) {
          final name = (item['product_name'] ?? '').toString();
          final variant = (item['variant_name'] ?? '').toString();
          final quantity = item['quantity'];
          return '$name${variant.isEmpty ? '' : ' ($variant)'}'
              '${quantity == null ? '' : ' x$quantity'}';
        })
        .join('\n');
  }

  String _money(dynamic value) => NumberFormat.currency(
    locale: 'en_US',
    name: currency,
    symbol:
        const {'USD': r'$', 'EUR': '€', 'GBP': '£'}[currency] ?? '$currency ',
  ).format(_amount(value));

  Future<Uint8List> pdf({PdfPageFormat format = PdfPageFormat.a4}) async {
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansKhmer-Variable.ttf'),
    );
    final document = pw.Document(title: 'Order Report', author: 'Roast & Brew');
    const brown = PdfColor.fromInt(0xFF35180C);
    const cream = PdfColor.fromInt(0xFFFFF0EB);
    document.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        maxPages: 10000,
        theme: pw.ThemeData.withFont(base: font, bold: font),
        header: (_) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: brown)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'ROAST & BREW',
                    style: pw.TextStyle(
                      color: brown,
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Order Report',
                    style: pw.TextStyle(
                      fontSize: 22,
                      color: brown,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
              pw.Text('$from to $to', style: const pw.TextStyle(fontSize: 10)),
            ],
          ),
        ),
        footer: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 12),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Currency: $currency | Shop local time',
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey600,
                ),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ],
          ),
        ),
        build: (_) => [
          pw.SizedBox(height: 10),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            color: cream,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _pdfMetric('Total sales', _money(summary['total_sales'])),
                _pdfMetric('Paid orders', '${summary['paid_order_count']}'),
                _pdfMetric(
                  'Average order value',
                  _money(summary['average_order_value']),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          if (sales.isEmpty)
            pw.Text('No orders in this date range.')
          else
            pw.TableHelper.fromTextArray(
              headers: [
                'Order number',
                'Product name',
                'Paid at (shop time)',
                'Payment',
                'Amount',
              ],
              data: sales
                  .map(
                    (sale) => [
                      '${sale['order_number']}',
                      productNames(sale),
                      paidAt(sale['paid_at']),
                      '${sale['payment_method']}'.replaceAll('_', ' '),
                      _money(sale['amount_paid']),
                    ],
                  )
                  .toList(),
              border: null,
              headerDecoration: const pw.BoxDecoration(color: brown),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 6,
              ),
              oddRowDecoration: const pw.BoxDecoration(
                color: PdfColors.grey100,
              ),
              headerAlignment: pw.Alignment.centerLeft,
              cellAlignments: {4: pw.Alignment.topRight},
              headerAlignments: {4: pw.Alignment.centerRight},
              columnWidths: {
                0: const pw.FlexColumnWidth(1.8),
                1: const pw.FlexColumnWidth(2.5),
                2: const pw.FlexColumnWidth(1.8),
                3: const pw.FlexColumnWidth(1),
                4: const pw.FlexColumnWidth(1.1),
              },
            ),
        ],
      ),
    );
    return document.save();
  }

  pw.Widget _pdfMetric(String label, String value) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        label,
        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
      ),
      pw.SizedBox(height: 6),
      pw.Text(
        value,
        style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
      ),
    ],
  );

  Uint8List excel() {
    final workbook = Excel.createExcel();
    final original = workbook.getDefaultSheet();
    final overview = workbook['Summary'];
    workbook.setDefaultSheet('Summary');
    if (original != null && original != 'Summary') workbook.delete(original);
    overview.appendRow([TextCellValue('Order Report')]);
    overview.appendRow([TextCellValue('From'), TextCellValue(from)]);
    overview.appendRow([TextCellValue('To'), TextCellValue(to)]);
    overview.appendRow([TextCellValue('Currency'), TextCellValue(currency)]);
    overview.appendRow([
      TextCellValue('Total sales'),
      DoubleCellValue(_amount(summary['total_sales'])),
    ]);
    overview.appendRow([
      TextCellValue('Paid orders'),
      IntCellValue(int.tryParse('${summary['paid_order_count']}') ?? 0),
    ]);
    overview.appendRow([
      TextCellValue('Average order value'),
      DoubleCellValue(_amount(summary['average_order_value'])),
    ]);
    overview.setColumnWidth(0, 26);
    overview.setColumnWidth(1, 24);
    for (final row in [4, 6]) {
      overview
          .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          .cellStyle = CellStyle(
        numberFormat: NumFormat.standard_2,
      );
    }

    final orders = workbook['Orders'];
    orders.appendRow([
      TextCellValue('Order number'),
      TextCellValue('Paid at (shop local time)'),
      TextCellValue('Payment method'),
      TextCellValue('Amount'),
    ]);
    for (final sale in sales) {
      orders.appendRow([
        TextCellValue('${sale['order_number']}'),
        TextCellValue(paidAt(sale['paid_at'])),
        TextCellValue('${sale['payment_method']}'.replaceAll('_', ' ')),
        DoubleCellValue(_amount(sale['amount_paid'])),
      ]);
      orders
          .cell(
            CellIndex.indexByColumnRow(
              columnIndex: 3,
              rowIndex: orders.maxRows - 1,
            ),
          )
          .cellStyle = CellStyle(
        numberFormat: NumFormat.standard_2,
      );
    }
    for (var column = 0; column < 4; column++) {
      orders.setColumnWidth(column, column < 2 ? 28 : 22);
      orders
          .cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: 0))
          .cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('FF35180C'),
        fontColorHex: ExcelColor.white,
      );
    }
    return Uint8List.fromList(workbook.encode()!);
  }
}
