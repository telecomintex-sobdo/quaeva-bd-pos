import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/sale_provider.dart';
import '../providers/product_provider.dart';
import '../models/sale.dart';

/// Sales History Screen
/// Displays list of sales transactions
/// Provides filtering and detailed view options
class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  DateTime? _startDate;
  DateTime? _endDate;
  String _filterType = 'all'; // all, today, week, month, custom

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  Future<void> _loadSales() async {
    await Provider.of<SaleProvider>(context, listen: false).loadSales();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSales,
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: Consumer<SaleProvider>(
        builder: (context, saleProvider, child) {
          if (saleProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (saleProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Error: ${saleProvider.error}',
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: saleProvider.clearError,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final sales = _getFilteredSales(saleProvider.sales);

          return Column(
            children: [
              // Summary Cards
              _buildSummaryCards(saleProvider, sales),
              
              // Sales List
              Expanded(
                child: sales.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.receipt_long,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No sales found',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () async => await _loadSales(),
                        child: ListView.builder(
                          itemCount: sales.length,
                          itemBuilder: (context, index) {
                            final sale = sales[index];
                            return _buildSaleCard(sale);
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Build summary cards showing sales statistics
  Widget _buildSummaryCards(SaleProvider saleProvider, List<Sale> filteredSales) {
    final totalAmount = saleProvider.getTotalSalesAmount(salesList: filteredSales);
    final salesCount = saleProvider.getSalesCount(salesList: filteredSales);
    final totalProfit = filteredSales.fold(0.0, (sum, sale) => sum + sale.profit);

    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _buildSummaryCard(
              'Sales Count',
              '$salesCount',
              Icons.receipt,
              Colors.blue,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildSummaryCard(
              'Total Amount',
              '৳${totalAmount.toStringAsFixed(2)}',
              Icons.money,
              Colors.green,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildSummaryCard(
              'Total Profit',
              '৳${totalProfit.toStringAsFixed(2)}',
              Icons.trending_up,
              Colors.orange,
            ),
          ),
        ],
      ),
    );
  }

  /// Build individual summary card
  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build sale card for list display
  Widget _buildSaleCard(Sale sale) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.green,
          child: Icon(
            Icons.receipt,
            color: Colors.white,
            size: 20,
          ),
        ),
        title: Text(
          'Sale #${sale.id}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(sale.formattedDateTime),
            Text('Payment: ${sale.paymentMethod}'),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              sale.formattedTotal,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.green,
                fontSize: 16,
              ),
            ),
            if (sale.vatAmount > 0)
              Text(
                'VAT: ${sale.formattedVatAmount}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
          ],
        ),
        onTap: () => _showSaleDetails(sale),
      ),
    );
  }

  /// Get filtered sales based on selected filter
  List<Sale> _getFilteredSales(List<Sale> allSales) {
    final now = DateTime.now();
    
    switch (_filterType) {
      case 'today':
        final today = DateTime(now.year, now.month, now.day);
        final tomorrow = today.add(const Duration(days: 1));
        return allSales.where((sale) => 
          sale.date.isAfter(today) && sale.date.isBefore(tomorrow)
        ).toList();
        
      case 'week':
        final weekAgo = now.subtract(const Duration(days: 7));
        return allSales.where((sale) => sale.date.isAfter(weekAgo)).toList();
        
      case 'month':
        final monthAgo = now.subtract(const Duration(days: 30));
        return allSales.where((sale) => sale.date.isAfter(monthAgo)).toList();
        
      case 'custom':
        if (_startDate != null && _endDate != null) {
          return allSales.where((sale) => 
            sale.date.isAfter(_startDate!) && sale.date.isBefore(_endDate!)
          ).toList();
        }
        return allSales;
        
      default:
        return allSales;
    }
  }

  /// Show filter dialog
  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Sales'),
        content: StatefulBuilder(
          builder: (context, setDialogState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Filter Type Selection
                const Text('Select filter type:'),
                const SizedBox(height: 16),
                RadioGroup<String>(
                  groupValue: _filterType,
                  onChanged: (value) {
                    setDialogState(() {
                      _filterType = value!;
                    });
                  },
                  child: Column(
                    children: ['all', 'today', 'week', 'month', 'custom'].map((type) {
                      String label = type[0].toUpperCase() + type.substring(1);
                      if (type == 'all') label = 'All Sales';
                      return RadioListTile<String>(
                        title: Text(label),
                        value: type,
                      );
                    }).toList(),
                  ),
                ),
                
                // Custom Date Range
                if (_filterType == 'custom') ...[
                  const SizedBox(height: 16),
                  const Text('Custom Date Range:'),
                  const SizedBox(height: 8),
                  ListTile(
                    title: Text(_startDate != null 
                      ? 'From: ${DateFormat('yyyy-MM-dd').format(_startDate!)}'
                      : 'Select Start Date'),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _startDate ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (date != null) {
                        setDialogState(() {
                          _startDate = date;
                        });
                      }
                    },
                  ),
                  ListTile(
                    title: Text(_endDate != null 
                      ? 'To: ${DateFormat('yyyy-MM-dd').format(_endDate!)}'
                      : 'Select End Date'),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _endDate ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (date != null) {
                        setDialogState(() {
                          _endDate = date;
                        });
                      }
                    },
                  ),
                ],
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              setState(() {}); // Rebuild with new filter
              Navigator.of(context).pop();
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  /// Show sale details dialog
  void _showSaleDetails(Sale sale) async {
    final saleProvider = Provider.of<SaleProvider>(context, listen: false);
    final saleItems = await saleProvider.getSaleItems(sale.id!);
    
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Sale #${sale.id} Details'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sale Information
              Text('Date: ${sale.formattedDateTime}'),
              Text('Payment Method: ${sale.paymentMethod}'),
              const Divider(),
              
              // Sale Items
              const Text('Items:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...saleItems.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(item.productName ?? 'Product #${item.productId}')),
                    Text('${item.quantity} x ৳${item.price.toStringAsFixed(2)}'),
                    Text('৳${item.totalPrice.toStringAsFixed(2)}'),
                  ],
                ),
              )),
              
              const Divider(),
              
              // Totals
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Subtotal:'),
                  Text(sale.formattedSubtotal),
                ],
              ),
              if (sale.vatAmount > 0) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('VAT:'),
                    Text(sale.formattedVatAmount),
                  ],
                ),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    sale.formattedTotal,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          // Delete Button
          TextButton(
            onPressed: () => _deleteSale(sale.id!),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
          
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  /// Delete sale confirmation and execution
  void _deleteSale(int saleId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Sale'),
        content: const Text(
          'Are you sure you want to delete this sale? This will restore the stock of the items sold.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Get providers
              final saleProvider = Provider.of<SaleProvider>(context, listen: false);
              final productProvider = Provider.of<ProductProvider>(context, listen: false);
              
              // Perform delete
              final success = await saleProvider.deleteSale(saleId, productProvider);
              
              if (!context.mounted) return;
              
              // Close confirmation dialog
              Navigator.of(context).pop();
              
              if (success) {
                // Close details dialog
                Navigator.of(context).pop();
                
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sale deleted and stock restored')),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to delete sale: ${saleProvider.error}')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
