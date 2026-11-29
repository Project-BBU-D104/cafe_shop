import 'package:flutter/material.dart';
import 'package:frontend/global.dart';
import 'package:frontend/services/main_service/sales_report_service.dart';
import 'package:frontend/widget/custom_app_bar.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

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
    _startFetch(
      from: queryFormat.format(_from!),
      to: queryFormat.format(_to!),
    );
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
    _startFetch(
      from: queryFormat.format(_from!),
      to: queryFormat.format(_to!),
    );
  }

  /// Keep the shop-local wall time the API supplied, whatever the device zone.
  String wallTime(String iso) {
    final parts = iso.split('T');
    return parts.length == 2
        ? '${parts[0]} ${parts[1].substring(0, 5)}'
        : iso;
  }

  Widget sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xff35180C)),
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
                    children: [
                      fromButton,
                      const SizedBox(height: 8),
                      toButton,
                    ],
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
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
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

  Widget buildKpiSection(Map summary, String currency) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Sales Overview'.tr, Icons.dashboard),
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
                    title: 'Total Sales'.tr,
                    value: '${summary['total_sales']} $currency',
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
                    value: '${summary['average_order_value']} $currency',
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget buildBestSellers(List<Map> sellers, String currency) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sectionTitle('Best Sellers'.tr, Icons.star_outline),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Product'.tr,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
                Text(
                  'Item subtotal'.tr,
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final (index, item) in sellers.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${index + 1}. ${item['product_name']} (${item['variant_name']})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text('${'Qty'.tr} ${item['quantity']}'),
                    const SizedBox(width: 12),
                    Text('${item['item_subtotal']} $currency'),
                  ],
                ),
              ),
          ],
        ),
      ),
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
            sectionTitle('Sales'.tr, Icons.receipt_long),
            const SizedBox(height: 8),
            for (final sale in sales)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text((sale['order_number'] ?? '').toString()),
                subtitle: Text(
                  '${wallTime((sale['paid_at'] ?? '').toString())} · ${sale['payment_method']}',
                ),
                trailing: Text('${sale['amount_paid']} $currency'),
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
            Icon(icon, size: 40, color: const Color(0xff6F4E37)),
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
            const Icon(
              Icons.error_outline,
              size: 40,
              color: Color(0xff9A4D21),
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
    final sellers = (data['best_sellers'] as List).cast<Map>();
    final sales = (data['sales'] as List).cast<Map>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildKpiSection(summary, currency),
        const SizedBox(height: 16),
        if (sales.isEmpty)
          stateCard(Icons.receipt_long_outlined, 'No sales in this range'.tr)
        else ...[
          buildBestSellers(sellers, currency),
          const SizedBox(height: 16),
          buildSales(sales, currency),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Sales Report',
        centerTitle: false,
        showRefresh: _canView,
        onRefresh: _refresh,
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
