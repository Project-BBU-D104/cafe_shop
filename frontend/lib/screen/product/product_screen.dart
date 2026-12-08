import 'package:flutter/material.dart';
import 'package:frontend/controllers/product_controller.dart';
import 'package:frontend/routes/app_routes.dart';
import 'package:frontend/screen/product/widget/add_product_widget.dart';
import 'package:frontend/screen/product/widget/edit_product_widget.dart';
import 'package:frontend/utils/helper.dart';
import 'package:frontend/widget/bottom_sheets.dart';
import 'package:frontend/widget/custom_app_bar.dart';
import 'package:get/get.dart';

class ProductScreen extends StatelessWidget {
  ProductScreen({super.key});

  final ProductController ctr = Get.put(ProductController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Product Management',
        showBack: true,
        onBack: () => Navigator.pop(context),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => AppBottomSheets.show(
          context,
          child: AddProductWidget(onSaved: ctr.onGetProductList),
        ),
        icon: const Icon(Icons.add_rounded),
        label: Text('Add Product'.tr),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                controller: ctr.searchTextController,
                onChanged: (value) => ctr.searchKeyword.value = value,
                decoration: InputDecoration(
                  hintText: 'Search Product'.tr,
                  filled: false,
                  prefixIcon: const Icon(Icons.search),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  suffixIcon: Obx(
                    () => ctr.searchKeyword.value.isEmpty
                        ? const SizedBox.shrink()
                        : IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              ctr.searchTextController.clear();
                              ctr.searchKeyword.value = '';
                            },
                          ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: ctr.onGetProductList,
              child: Obx(() {
                final products = ctr.filteredProducts;
                if (ctr.isLoading.value && ctr.products.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (ctr.products.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(
                          child: Text(
                            'No products found',
                            style: TextStyle(
                              fontSize: 16,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }

                if (products.isEmpty) {
                  return LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.search_off_rounded,
                                  size: 64,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Search not found'.tr,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'No results for "@query"'.trParams({
                                    'query': ctr.searchKeyword.value,
                                  }),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];

                    final bool isAvailable = asBool(
                      product['isAvailable'] ?? product['is_available'],
                    );

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                        child: Column(
                          children: [
                            ListTile(
                              titleAlignment: ListTileTitleAlignment.top,
                              trailing: PopupMenuButton<String>(
                                tooltip: 'More options'.tr,
                                icon: const Icon(Icons.more_vert),
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    AppBottomSheets.show(
                                      context,
                                      child: EditProductWidget(
                                        product: product,
                                        onSaved: ctr.onGetProductList,
                                      ),
                                    );
                                  } else if (action == 'delete') {
                                    ctr.onDeleteProduct(context, product);
                                  }
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.edit_outlined,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 12),
                                        Text('Edit'.tr),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.delete_outline,
                                          size: 20,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.error,
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Delete'.tr,
                                          style: TextStyle(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.error,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.primaryContainer,
                                foregroundColor: Theme.of(
                                  context,
                                ).colorScheme.onPrimaryContainer,
                                child: const Icon(Icons.inventory_2_outlined),
                              ),
                              title: Text(
                                (product['name'] ?? '').toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    Icon(
                                      isAvailable
                                          ? Icons.check_circle
                                          : Icons.pause_circle,
                                      size: 16,
                                      color: isAvailable
                                          ? (Theme.of(context).brightness ==
                                                    Brightness.dark
                                                ? Colors.green.shade300
                                                : Colors.green.shade700)
                                          : Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isAvailable
                                          ? 'Available'.tr
                                          : 'Unavailable'.tr,
                                    ),
                                  ],
                                ),
                              ),
                              onTap: () => Get.toNamed(
                                AppRoutes.productVariant,
                                arguments: product,
                                id: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
