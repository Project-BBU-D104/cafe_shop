import 'package:flutter/material.dart';
import 'package:frontend/services/main_service/sales_report_service.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class TopOrderProductWidget extends StatefulWidget {
  const TopOrderProductWidget({super.key});

  @override
  State<TopOrderProductWidget> createState() => _TopOrderProductWidgetState();
}

class _TopOrderProductWidgetState extends State<TopOrderProductWidget> {
  Future<Map<String, dynamic>>? _report;

  @override
  void initState() {
    super.initState();
    _report = SalesReportService().fetchTopProducts();
  }

  void _refresh() {
    setState(() => _report = SalesReportService().fetchTopProducts());
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Icon(Icons.trending_up, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Top ordered products'.tr,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Today'.tr,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh'.tr,
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          FutureBuilder<Map<String, dynamic>>(
            future: _report,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text('Could not load top products'.tr),
                      TextButton(onPressed: _refresh, child: Text('Retry'.tr)),
                    ],
                  ),
                );
              }
              final data = snapshot.data ?? {};
              final products = (data['best_sellers'] as List? ?? [])
                  .cast<Map>();
              if (products.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('No sales today'.tr),
                );
              }
              final money = NumberFormat.simpleCurrency(
                name: (data['currency'] ?? 'USD').toString(),
              );
              Widget cell(
                String text, {
                bool numeric = false,
                bool header = false,
              }) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 14,
                  ),
                  child: Text(
                    text,
                    textAlign: numeric ? TextAlign.right : TextAlign.left,
                    softWrap: true,
                    maxLines: header ? 1 : null,
                    overflow: header ? TextOverflow.ellipsis : null,
                    style: header
                        ? const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          )
                        : null,
                  ),
                );
              }

              return Table(
                columnWidths: const {
                  0: FlexColumnWidth(),
                  1: FixedColumnWidth(88),
                  2: FixedColumnWidth(88),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder(
                  horizontalInside: BorderSide(color: colors.outlineVariant),
                ),
                children: [
                  TableRow(
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                    ),
                    children: [
                      cell('Product'.tr, header: true),
                      cell('Quantity'.tr, numeric: true, header: true),
                      cell('Amount'.tr, numeric: true, header: true),
                    ],
                  ),
                  ...products
                      .take(5)
                      .map(
                        (product) => TableRow(
                          children: [
                            cell('${product['product_name'] ?? ''}'),
                            cell('${product['quantity'] ?? 0}', numeric: true),
                            cell(
                              money.format(
                                double.tryParse(
                                      '${product['item_subtotal']}',
                                    ) ??
                                    0,
                              ),
                              numeric: true,
                            ),
                          ],
                        ),
                      ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
