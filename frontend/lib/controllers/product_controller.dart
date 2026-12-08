import 'package:flutter/material.dart';
import 'package:frontend/helper/confirm_dialog_helper.dart';
import 'package:frontend/services/main_service/product_service.dart';
import 'package:frontend/widget/toast_widget.dart';
import 'package:get/get.dart';

class ProductController extends GetxController {
  final ProductService service = ProductService();
  final products = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final searchTextController = TextEditingController();
  final searchKeyword = ''.obs;

  List<Map<String, dynamic>> get filteredProducts {
    final query = searchKeyword.value.trim().toLowerCase();
    return products
        .where(
          (product) =>
              (product['name'] ?? '').toString().toLowerCase().contains(query),
        )
        .toList();
  }

  @override
  void onClose() {
    searchTextController.dispose();
    super.onClose();
  }

  @override
  void onInit() {
    super.onInit();
    onGetProductList();
  }

  Future<void> onGetProductList() async {
    try {
      isLoading.value = true;

      final resp = await service.getProducts();

      if (resp is Map && resp['data'] is List) {
        final List<dynamic> data = resp['data'];

        products.assignAll(
          data.map<Map<String, dynamic>>(
            (item) => Map<String, dynamic>.from(item as Map),
          ),
        );
      } else {
        products.clear();
      }
    } catch (e) {
      ToastWidget.show(
        message: 'Failed to load products: $e',
        type: ToastType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> onDeleteProduct(
    BuildContext context,
    Map<String, dynamic> product,
  ) async {
    final productId = int.tryParse('${product['id'] ?? ''}');
    if (productId == null) {
      ToastWidget.show(message: 'Invalid product ID', type: ToastType.error);
      return;
    }

    showConfirmDialog(
      context: context,
      title: 'Delete Product',
      message:
          'Delete "${product['name'] ?? 'this product'}" and all of its variants and recipes? This cannot be undone.',
      cancelText: 'Cancel',
      confirmText: 'Delete',
      onConfirm: () async {
        try {
          await service.deleteProduct(productId);
          await onGetProductList();
          ToastWidget.show(message: 'Product deleted successfully');
        } catch (e) {
          ToastWidget.show(
            message: 'Failed to delete product: $e',
            type: ToastType.error,
          );
        }
      },
    );
  }
}
