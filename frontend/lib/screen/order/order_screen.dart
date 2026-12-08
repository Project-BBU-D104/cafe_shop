import 'package:flutter/material.dart';
import 'package:frontend/controllers/order_controller.dart';
import 'package:frontend/routes/app_routes.dart';
import 'package:frontend/utils/date_formatter.dart';
import 'package:frontend/widget/custom_app_bar.dart';
import 'package:get/get.dart';

class OrderScreen extends StatelessWidget {
  OrderScreen({super.key});

  final OrderController ctr = Get.put(OrderController());

  static MaterialColor statusColor(String status) => switch (status) {
    'pending' => Colors.orange,
    'preparing' => Colors.blue,
    'completed' => Colors.green,
    'cancelled' => Colors.red,
    _ => Colors.blueGrey,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Orders',
        showBack: false,
        showRefresh: true,
        onRefresh: () => ctr.load(refresh: true),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Get.toNamed(AppRoutes.catalog, id: 1);
          // A new order may have been created inside the catalog flow.
          ctr.load(refresh: true);
        },
        icon: const Icon(Icons.add_shopping_cart),
        label: Text('New Order'.tr),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TextField(
              controller: ctr.searchController,
              onChanged: (value) => ctr.searchQuery.value = value,
              decoration: InputDecoration(
                hintText: 'Search orders'.tr,
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: Obx(
                  () => ctr.searchQuery.value.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: 'Clear search'.tr,
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            ctr.searchController.clear();
                            ctr.searchQuery.value = '';
                          },
                        ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (ctr.isLoading.value && ctr.orders.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (ctr.error.value != null && ctr.orders.isEmpty) {
                return _Message(
                  text: ctr.error.value!,
                  actionLabel: 'Retry',
                  onAction: () => ctr.load(refresh: true),
                );
              }

              if (ctr.orders.isEmpty) {
                return _Message(text: 'No orders yet'.tr);
              }

              final orders = ctr.filteredOrders;
              if (orders.isEmpty) {
                return _Message(
                  text: 'No orders match your search'.tr,
                  actionLabel: ctr.hasMore.value
                      ? (ctr.isLoading.value
                            ? 'Loading…'.tr
                            : 'Load more orders'.tr)
                      : null,
                  onAction: ctr.isLoading.value ? null : ctr.loadMore,
                );
              }

              return RefreshIndicator(
                onRefresh: () => ctr.load(refresh: true),
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification.metrics.pixels >=
                        notification.metrics.maxScrollExtent - 200) {
                      ctr.loadMore();
                    }
                    return false;
                  },
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                    itemCount: orders.length + (ctr.isLoading.value ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= orders.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      return _OrderTile(
                        order: orders[index],
                        onTap: () async {
                          final id = orders[index]['id'];
                          await Get.toNamed(
                            '/orders/$id',
                            arguments: {'id': id},
                            id: 1,
                          );
                          ctr.load(refresh: true);
                        },
                      );
                    },
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, required this.onTap});

  final Map<String, dynamic> order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String status = (order['status'] ?? '').toString();
    final bool paid = (order['payment_status'] ?? '').toString() == 'paid';
    final MaterialColor tint = OrderScreen.statusColor(status);
    final String date = DateFormatter.formatDateTime(
      DateTime.tryParse((order['created_at'] ?? '').toString())?.toLocal(),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: onTap,
        title: Row(
          children: [
            Expanded(
              child: Text(
                (order['order_number'] ?? '#${order['id']}').toString(),
                style: const TextStyle(fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '\$${order['total_amount']}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              _Chip(label: status.replaceAll('_', ' '), tint: tint),
              const SizedBox(width: 8),
              _Chip(
                label: paid ? 'paid' : 'unpaid',
                tint: paid ? Colors.green : Colors.blueGrey,
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  date,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.tint});

  final String label;
  final MaterialColor tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: (Theme.of(context).brightness == Brightness.dark
            ? tint.shade900
            : tint.shade50),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label.tr,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: (Theme.of(context).brightness == Brightness.dark
              ? tint.shade200
              : tint.shade700),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (actionLabel != null) ...[
              const SizedBox(height: 12),
              ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
