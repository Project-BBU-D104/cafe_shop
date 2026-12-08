import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/utils/order_report_export.dart';
import 'package:pdf/pdf.dart';

Map<String, dynamic> reportData({int rows = 1}) => {
  'from': '2026-12-01',
  'to': '2026-12-08',
  'currency': 'USD',
  'summary': {
    'total_sales': '21.50',
    'paid_order_count': rows,
    'average_order_value': '5.38',
  },
  'sales': List.generate(
    rows,
    (index) => {
      'order_number': 'O-20261208-${(index + 1).toString().padLeft(3, '0')}',
      'order_id': index + 1,
      'paid_at': '2026-12-08T16:47:00+07:00',
      'payment_method': 'cash',
      'amount_paid': '9.75',
      'order_items': [
        {'product_name': 'Latte', 'variant_name': 'Hot', 'quantity': 2},
        {
          'product_name': 'Butter Croissant',
          'variant_name': 'Regular',
          'quantity': 1,
        },
      ],
    },
  ),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PDF embeds a Unicode font for Khmer product names', () async {
    final data = reportData();
    ((data['sales'] as List).first['order_items'] as List)
            .first['product_name'] =
        'កាហ្វេ';
    final bytes = await OrderReportExport(data).pdf();
    expect(latin1.decode(bytes), contains('/FontFile2'));
  });
  test(
    'PDF product column includes every ordered product, variant and quantity',
    () {
      final sale =
          (reportData()['sales'] as List).first as Map<String, dynamic>;
      expect(
        OrderReportExport.productNames(sale),
        'Latte (Hot) x2\nButter Croissant (Regular) x1',
      );
      expect(
        OrderReportExport.productNames({
          'order_items': [
            {'product_name': 'Espresso', 'quantity': 1},
          ],
        }),
        'Espresso x1',
      );
      expect(OrderReportExport.productNames({}), '-');
      expect(OrderReportExport.productNames({'order_items': []}), '-');
    },
  );
  test(
    'Excel preserves report range, summary, numeric amounts and shop wall time',
    () {
      final export = OrderReportExport(reportData());
      final workbook = Excel.decodeBytes(export.excel());
      expect(workbook.tables.keys, equals(['Orders']));
      expect(workbook.getDefaultSheet(), 'Orders');
      final summary = workbook['Orders'].rows;
      expect(summary[0][0]!.value, TextCellValue('ROAST & BREW'));
      expect(summary[1][0]!.value, TextCellValue('Order Report'));
      expect(
        summary[2][0]!.value,
        TextCellValue('Period: 2026-12-01 to 2026-12-08'),
      );
      expect(summary[4][1]!.value, DoubleCellValue(21.50));
      expect(summary[5][1]!.value, IntCellValue(1));
      final orders = workbook['Orders'].rows.skip(8).toList();
      expect(orders[0][3]!.value, TextCellValue('Amount'));
      expect(orders[1][0]!.value, TextCellValue('O-20261208-001'));
      expect(orders[1][1]!.value, TextCellValue('2026-12-08 16:47'));
      expect(orders[1][3]!.value, DoubleCellValue(9.75));
      expect(
        orders[1][4]!.value,
        TextCellValue('Latte (Hot) x2\nButter Croissant (Regular) x1'),
      );
      expect(orders[1][5]!.value, IntCellValue(3));
      expect(workbook['Orders'].maxColumns, 6);
      expect(
        orders[0].map((cell) => cell?.value),
        isNot(contains(TextCellValue('Order ID'))),
      );
      expect(orders[1][3]!.cellStyle!.numberFormat.formatCode, r'"$"#,##0.00');
      expect(export.filename, 'order-report_2026-12-01_2026-12-08');
    },
  );

  test('PDF uses selected A4 orientation and paginates long reports', () async {
    final export = OrderReportExport(reportData(rows: 120));
    for (final format in [PdfPageFormat.a4, PdfPageFormat.a4.landscape]) {
      final bytes = await export.pdf(format: format);
      final text = latin1.decode(bytes);
      expect(text.startsWith('%PDF-'), isTrue);
      final boxes = RegExp(
        r'/MediaBox\s*\[\s*0\s+0\s+([\d.]+)\s+([\d.]+)\s*\]',
      ).allMatches(text);
      expect(boxes, isNotEmpty);
      for (final box in boxes) {
        expect(double.parse(box[1]!), closeTo(format.width, 0.1));
        expect(double.parse(box[2]!), closeTo(format.height, 0.1));
      }
      expect(
        RegExp(r'/Type\s*/Page\b').allMatches(text).length,
        greaterThan(1),
      );
    }
  });

  test('empty reports still generate valid PDF and Excel files', () async {
    final export = OrderReportExport(reportData(rows: 0));
    expect((await export.pdf()).isNotEmpty, isTrue);
    final workbook = Excel.decodeBytes(export.excel());
    expect(workbook['Orders'].maxRows, 9);
  });
}
