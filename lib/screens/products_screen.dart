import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/product_provider.dart';
import '../models/product.dart';
import '../widgets/product_form_dialog.dart';
import '../widgets/product_card.dart';
import '../widgets/barcode_scanner_dialog.dart';
import 'package:permission_handler/permission_handler.dart';

/// Products Screen
/// Displays and manages products
/// Provides CRUD operations for products
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Product> _displayedProducts = [];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    // Load products when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProductProvider>(context, listen: false).loadProducts();
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _filterProducts();
  }

  void _filterProducts() {
    final query = _searchController.text.toLowerCase();
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    
    if (query.isEmpty) {
      setState(() {
        _displayedProducts = productProvider.products;
      });
    } else {
      setState(() {
        _displayedProducts = productProvider.products
            .where((product) => product.name.toLowerCase().contains(query))
            .toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Scan Barcode',
            onPressed: _openBarcodeScanner,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<ProductProvider>(context, listen: false).refresh();
            },
          ),
        ],
      ),
      body: Consumer<ProductProvider>(
        builder: (context, productProvider, child) {
          // Update displayed products when products change
          if (_displayedProducts.isEmpty && _searchController.text.isEmpty) {
            _displayedProducts = productProvider.products;
          }

          if (productProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (productProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Error: ${productProvider.error}',
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: productProvider.clearError,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return Column(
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

              // Products List
              Expanded(
                child: _displayedProducts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchController.text.isEmpty
                                  ? 'No products yet'
                                  : 'No products found',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                            if (_searchController.text.isEmpty) ...[
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: _showAddProductDialog,
                                icon: const Icon(Icons.add),
                                label: const Text('Add First Product'),
                              ),
                            ],
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          await productProvider.refresh();
                          _filterProducts();
                        },
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _displayedProducts.length,
                          itemBuilder: (context, index) {
                            final product = _displayedProducts[index];
                            return ProductCard(
                              product: product,
                              onEdit: () => _showEditProductDialog(product),
                              onDelete: () => _showDeleteConfirmation(product),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddProductDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  /// Show add product dialog
  void _showAddProductDialog({Product? product}) {
    showDialog(
      context: context,
      builder: (context) => ProductFormDialog(
        product: product,
        onSave: (newProduct) async {
          final productProvider = Provider.of<ProductProvider>(context, listen: false);

          // Check for existing product by barcode
          if (newProduct.barcode != null && newProduct.barcode!.isNotEmpty) {
            final existingProduct = await productProvider.getProductByBarcode(newProduct.barcode!);
            if (existingProduct != null && (product == null || product.id == null)) {
              if (!context.mounted) return;
              _showRestockDialog(existingProduct, newProduct); 
              return;
            }
          }

          // Check for existing product by name
          final existingByName = await productProvider.getProductByName(newProduct.name);
          if (existingByName != null && (product == null || product.id == null)) {
            if (!context.mounted) return;
            _showRestockDialog(existingByName, newProduct); 
            return;
          }

          final success = await productProvider.addProduct(newProduct);
          
          if (!context.mounted) return;

          if (success) {
            _filterProducts(); // Refresh displayed list
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Product added successfully')),
            );
          } else {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(productProvider.error ?? 'Failed to add product')),
            );
          }
        },
      ),
    );
  }

  /// Show edit product dialog
  void _showEditProductDialog(Product product) {
    showDialog(
      context: context,
      builder: (context) => ProductFormDialog(
        product: product,
        onSave: (updatedProduct) async {
          final productProvider = Provider.of<ProductProvider>(context, listen: false);
          final success = await productProvider.updateProduct(updatedProduct);
          
          if (!context.mounted) return;

          if (success) {
            _filterProducts(); // Refresh displayed list
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Product updated successfully')),
            );
          } else {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(productProvider.error ?? 'Failed to update product')),
            );
          }
        },
      ),
    );
  }

  /// Show delete confirmation dialog
  void _showDeleteConfirmation(Product product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Are you sure you want to delete "${product.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final productProvider = Provider.of<ProductProvider>(context, listen: false);
              final success = await productProvider.deleteProduct(product.id!);
              
              if (!context.mounted) return;

              if (success) {
                _filterProducts(); // Refresh displayed list
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Product deleted successfully')),
                );
              } else {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(productProvider.error ?? 'Failed to delete product')),
                );
              }
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
  /// Show restock confirmation dialog
  void _showRestockDialog(Product existingProduct, Product newProduct) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Product Already Exists'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Name: ${existingProduct.name}'),
            const SizedBox(height: 8),
            Text('Current Stock: ${existingProduct.stock}'),
            Text('Adding Stock: ${newProduct.stock}'),
            const Divider(),
            Text('New Total Stock: ${existingProduct.stock + newProduct.stock}', 
                 style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
             // Price Update Info
            Row(
              children: [
                Expanded(child: Text('Current Sell Price:\n৳${existingProduct.sellPrice}')),
                const Icon(Icons.arrow_forward),
                Expanded(child: Text('New Sell Price:\n৳${newProduct.sellPrice}', 
                     style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
              ],
            ),
             const SizedBox(height: 8),
             const Text('(Prices will be updated to new values)', style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
               // Update logic
               existingProduct.stock += newProduct.stock;
               existingProduct.purchasePrice = newProduct.purchasePrice;
               existingProduct.sellPrice = newProduct.sellPrice;
               existingProduct.name = newProduct.name; // Also update name in case it changed
               
               final provider = Provider.of<ProductProvider>(context, listen: false);
               final success = await provider.updateProduct(existingProduct);
               
               if (!context.mounted) return;
               Navigator.of(context).pop(); // Close Restock Dialog
               
               if (success) {
                   Navigator.of(context).pop(); // Close Form Dialog
                   _filterProducts();
                   ScaffoldMessenger.of(context).showSnackBar(
                       const SnackBar(content: Text('Product stock and price updated')),
                   );
               } else {
                   ScaffoldMessenger.of(context).showSnackBar(
                       SnackBar(content: Text('Failed to update: ${provider.error}')),
                   );
               }
            },
            child: const Text('Update & Restock'),
          ),
        ],
      ),
    );
  }

  /// Open barcode scanner for quick add/restock
  Future<void> _openBarcodeScanner() async {
    final status = await Permission.camera.request();
    if (status.isPermanentlyDenied) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Camera Permission'),
          content: const Text(
            'Camera permission is required to scan barcodes. Please enable it in settings.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => openAppSettings(),
              child: const Text('Settings'),
            ),
          ],
        ),
      );
      return;
    }

    if (status.isDenied) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera permission is required')),
      );
      return;
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => BarcodeScannerDialog(
        onBarcodeScanned: (barcode) async {
          final productProvider = Provider.of<ProductProvider>(context, listen: false);
          final existingProduct = await productProvider.getProductByBarcode(barcode);

          if (!mounted) return;

          // Open add product dialog with pre-filled barcode and details if found
          _showAddProductDialog(
            product: existingProduct != null 
                ? Product(
                    name: existingProduct.name,
                    barcode: existingProduct.barcode,
                    purchasePrice: existingProduct.purchasePrice,
                    sellPrice: existingProduct.sellPrice,
                    stock: 0, // Default to 0 added stock
                  )
                : Product(
                    name: '',
                    barcode: barcode,
                    purchasePrice: 0,
                    sellPrice: 0,
                    stock: 0,
                  ),
          );
        },
      ),
    );
  }
}
