import 'package:flutter/material.dart';
import 'package:frontend/screen/product_variant/widget/recipe_section_widget.dart';
import 'package:frontend/utils/helper.dart';

class CardProductVariantWidget extends StatelessWidget {
  final Map<String, dynamic> variant;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool canManage;

  const CardProductVariantWidget({
    super.key,
    required this.variant,
    this.onEdit,
    this.onDelete,
    this.canManage = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final String name = (variant['name'] ?? '').toString();

    final dynamic price = variant['price'];

    final String priceText =
        '\$${(double.tryParse(price.toString()) ?? 0).toStringAsFixed(2)}';

    final bool isAvailable = asBool(
      variant['isAvailable'] ?? variant['is_available'],
    );

    final bool isDefault = asBool(
      variant['isDefault'] ?? variant['is_default'],
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.coffee_outlined,
                color: colors.onPrimaryContainer,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.isEmpty ? 'Unnamed variant' : name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    priceText,
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isAvailable
                              ? (isDark
                                    ? Colors.green.shade900
                                    : Colors.green.shade50)
                              : (isDark
                                    ? Colors.red.shade900
                                    : Colors.red.shade50),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isAvailable ? 'Available' : 'Unavailable',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isAvailable
                                ? (isDark
                                      ? Colors.green.shade200
                                      : Colors.green.shade700)
                                : (isDark
                                      ? Colors.red.shade200
                                      : Colors.red.shade700),
                          ),
                        ),
                      ),
                      if (isDefault)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: (isDark
                                ? Colors.blue.shade900
                                : Colors.blue.shade50),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Default',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: (isDark
                                  ? Colors.blue.shade200
                                  : Colors.blue.shade700),
                            ),
                          ),
                        ),
                    ],
                  ),
                  // Read-only roles get no recipe controls: the API rejects them.
                  if (canManage)
                    RecipeSectionWidget(
                      variantId: int.parse('${variant['id']}'),
                    ),
                ],
              ),
            ),
            if (onEdit != null || onDelete != null)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit?.call();
                  } else if (value == 'delete') {
                    onDelete?.call();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 20),
                        SizedBox(width: 10),
                        Text('Edit'),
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
                          color: Theme.of(context).colorScheme.error,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Delete',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
