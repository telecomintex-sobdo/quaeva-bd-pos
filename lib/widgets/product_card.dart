import 'package:flutter/material.dart';
import '../models/product.dart';

/// Product Card Widget
/// Displays product information in a card format
/// Provides edit and delete actions
class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ProductCard({
    super.key,
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Name and Actions
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (product.barcode != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Barcode: ${product.barcode}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit();
                    } else if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit, size: 16),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, size: 16, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Delete', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Price and Stock Information
            Row(
              children: [
                // Purchase Price
                Expanded(
                  child: _buildInfoColumn(
                    context,
                    'Purchase Price',
                    product.formattedPurchasePrice,
                    Icons.money_outlined,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 8),
                // Sell Price
                Expanded(
                  child: _buildInfoColumn(
                    context,
                    'Sell Price',
                    product.formattedSellPrice,
                    Icons.sell_outlined,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 8),
                // Stock
                Expanded(
                  child: _buildInfoColumn(
                    context,
                    'Stock',
                    '${product.stock}',
                    Icons.inventory,
                    product.isInStock ? Colors.orange : Colors.red,
                  ),
                ),
              ],
            ),

            // Stock Status
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  product.isInStock ? Icons.check_circle : Icons.error,
                  size: 16,
                  color: product.isInStock ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 4),
                Text(
                  product.isInStock ? 'In Stock' : 'Out of Stock',
                  style: TextStyle(
                    fontSize: 12,
                    color: product.isInStock ? Colors.green : Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Build information column for price/stock display
  Widget _buildInfoColumn(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
