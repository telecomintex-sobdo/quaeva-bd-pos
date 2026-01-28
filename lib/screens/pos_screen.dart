import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/product_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/sale_provider.dart';
import '../providers/settings_provider.dart';
import '../models/product.dart';
import '../widgets/cart_item_card.dart';
import '../widgets/payment_dialog.dart';
import '../widgets/barcode_scanner_dialog.dart';

/// POS Screen
/// Main point of sale interface
/// Handles product selection, cart management, and payment processing
class POSScreen extends StatefulWidget {
  const POSScreen({super.key});

  @override
  State<POSScreen> createState() => _POSScreenState();
}

class _POSScreenState extends State<POSScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Product> _displayedProducts = [];
  final String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    // Sync VAT settings from settings provider to cart provider
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    
    // Use post frame callback to avoid state update during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      cartProvider.syncVatSettings(
        settingsProvider.vatEnabled,
        settingsProvider.vatPercentage,
      );
    });
  }

  void _onSearchChanged() {
    _filterProducts();
  }

  void _loadProducts() {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    productProvider.loadProducts().then((_) {
      _filterProducts();
    });
  }

  void _filterProducts() {
    final query = _searchController.text.toLowerCase();
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    
    setState(() {
      _displayedProducts = productProvider.products.where((product) {
        final matchesSearch = product.name.toLowerCase().contains(query);
        final matchesCategory = _selectedCategory == 'All' || true; // Can add categories later
        return matchesSearch && matchesCategory;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Point of Sale'),
        actions: [
          IconButton(
            icon: const Icon(Icons.barcode_reader),
            onPressed: _showBarcodeScanner,
          ),
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: _clearCart,
          ),
        ],
      ),
      body: Consumer3<CartProvider, ProductProvider, SettingsProvider>(
        builder: (context, cartProvider, productProvider, settingsProvider, child) {
          // Update displayed products when products change
          if (_displayedProducts.isEmpty && _searchController.text.isEmpty) {
            _displayedProducts = productProvider.products;
          }

          // Responsive layout: Vertical for phones, Horizontal for tablets
          final isWide = MediaQuery.of(context).size.width > 600;
          return Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              // Products Section
              Expanded(
                flex: isWide ? 2 : 1,
                child: Column(
                  children: [
                    // Search Bar
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search products...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),

                    // Products Grid
                    Expanded(
                      child: productProvider.isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : _displayedProducts.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.search_off,
                                        size: 64,
                                        color: Colors.grey[400],
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No products found',
                                        style: TextStyle(
                                          fontSize: 18,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : GridView.builder(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    childAspectRatio: 0.8,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                  ),
                                  itemCount: _displayedProducts.length,
                                  itemBuilder: (context, index) {
                                    final product = _displayedProducts[index];
                                    return _buildProductCard(product, cartProvider);
                                  },
                                ),
                    ),
                  ],
                ),
              ),

              // Cart Section
              Expanded(
                flex: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    border: Border(
                      left: BorderSide(color: Colors.grey[300]!),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Cart Header
                      Container(
                        padding: const EdgeInsets.all(16),
                        color: Colors.green,
                        child: Row(
                          children: [
                            const Icon(Icons.shopping_cart, color: Colors.white),
                            const SizedBox(width: 8),
                            const Text(
                              'Cart',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${cartProvider.itemCount} items',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Cart Items
                      Expanded(
                        child: cartProvider.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.shopping_cart_outlined,
                                      size: 64,
                                      color: Colors.grey[400],
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Cart is empty',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(8),
                                itemCount: cartProvider.cartItems.length,
                                itemBuilder: (context, index) {
                                  final cartItem = cartProvider.cartItems[index];
                                  return CartItemCard(
                                    cartItem: cartItem,
                                    onQuantityChanged: (quantity) {
                                      cartProvider.updateQuantity(
                                        cartItem.product.id!,
                                        quantity,
                                      );
                                    },
                                    onRemove: () {
                                      cartProvider.removeFromCart(cartItem.product.id!);
                                    },
                                    onEdit: () => _showEditCartItemDialog(cartItem),
                                  );
                                },
                              ),
                      ),

                      // Cart Summary and Checkout
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            top: BorderSide(color: Colors.grey[300]!),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Subtotal
                            _buildSummaryRow(
                              'Subtotal',
                              cartProvider.formattedSubtotal,
                            ),
                            
                            // VAT
                            if (settingsProvider.vatEnabled) ...[
                              const SizedBox(height: 4),
                              _buildSummaryRow(
                                'VAT (${settingsProvider.vatPercentage}%)',
                                cartProvider.formattedVatAmount,
                              ),
                            ],
                            
                            // Total
                            const SizedBox(height: 8),
                            Divider(),
                            _buildSummaryRow(
                              'Total',
                              cartProvider.formattedGrandTotal,
                              isBold: true,
                            ),
                            
                            const SizedBox(height: 16),
                            
                            // Checkout Button
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: cartProvider.isEmpty ? null : _showPaymentDialog,
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.all(16),
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text(
                                  'CHECKOUT',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Build product card for grid display
  Widget _buildProductCard(Product product, CartProvider cartProvider) {
    final isInCart = cartProvider.isProductInCart(product.id!);
    final quantity = cartProvider.getProductQuantity(product.id!);

    return Card(
      elevation: 2,
      child: InkWell(
        onTap: () {
          if (product.isInStock) {
            cartProvider.addToCart(product);
          }
        },
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Name
              Expanded(
                child: Text(
                  product.name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              
              const SizedBox(height: 8),
              
              // Price
              Text(
                product.formattedSellPrice,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: 4),
              
              // Stock
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.inventory,
                      size: 14,
                      color: product.isInStock ? Colors.orange : Colors.red,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Stock: ${product.stock}',
                        style: TextStyle(
                          fontSize: 12,
                          color: product.isInStock ? Colors.orange : Colors.red,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
              
              const Spacer(),
              
              // Add to Cart Button / Quantity Indicator
              if (!product.isInStock)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Out of Stock',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                )
              else if (isInCart)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'In Cart: $quantity',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Add to Cart',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build summary row for cart totals
  Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: isBold ? Colors.green : null,
          ),
        ),
      ],
    );
  }

  /// Show barcode scanner
  void _showBarcodeScanner() {
    showDialog(
      context: context,
      builder: (context) => BarcodeScannerDialog(
        onBarcodeScanned: (barcode) async {
          final productProvider = Provider.of<ProductProvider>(context, listen: false);
          final cartProvider = Provider.of<CartProvider>(context, listen: false);
          
          final product = await productProvider.getProductByBarcode(barcode);
          
          if (!context.mounted) return;

          if (product != null) {
            if (product.isInStock) {
              cartProvider.addToCart(product);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${product.name} added to cart')),
              );
            } else {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Product is out of stock')),
                );
              }
            }
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Product not found')),
            );
          }
        },
      ),
    );
  }

  /// Show payment dialog
  void _showPaymentDialog() {
    showDialog(
      context: context,
      builder: (context) => PaymentDialog(
        onPaymentComplete: _processPayment,
      ),
    );
  }

  /// Process payment and complete sale
  void _processPayment(String paymentMethod) async {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final saleProvider = Provider.of<SaleProvider>(context, listen: false);
    final productProvider = Provider.of<ProductProvider>(context, listen: false);

    try {
      // Create sale
      final success = await saleProvider.createSale(
        subtotal: cartProvider.subtotal,
        vatAmount: cartProvider.vatAmount,
        total: cartProvider.grandTotal,
        paymentMethod: paymentMethod,
        cartItems: cartProvider.getCartItemsForSale(0), // saleId will be set in provider
      );

      if (success) {
        // Update product stock
        for (final cartItem in cartProvider.cartItems) {
          final newStock = cartItem.product.stock - cartItem.quantity;
          await productProvider.updateProductStock(cartItem.product.id!, newStock);
        }
        
        if (!context.mounted) return;

        // Clear cart
        cartProvider.clearCart();

        Navigator.of(context).pop(); // Close payment dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sale completed with $paymentMethod')),
        );
      } else {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to complete sale')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  /// Clear cart
  void _clearCart() {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    if (cartProvider.isNotEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Clear Cart'),
          content: const Text('Are you sure you want to clear all items from the cart?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                cartProvider.clearCart();
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Cart cleared')),
                );
              },
              child: const Text('Clear'),
            ),
          ],
        ),
      );
    }
  }

  /// Show edit cart item dialog
  void _showEditCartItemDialog(dynamic cartItem) {
    if (cartItem == null) return;
    
    final quantityController = TextEditingController(text: cartItem.quantity.toString());
    final sellPriceController = TextEditingController(text: cartItem.sellPrice.toString());
    final purchasePriceController = TextEditingController(text: cartItem.purchasePrice.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit ${cartItem.product.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: quantityController,
              decoration: const InputDecoration(labelText: 'Quantity'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: sellPriceController,
              decoration: const InputDecoration(labelText: 'Sale Price (Unit)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: purchasePriceController,
              decoration: const InputDecoration(labelText: 'Purchase Price (Unit)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final quantity = int.tryParse(quantityController.text);
              final sellPrice = double.tryParse(sellPriceController.text);
              final purchasePrice = double.tryParse(purchasePriceController.text);

              if (quantity != null && sellPrice != null && purchasePrice != null) {
                Provider.of<CartProvider>(context, listen: false).updateCartItem(
                  cartItem.product.id!,
                  quantity: quantity,
                  sellPrice: sellPrice,
                  purchasePrice: purchasePrice,
                );
                Navigator.of(context).pop();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invalid input')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
