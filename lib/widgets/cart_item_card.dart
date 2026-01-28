import 'package:flutter/material.dart';
import '../models/cart_item.dart';

/// Cart Item Card Widget
/// Displays cart item with quantity controls
/// Provides increment/decrement and remove functionality
class CartItemCard extends StatelessWidget {
  final CartItem cartItem;
  final Function(int) onQuantityChanged;
  final VoidCallback onRemove;
  final VoidCallback? onEdit;

  const CartItemCard({
    super.key,
    required this.cartItem,
    required this.onQuantityChanged,
    required this.onRemove,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Name
            Text(
              cartItem.product.name,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            
            const SizedBox(height: 8),
            
            // Price and Quantity Row
            Row(
              children: [
                // Unit Price
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${cartItem.formattedUnitPrice} each',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                      if (cartItem.sellPrice != cartItem.product.sellPrice)
                        Text(
                          'Original: ৳${cartItem.product.sellPrice.toStringAsFixed(2)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[400],
                            decoration: TextDecoration.lineThrough,
                            fontSize: 10,
                          ),
                        ),
                    ],
                  ),
                ),
                
                // Edit Button
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                  onPressed: onEdit,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),

                const SizedBox(width: 4),

                // Quantity Controls
                Row(
                  children: [
                    // Decrement Button
                    InkWell(
                      onTap: cartItem.canDecrement
                          ? () => onQuantityChanged(cartItem.quantity - 1)
                          : null,
                      borderRadius: BorderRadius.circular(4),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: cartItem.canDecrement ? Colors.red : Colors.grey[300],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Icon(
                          Icons.remove,
                          color: cartItem.canDecrement ? Colors.white : Colors.grey[600],
                          size: 16,
                        ),
                      ),
                    ),
                    
                    // Quantity Display
                    Container(
                      width: 40,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        cartItem.quantity.toString(),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    
                    // Increment Button
                    InkWell(
                      onTap: cartItem.canIncrement
                          ? () => onQuantityChanged(cartItem.quantity + 1)
                          : null,
                      borderRadius: BorderRadius.circular(4),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: cartItem.canIncrement ? Colors.green : Colors.grey[300],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Icon(
                          Icons.add,
                          color: cartItem.canIncrement ? Colors.white : Colors.grey[600],
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                
                // Remove Button
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                  onPressed: onRemove,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 8),
            
            // Total Price
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total:',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  cartItem.formattedTotalPrice,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            
            // Stock Warning
            if (cartItem.quantity >= cartItem.product.stock) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.warning,
                    size: 14,
                    color: Colors.orange[700],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Max stock reached (${cartItem.product.stock} available)',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.orange[700],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
