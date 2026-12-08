import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/locator.dart';
import 'package:frontend/screen/report/sale_report/sales_report_screen.dart';
import 'package:frontend/services/main_service/sales_report_service.dart';
import 'package:frontend/services/storage_service.dart';
import 'package:get/get.dart';

class _FakeStorageService implements IStorageService {
  String role = 'manager';

  @override
  Map<String, dynamic> get lastUserLoginRead => {
    'user': {'role': role},
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Records every fetch and lets the test complete requests in any order.
class _FakeSalesReportService implements SalesReportService {
  final List<(String?, String?)> calls = [];
  final List<Completer<Map<String, dynamic>>> _pending = [];

  @override
  Future<Map<String, dynamic>> fetchTopProducts() {
    throw UnsupportedError('The sales report screen only fetches full reports.');
  }

  @override
  Future<Map<String, dynamic>> fetch({String? from, String? to}) {
    calls.add((from, to));
    final completer = Completer<Map<String, dynamic>>();
    _pending.add(completer);
    return completer.future;
  }

  void complete(int index, Map<String, dynamic> data) =>
      _pending[index].complete(data);

  void fail(int index) =>
      _pending[index].completeError(Exception('network down'));
}

final _storageFake = _FakeStorageService();

Map<String, dynamic> _report({
  String total = '2.50',
  int count = 1,
  String average = '2.50',
  int quantity = 1,
  String subtotal = '2.50',
  List<Map<String, dynamic>>? sales,
}) => {
  'from': '2026-11-29',
  'to': '2026-11-29',
  'currency': 'USD',
  'summary': {
    'total_sales': total,
    'paid_order_count': count,
    'average_order_value': average,
  },
  'best_sellers': [
    {
      'product_name': 'Latte',
      'variant_name': 'Hot',
      'quantity': quantity,
      'item_subtotal': subtotal,
    },
  ],
  'sales':
      sales ??
      [
        {
          'order_number': 'BB-EXAMPLE',
          'paid_at': '2026-11-29T09:00:00+07:00',
          'payment_method': 'cash',
          'amount_paid': '2.50',
        },
      ],
};

Map<String, dynamic> _emptyReport() => {
  'from': '2026-11-29',
  'to': '2026-11-29',
  'currency': 'USD',
  'summary': {
    'total_sales': '0.00',
    'paid_order_count': 0,
    'average_order_value': '0.00',
  },
  'best_sellers': [],
  'sales': [],
};

void _phoneWidth(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Future<void> _open(WidgetTester tester, _FakeSalesReportService fake) async {
  await tester.pumpWidget(
    GetMaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SalesReportScreen(service: fake),
                ),
              ),
              child: const Text('open report'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open report'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  setUpAll(() {
    // ApiService reads API_URL from dotenv at construction time.
    dotenv.testLoad(fileInput: 'API_URL=http://127.0.0.1:8000/api/v1');

    if (!locator.isRegistered<IStorageService>()) {
      locator.registerSingleton<IStorageService>(_storageFake);
    }
  });

  setUp(() => _storageFake.role = 'manager');

  tearDown(() {
    Get.reset();
  });

  testWidgets('today shows a checkout and reopening fetches again', (
    tester,
  ) async {
    _phoneWidth(tester);
    final fake = _FakeSalesReportService();

    await _open(tester, fake);
    expect(fake.calls, [(null, null)]);

    fake.complete(0, _report());
    await tester.pumpAndSettle();

    expect(find.text('BB-EXAMPLE'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Best Sellers'), findsNothing);
    expect(find.text(r'$2.50'), findsNWidgets(3));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(CupertinoIcons.back));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open report'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(fake.calls.length, 2);
    expect(fake.calls.last, (null, null));

    fake.complete(
      1,
      _report(
        total: '5.00',
        count: 2,
        quantity: 2,
        subtotal: '5.00',
        sales: [
          {
            'order_number': 'BB-SECOND',
            'paid_at': '2026-11-29T10:00:00+07:00',
            'payment_method': 'cash',
            'amount_paid': '2.50',
          },
          {
            'order_number': 'BB-EXAMPLE',
            'paid_at': '2026-11-29T09:00:00+07:00',
            'payment_method': 'cash',
            'amount_paid': '2.50',
          },
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('BB-SECOND'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Best Sellers'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom dates and Today select the correct response', (
    tester,
  ) async {
    _phoneWidth(tester);
    final fake = _FakeSalesReportService();

    await _open(tester, fake);
    fake.complete(0, _report());
    await tester.pumpAndSettle();

    // Custom anchors to the shop dates the report returned.
    await tester.tap(find.text('Custom range'));
    await tester.pump();
    expect(fake.calls.last, ('2026-11-29', '2026-11-29'));
    fake.complete(1, _report());
    await tester.pumpAndSettle();

    // Cancelling the picker leaves the filter and call count unchanged.
    final callsBefore = fake.calls.length;
    await tester.tap(find.textContaining('From:'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(fake.calls.length, callsBefore);

    // Pick Nov 27-29; both requests stay pending for the race below.
    await tester.tap(find.textContaining('From:'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('27'));
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.textContaining('To:'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('29'));
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(fake.calls.last, ('2026-11-27', '2026-11-29'));

    // Switch to Today before the custom requests finish, then complete
    // Today first and the stale custom requests afterwards.
    await tester.tap(find.text('Today'));
    await tester.pump(const Duration(milliseconds: 350));
    fake.complete(4, _report());
    await tester.pumpAndSettle();

    final stale = _report(
      sales: [
        {
          'order_number': 'BB-OLD',
          'paid_at': '2026-11-27T09:00:00+07:00',
          'payment_method': 'cash',
          'amount_paid': '2.50',
        },
      ],
    );
    fake.complete(2, stale);
    fake.complete(3, stale);
    await tester.pumpAndSettle();

    expect(find.text('BB-OLD'), findsNothing);
    expect(find.text('BB-EXAMPLE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty and failed reports have distinct states', (tester) async {
    _phoneWidth(tester);
    final fake = _FakeSalesReportService();

    await _open(tester, fake);
    expect(find.text('No sales in this range'), findsNothing);

    fake.complete(0, _emptyReport());
    await tester.pumpAndSettle();
    expect(find.text('No sales in this range'), findsOneWidget);

    // Pull-to-refresh works even though the empty list is short.
    await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(fake.calls.length, 2);

    fake.fail(1);
    await tester.pumpAndSettle();
    expect(find.text('Could not load the sales report'), findsOneWidget);
    expect(find.text('No sales in this range'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(fake.calls.length, 3);

    fake.complete(2, _report());
    await tester.pumpAndSettle();
    expect(find.text('BB-EXAMPLE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PDF export asks for A4 orientation and can be cancelled', (
    tester,
  ) async {
    _phoneWidth(tester);
    final fake = _FakeSalesReportService();
    await _open(tester, fake);
    expect(find.text('Export PDF'), findsNothing);
    fake.complete(0, _report());
    await tester.pumpAndSettle();

    expect(find.text('Export PDF'), findsNothing);
    await tester.tap(find.byIcon(Icons.print_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Export Excel'), findsOneWidget);
    expect(find.text('Print preview'), findsOneWidget);
    await tester.tap(find.text('Export PDF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Paper size: A4'), findsOneWidget);
    expect(find.text('Portrait'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<bool>));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Landscape').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'missing printing plugin gives restart guidance without opening a broken preview',
    (tester) async {
      const channel = MethodChannel('net.nfet.printing');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (_) async => <String, dynamic>{},
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      _phoneWidth(tester);
      final fake = _FakeSalesReportService();
      await _open(tester, fake);
      fake.complete(0, _report());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.print_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Print preview'));
      await tester.pumpAndSettle();
      expect(
        find.text('Please fully restart the app to enable print preview.'),
        findsOneWidget,
      );
      expect(find.text('Order Report'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('cashier sees a management access message', (tester) async {
    _phoneWidth(tester);
    _storageFake.role = 'cashier';
    final fake = _FakeSalesReportService();

    await _open(tester, fake);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Sales reports are available to owners, admins and managers only.',
      ),
      findsOneWidget,
    );
    expect(fake.calls, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
