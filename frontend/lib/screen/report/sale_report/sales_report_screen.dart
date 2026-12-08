import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:frontend/global.dart';
import 'package:frontend/services/main_service/sales_report_service.dart';
import 'package:frontend/widget/custom_app_bar.dart';
import 'package:frontend/utils/order_report_export.dart';
import 'package:frontend/utils/order_report_file_saver.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

class SalesReportScreen extends StatefulWidget {
  SalesReportScreen({super.key, SalesReportService? service})
    : _service = service ?? SalesReportService();

  final SalesReportService _service;

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  final dateFormat = DateFormat('dd MMM yyyy');
  final queryFormat = DateFormat('yyyy-MM-dd');

  bool _custom = false;
  bool _exporting = false;
  DateTime? _from;
  DateTime? _to;
  Map<String, dynamic>? _lastData;
  Future<Map<String, dynamic>>? _request;

  /// Same rule as GET /reports/sales (role:owner,admin,manager).
  bool get _canView {
    final user = storage.lastUserLoginRead['user'];
    final String role = user is Map ? (user['role'] ?? '').toString() : '';

    return const ['owner', 'admin', 'manager'].contains(role);
  }

  @override
  void initState() {
    super.initState();
    if (_canView) _startFetch();
  }

  void _startFetch({String? from, String? to}) {
    final future = widget._service.fetch(from: from, to: to);
    setState(() {
      _request = future;
      _lastData = null;
    });
    future
        .then((data) {
          // A stale response must not replace the selected range's data.
          if (!mounted || _request != future) return;
          setState(() => _lastData = data);
        })
        .catchError((_) {});
  }

  Future<void> _refresh() async {
    _startFetch(
      from: _custom ? queryFormat.format(_from!) : null,
      to: _custom ? queryFormat.format(_to!) : null,
    );
    try {
      await _request;
    } catch (_) {
      // FutureBuilder renders the error; the indicator only needs to stop.
    }
  }

  void _selectToday() {
    setState(() => _custom = false);
    _startFetch();
  }

  void _selectCustom() {
    // Anchor the pickers to the shop dates the report returned, not the device clock.
    _from ??=
        DateTime.tryParse((_lastData?['from'] ?? '').toString()) ??
        DateTime.now();
    _to ??=
        DateTime.tryParse((_lastData?['to'] ?? '').toString()) ??
        DateTime.now();
    setState(() => _custom = true);
    _startFetch(from: queryFormat.format(_from!), to: queryFormat.format(_to!));
  }

  Future<void> _chooseDate(bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? _from : _to) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (picked == null) return;

    setState(() {
      if (isStart) {
        _from = picked;
        if (_to == null || _to!.isBefore(picked)) _to = picked;
      } else {
        _to = picked;
        if (_from == null || _from!.isAfter(picked)) _from = picked;
      }
    });
    _startFetch(from: queryFormat.format(_from!), to: queryFormat.format(_to!));
  }

  /// Keep the shop-local wall time the API supplied, whatever the device zone.
  String wallTime(String iso) {
    final parts = iso.split('T');
    return parts.length == 2 ? '${parts[0]} ${parts[1].substring(0, 5)}' : iso;
  }

  Widget sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget dateButton({
    required String label,
    required DateTime date,
    required VoidCallback onPressed,
    required IconData icon,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(
        '$label: ${dateFormat.format(date)}',
        overflow: TextOverflow.ellipsis,
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }

  Widget buildFilter() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sectionTitle('Date Range Filter'.tr, Icons.date_range),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text('Today'.tr),
                  selected: !_custom,
                  onSelected: (_) => _selectToday(),
                ),
                ChoiceChip(
                  label: Text('Custom range'.tr),
                  selected: _custom,
                  onSelected: (_) => _selectCustom(),
                ),
              ],
            ),
            if (_custom) ...[
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final fromButton = dateButton(
                    label: 'From'.tr,
                    date: _from!,
                    icon: Icons.calendar_today,
                    onPressed: () => _chooseDate(true),
                  );
                  final toButton = dateButton(
                    label: 'To'.tr,
                    date: _to!,
                    icon: Icons.event,
                    onPressed: () => _chooseDate(false),
                  );

                  if (constraints.maxWidth >= 450) {
                    return Row(
                      children: [
                        Expanded(child: fromButton),
                        const SizedBox(width: 12),
                        Expanded(child: toButton),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [fromButton, const SizedBox(height: 8), toButton],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget kpiCard({required String title, required String value}) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String formatMoney(dynamic value, String currency) {
    final amount = num.tryParse((value ?? '').toString());
    if (amount == null) return (value ?? '').toString();
    return NumberFormat.simpleCurrency(
      locale: 'en_US',
      name: currency,
    ).format(amount);
  }

  Widget buildKpiSection(Map summary, String currency) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Order Overview'.tr, Icons.dashboard),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final int columns = constraints.maxWidth >= 500 ? 3 : 1;
            final double itemWidth =
                (constraints.maxWidth - (columns - 1) * 12) / columns;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: itemWidth,
                  child: kpiCard(
                    title: 'Total Orders'.tr,
                    value: formatMoney(summary['total_sales'], currency),
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: kpiCard(
                    title: 'Paid Orders'.tr,
                    value: '${summary['paid_order_count']}',
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: kpiCard(
                    title: 'Average Order Value'.tr,
                    value: formatMoney(
                      summary['average_order_value'],
                      currency,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget buildSales(List<Map> sales, String currency) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sectionTitle('Order'.tr, Icons.receipt_long),
            const SizedBox(height: 8),
            for (final sale in sales)
              ListTile(
                onTap: sale['order_id'] == null
                    ? null
                    : () async {
                        final id = sale['order_id'];
                        await Get.toNamed(
                          '/orders/$id',
                          arguments: {'id': id},
                          id: 1,
                        );
                        if (mounted) _refresh();
                      },
                contentPadding: EdgeInsets.zero,
                title: Text((sale['order_number'] ?? '').toString()),
                subtitle: Text(
                  '${wallTime((sale['paid_at'] ?? '').toString())} · ${sale['payment_method']}',
                ),
                trailing: Text(formatMoney(sale['amount_paid'], currency)),
              ),
          ],
        ),
      ),
    );
  }

  Widget stateCard(IconData icon, String message) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget buildError() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.error_outline,
              size: 40,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              'Could not load the sales report'.tr,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Check your connection and try again.'.tr,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _refresh, child: Text('Retry'.tr)),
          ],
        ),
      ),
    );
  }

  Widget buildReport(Map<String, dynamic> data) {
    final String currency = (data['currency'] ?? 'USD').toString();
    final summary = data['summary'] as Map;
    final sales = (data['sales'] as List).cast<Map>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_exporting) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(),
        ],
        buildKpiSection(summary, currency),
        const SizedBox(height: 16),
        if (sales.isEmpty)
          stateCard(Icons.receipt_long_outlined, 'No sales in this range'.tr)
        else
          buildSales(sales, currency),
      ],
    );
  }

  Future<bool?> _chooseOrientation() {
    var landscape = false;
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 24,
          ),
          title: Text('Export PDF'.tr),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Paper size: A4'.tr),
              const SizedBox(height: 16),
              DropdownButtonFormField<bool>(
                initialValue: landscape,
                isExpanded: true,
                decoration: InputDecoration(labelText: 'Orientation'.tr),
                items: [
                  DropdownMenuItem(value: false, child: Text('Portrait'.tr)),
                  DropdownMenuItem(value: true, child: Text('Landscape'.tr)),
                ],
                onChanged: (value) => update(() => landscape = value ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancel'.tr),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, landscape),
              child: Text('Export'.tr),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportReport(
    Map<String, dynamic> data, {
    required bool pdf,
  }) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      var format = PdfPageFormat.a4;
      if (pdf) {
        final landscape = await _chooseOrientation();
        if (landscape == null || !mounted) return;
        if (landscape) format = format.landscape;
      }
      final report = OrderReportExport(data);
      final bytes = pdf ? await report.pdf(format: format) : report.excel();
      final result = await saveOrderReportFile(
        name: report.filename,
        bytes: bytes,
        pdf: pdf,
      );
      if (mounted && result != null) {
        final message = !kIsWeb && defaultTargetPlatform == TargetPlatform.windows
            ? 'Report saved to Downloads'.tr
            : 'Report exported successfully'.tr;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } on MissingPluginException catch (error, stack) {
      debugPrint('Order report file plugin unavailable: $error\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please fully restart the app to enable file export.'.tr,
            ),
          ),
        );
      }
    } catch (error, stack) {
      debugPrint('Order report export failed: $error\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not export report. Please try again.'.tr),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _printPreview(Map<String, dynamic> data) async {
    try {
      final info = await Printing.info();
      if (!mounted) return;
      if (!info.canRaster) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please fully restart the app to enable print preview.'.tr,
            ),
          ),
        );
        return;
      }
    } on MissingPluginException catch (error, stack) {
      debugPrint('Order report printing plugin unavailable: $error\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please fully restart the app to enable print preview.'.tr,
            ),
          ),
        );
      }
      return;
    } catch (error, stack) {
      debugPrint('Order report printing unavailable: $error\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not start print preview. Please try again.'.tr,
            ),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    final report = OrderReportExport(data);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: CustomAppBar(title: 'Print preview'),
          body: PdfPreview(
            build: (format) => report.pdf(format: format),
            initialPageFormat: PdfPageFormat.a4,
            pageFormats: const {'A4': PdfPageFormat.a4},
            canChangePageFormat: false,
            canChangeOrientation: true,
            canDebug: false,
            allowSharing: false,
            pdfFileName: '${report.filename}.pdf',
            onError: (_, error) => Center(
              child: Text('Could not preview report. Please try again.'.tr),
            ),
            onPrintError: (context, error) =>
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Could not print report. Please try again.'.tr,
                    ),
                  ),
                ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Order Report',
        centerTitle: false,
        actions: [
          if (_canView) ...[
            PopupMenuButton<String>(
              tooltip: 'Print preview'.tr,
              icon: const Icon(Icons.print_outlined),
              enabled: _lastData != null && !_exporting,
              onSelected: (action) {
                final data = _lastData;
                if (data == null || _exporting) return;
                if (action == 'preview') {
                  _printPreview(data);
                } else {
                  _exportReport(data, pdf: action == 'pdf');
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'pdf',
                  child: ListTile(
                    leading: const Icon(Icons.picture_as_pdf_outlined),
                    title: Text('Export PDF'.tr),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'excel',
                  child: ListTile(
                    leading: const Icon(Icons.table_chart_outlined),
                    title: Text('Export Excel'.tr),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'preview',
                  child: ListTile(
                    leading: const Icon(Icons.print_outlined),
                    title: Text('Print preview'.tr),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
            IconButton(
              tooltip: 'Refresh'.tr,
              icon: const Icon(Icons.refresh),
              onPressed: _refresh,
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: !_canView
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'Sales reports are available to owners, admins and managers only.'
                        .tr,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final double contentWidth = constraints.maxWidth > 1200
                      ? 1200
                      : constraints.maxWidth;

                  return Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: contentWidth,
                      child: RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: [
                            buildFilter(),
                            const SizedBox(height: 16),
                            FutureBuilder<Map<String, dynamic>>(
                              future: _request,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 48),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                }
                                if (snapshot.hasError) return buildError();

                                final data = snapshot.data;
                                if (data == null) {
                                  return const SizedBox.shrink();
                                }
                                return buildReport(data);
                              },
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
