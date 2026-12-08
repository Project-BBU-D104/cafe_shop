import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/utils/order_report_export.dart';
import 'package:frontend/utils/order_report_file_saver.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _TemporaryDownloads extends PathProviderPlatform {
  _TemporaryDownloads(this.path);
  final String path;

  @override
  Future<String?> getDownloadsPath() async => path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('file_saver');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory temporary;
  late PathProviderPlatform previousPaths;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp(
      'order-report-export-test-',
    );
    previousPaths = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _TemporaryDownloads(temporary.path);
    // Reproduce a running desktop build without the newly added native plugin.
    messenger.setMockMethodCallHandler(channel, null);
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    PathProviderPlatform.instance = previousPaths;
    await temporary.delete(recursive: true);
  });

  final report = OrderReportExport({
    'from': '2026-12-08',
    'to': '2026-12-08',
    'currency': 'USD',
    'summary': {
      'total_sales': '21.50',
      'paid_order_count': 1,
      'average_order_value': '21.50',
    },
    'sales': [
      {
        'order_number': 'O-20261208-001',
        'paid_at': '2026-12-08T16:47:00+07:00',
        'payment_method': 'cash',
        'amount_paid': '21.50',
      },
    ],
  });

  test(
    'missing save-dialog plugin still writes a real valid PDF to Downloads',
    () async {
      final bytes = await report.pdf();
      final path = await saveOrderReportFile(
        name: report.filename,
        bytes: bytes,
        pdf: true,
      );
      expect(path, startsWith(temporary.path));
      expect(path, endsWith('.pdf'));
      final saved = await File(path!).readAsBytes();
      expect(saved, bytes);
      expect(String.fromCharCodes(saved.take(5)), '%PDF-');
    },
  );

  test(
    'missing save-dialog plugin writes readable Excel without overwriting prior exports',
    () async {
      final bytes = report.excel();
      final first = await saveOrderReportFile(
        name: report.filename,
        bytes: bytes,
        pdf: false,
      );
      final second = await saveOrderReportFile(
        name: report.filename,
        bytes: bytes,
        pdf: false,
      );
      expect(first, isNot(second));
      expect(first, endsWith('.xlsx'));
      final workbook = Excel.decodeBytes(await File(first!).readAsBytes());
      expect(
        workbook['Orders'].rows[9][0]!.value,
        TextCellValue('O-20261208-001'),
      );
      expect(workbook['Orders'].rows[9][3]!.value, DoubleCellValue(21.5));
    },
  );

  test(
    'Windows bypasses the native save dialog for both export formats',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      messenger.setMockMethodCallHandler(channel, (_) async {
        fail('Windows must not invoke the crashing native save dialog');
      });
      for (final pdf in [true, false]) {
        final bytes = pdf ? await report.pdf() : report.excel();
        final path = await saveOrderReportFile(
          name: report.filename,
          bytes: bytes,
          pdf: pdf,
        );
        expect(path, startsWith(temporary.path));
        expect(await File(path!).readAsBytes(), bytes);
      }
    },
  );

  test(
    'cancelling the native save dialog does not create a fallback file',
    () async {
      messenger.setMockMethodCallHandler(channel, (_) async => null);
      final path = await saveOrderReportFile(
        name: report.filename,
        bytes: Uint8List.fromList([1]),
        pdf: true,
      );
      expect(path, isNull);
      expect(await temporary.list().toList(), isEmpty);
    },
    skip: !Platform.isWindows,
  );

  test(
    'native write errors are propagated rather than silently saved somewhere else',
    () async {
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: 'FILE_WRITE_ERROR'),
      );
      await expectLater(
        saveOrderReportFile(
          name: report.filename,
          bytes: Uint8List.fromList([1]),
          pdf: true,
        ),
        throwsA(isA<PlatformException>()),
      );
      expect(await temporary.list().toList(), isEmpty);
    },
    skip: !Platform.isWindows,
  );
}
