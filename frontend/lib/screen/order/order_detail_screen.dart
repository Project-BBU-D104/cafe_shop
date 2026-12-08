import 'package:flutter/material.dart';
import 'package:frontend/controllers/order_detail_controller.dart';
import 'package:frontend/helper/confirm_dialog_helper.dart';
import 'package:frontend/screen/order/order_screen.dart';
import 'package:frontend/utils/date_formatter.dart';
import 'package:frontend/widget/custom_app_bar.dart';
import 'package:get/get.dart';

class OrderDetailScreen extends StatelessWidget {
  OrderDetailScreen({super.key});

  static const Map<String, String> _paymentMethods = {
    'cash': 'Cash',
    'card': 'Card',
    'qr': 'QR',
    'mobile_wallet': 'Mobile wallet',
    'other': 'Other',
  };

  // First path-param route in the app; arguments are the fallback in case the
  // nested navigator does not fill Get.parameters.
  static int _resolveOrderId() {
    final int? fromPath = int.tryParse(Get.parameters['id'] ?? '');

    if (fromPath != null) return fromPath;

    final args = Get.arguments;

    if (args is Map) {
      return int.tryParse((args['id'] ?? '').toString()) ?? 0;
    }

    return 0;
  }

  final OrderDetailController ctr = Get.put(
    OrderDetailController(_resolveOrderId()),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(title: 'Order Detail'),
      body: Obx(() {
        if (ctr.isLoading.value && ctr.order.value == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final order = ctr.order.value;

        if (order == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    ctr.error.value ?? 'Order not found'.tr,
                    textAlign: TextAlign.center,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton(
                      onPressed: ctr.loadDetail,
                      child: Text('Retry'.tr),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => Get.back(id: 1),
                      child: Text('Back'.tr),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: ctr.loadDetail,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              _Header(order: order),
              const SizedBox(height: 20),
              _DetailCard(
                children: [
                  _SectionTitle(text: 'Items'.tr),
                  ...(order['items'] is List
                      ? (order['items'] as List).map(
                          (item) => _ItemRow(
                            item: Map<String, dynamic>.from(item as Map),
                          ),
                        )
                      : const <Widget>[]),
                ],
              ),
              const SizedBox(height: 16),
              _DetailCard(
                children: [
                  _SectionTitle(text: 'Order summary'.tr),
                  _TotalRow(label: 'Subtotal'.tr, value: order['subtotal']),
                  _TotalRow(
                    label: 'Discount'.tr,
                    value: order['discount_amount'],
                  ),
                  _TotalRow(label: 'Tax'.tr, value: order['tax_amount']),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1),
                  ),
                  _TotalRow(
                    label: 'Total'.tr,
                    value: order['total_amount'],
                    bold: true,
                  ),
                ],
              ),
              if (order['payment_status'] == 'paid') ...[
                const SizedBox(height: 16),
                _DetailCard(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_outlined,
                          color: Color(0xFF32734B),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Payment received'.tr,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      (_paymentMethods[order['payment_method']] ??
                              order['payment_method'] ??
                              'Other')
                          .toString()
                          .tr,
                    ),
                    if (order['paid_at'] != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        DateFormatter.formatDateTime(
                          DateTime.tryParse(
                            order['paid_at'].toString(),
                          )?.toLocal(),
                        ),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
              if ((order['notes'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 16),
                _DetailCard(
                  children: [
                    _SectionTitle(text: 'Notes'.tr),
                    Text(order['notes'].toString()),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              _Actions(ctr: ctr, paymentMethods: _paymentMethods),
            ],
          ),
        );
      }),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.order});

  final Map<String, dynamic> order;

  @override
  Widget build(BuildContext context) {
    final String status = (order['status'] ?? '').toString();
    final MaterialColor tint = OrderScreen.statusColor(status);
    final bool paid = (order['payment_status'] ?? '').toString() == 'paid';
    final String date = DateFormatter.formatDateTime(
      DateTime.tryParse((order['created_at'] ?? '').toString())?.toLocal(),
    );

    return _DetailCard(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Order details'.tr,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Order number'.tr,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        SelectableText(
          (order['order_number'] ?? '#${order['id']}').toString(),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _StatusBadge(
              label: status.replaceAll('_', ' ').tr,
              color: (Theme.of(context).brightness == Brightness.dark
                  ? tint.shade200
                  : tint.shade700),
              background: (Theme.of(context).brightness == Brightness.dark
                  ? tint.shade900
                  : tint.shade50),
            ),
            _StatusBadge(
              label: paid ? 'Paid'.tr : 'Unpaid'.tr,
              color: paid
                  ? (Theme.of(context).brightness == Brightness.dark
                        ? Colors.green.shade200
                        : const Color(0xFF32734B))
                  : (Theme.of(context).brightness == Brightness.dark
                        ? Colors.orange.shade200
                        : Colors.orange.shade800),
              background: paid
                  ? (Theme.of(context).brightness == Brightness.dark
                        ? Colors.green.shade900
                        : const Color(0xFFEAF5ED))
                  : (Theme.of(context).brightness == Brightness.dark
                        ? Colors.orange.shade900
                        : Colors.orange.shade50),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Divider(height: 1),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                (order['type'] ?? '').toString().replaceAll('_', ' ').tr,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                date,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: Theme.of(
          context,
        ).colorScheme.outlineVariant.withValues(alpha: 0.5),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.color,
    required this.background,
  });
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final variant = (item['variant_name'] ?? '').toString();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(
                context,
              ).colorScheme.primaryContainer.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.local_cafe_outlined, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (item['product_name'] ?? '').toString(),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (variant.isNotEmpty)
                  Text(
                    variant,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  '${item['quantity']} \u00d7 ${_money(item['unit_price'])}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _money(item['line_total']),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _money(dynamic value) =>
    '\$${(num.tryParse((value ?? '0').toString()) ?? 0).toStringAsFixed(2)}';

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final dynamic value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: bold ? 18 : 14,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            _money(value),
            style: TextStyle(
              fontSize: bold ? 22 : 14,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.ctr, required this.paymentMethods});

  final OrderDetailController ctr;
  final Map<String, String> paymentMethods;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!ctr.canStart && !ctr.canComplete && !ctr.canCancel && !ctr.canPay) {
        return const SizedBox.shrink();
      }

      // Guard against double taps while a lifecycle call is in flight.
      final bool busy = ctr.isActing.value;

      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (ctr.canStart)
            ElevatedButton.icon(
              onPressed: busy ? null : ctr.start,
              icon: const Icon(Icons.play_arrow),
              label: Text('Start Preparing'.tr),
            ),
          if (ctr.canComplete)
            ElevatedButton.icon(
              onPressed: busy ? null : ctr.complete,
              icon: const Icon(Icons.check),
              label: Text('Complete'.tr),
            ),
          if (ctr.canPay)
            ElevatedButton.icon(
              onPressed: busy ? null : () => _openPaymentSheet(context),
              icon: const Icon(Icons.payments),
              label: Text('Record Payment'.tr),
            ),
          if (ctr.canCancel)
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () => showConfirmDialog(
                      context: context,
                      message: 'Cancel this order?'.tr,
                      confirmText: 'Yes, cancel'.tr,
                      onConfirm: ctr.cancel,
                    ),
              icon: const Icon(Icons.cancel_outlined),
              label: Text('Cancel Order'.tr),
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
            ),
        ],
      );
    });
  }

  void _openPaymentSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PaymentSheet(ctr: ctr, methods: paymentMethods),
    );
  }
}

class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({required this.ctr, required this.methods});

  final OrderDetailController ctr;
  final Map<String, String> methods;

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  String _method = 'cash';
  final TextEditingController _reference = TextEditingController();

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Obx(() {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Record Payment'.tr,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'The full total is always charged.'.tr,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _method,
                isExpanded: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Method',
                ),
                items: widget.methods.entries
                    .map(
                      (entry) => DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value.tr),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _method = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _reference,
                maxLength: 100,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: 'Reference (optional)'.tr,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton(
                  onPressed: widget.ctr.isActing.value
                      ? null
                      : () => widget.ctr.pay(
                          _method,
                          reference: _reference.text.trim(),
                        ),
                  child: Text('Pay'.tr),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
