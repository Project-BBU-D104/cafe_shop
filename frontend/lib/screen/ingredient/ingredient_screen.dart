import 'package:flutter/material.dart';
import 'package:frontend/controllers/ingredient_controller.dart';
import 'package:frontend/screen/ingredient/widget/card_ingredient_widget.dart';
import 'package:frontend/widget/custom_app_bar.dart';
import 'package:frontend/widget/search_widget.dart';
import 'package:get/get.dart';

class IngredientScreen extends StatelessWidget {
  IngredientScreen({super.key});

  final IngredientController ingCtr = Get.put(IngredientController());

  @override
  Widget build(BuildContext context) {
    // Read once: canManage decrypts storage, so don't call it per card.
    final bool canManage = ingCtr.canManage;

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Ingredient Management'.tr,
        showBack: true,
        onBack: () => Navigator.pop(context),
      ),
      body: RefreshIndicator(
        onRefresh: ingCtr.onGetIngredients,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (canManage)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
                sliver: SliverToBoxAdapter(
                  child: SearchWidget(title: 'Search Ingredient'),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 70),
              sliver: SliverFillRemaining(
                hasScrollBody: false,
                child: Obx(() {
                  if (!canManage) {
                    return Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'You do not have access to ingredients'.tr,
                          style: TextStyle(
                            fontSize: 16,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }

                  if (ingCtr.isLoading.value &&
                      ingCtr.ingredientsList.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (ingCtr.ingredientsList.isEmpty) {
                    return Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'No ingredients found',
                          style: TextStyle(
                            fontSize: 16,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }

                  if (ingCtr.searchIngredientList.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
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
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: ingCtr.searchIngredientList.map((ingredient) {
                      return CardIngredientWidget(
                        ingredient: ingredient,
                        onEdit: canManage
                            ? () {
                                ingCtr.onEditIngredient(
                                  context,
                                  ingredient['id'],
                                );
                              }
                            : null,
                        onDelete: canManage
                            ? () {
                                ingCtr.onDeleteIngredient(
                                  ingredient['id'],
                                  context,
                                );
                              }
                            : null,
                      );
                    }).toList(),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: canManage
          ? FloatingActionButton(
              onPressed: () {
                ingCtr.onAddIngredient(context);
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
