import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../models/expense.dart';
import '../widgets/expense_form_dialog.dart';
import '../services/backup_service.dart';
import '../services/restore_service.dart';
import 'package:file_picker/file_picker.dart';

/// Settings Screen
/// Manages app settings, VAT configuration, and expenses
/// Provides configuration options for the POS system
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late TextEditingController _shopNameController;
  late TextEditingController _shopAddressController;
  late TextEditingController _shopPhoneController;
  String _shopLogoPath = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _initializeControllers();
    _loadSettings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _shopNameController.dispose();
    _shopAddressController.dispose();
    _shopPhoneController.dispose();
    super.dispose();
  }

  void _initializeControllers() {
    final settingsProvider = Provider.of<SettingsProvider>(context, listen: false);
    _shopNameController = TextEditingController(text: settingsProvider.shopName);
    _shopAddressController = TextEditingController(text: settingsProvider.shopAddress);
    _shopPhoneController = TextEditingController(text: settingsProvider.shopPhone);
    _shopLogoPath = settingsProvider.shopLogoPath;
  }

  void _loadSettings() async {
    await Provider.of<SettingsProvider>(context, listen: false).loadSettings();
    if (!context.mounted) return;
    await Provider.of<SettingsProvider>(context, listen: false).loadExpenses();
    if (!context.mounted) return;
    _updateControllers();
  }

  void _updateControllers() {
    final settingsProvider = Provider.of<SettingsProvider>(context, listen: false);
    _shopNameController.text = settingsProvider.shopName;
    _shopAddressController.text = settingsProvider.shopAddress;
    _shopPhoneController.text = settingsProvider.shopPhone;
    setState(() {
      _shopLogoPath = settingsProvider.shopLogoPath;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.store), text: 'Shop'),
            Tab(icon: Icon(Icons.percent), text: 'VAT'),
            Tab(icon: Icon(Icons.receipt_long), text: 'Expenses'),
            Tab(icon: Icon(Icons.backup), text: 'Backup'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildShopSettings(),
          _buildVATSettings(),
          _buildExpensesTab(),
          _buildBackupTab(),
        ],
      ),
    );
  }

  /// Build shop settings tab
  Widget _buildShopSettings() {
    return Consumer<SettingsProvider>(
      builder: (context, settingsProvider, child) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Shop Information
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shop Information',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Shop Name
                      TextFormField(
                        controller: _shopNameController,
                        decoration: const InputDecoration(
                          labelText: 'Shop Name',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.store),
                          suffixIcon: Icon(Icons.edit),
                        ),
                        onFieldSubmitted: (value) {
                          settingsProvider.saveShopName(value);
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      // Shop Address
                      TextFormField(
                        controller: _shopAddressController,
                        decoration: const InputDecoration(
                          labelText: 'Shop Address',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.location_on),
                          suffixIcon: Icon(Icons.edit),
                        ),
                        maxLines: 2,
                        onFieldSubmitted: (value) {
                          settingsProvider.saveShopAddress(value);
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      // Shop Phone
                      TextFormField(
                        controller: _shopPhoneController,
                        decoration: const InputDecoration(
                          labelText: 'Shop Phone',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.phone),
                          suffixIcon: Icon(Icons.edit),
                        ),
                        keyboardType: TextInputType.phone,
                        onFieldSubmitted: (value) {
                          settingsProvider.saveShopPhone(value);
                        },
                      ),
                      const SizedBox(height: 16),

                      // Shop Logo / App Icon
                      const Text(
                        'Shop Logo / App Icon',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Column(
                          children: [
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey[300]!),
                              ),
                              child: _shopLogoPath.isNotEmpty
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(11),
                                      child: kIsWeb
                                          ? Image.network(_shopLogoPath, fit: BoxFit.cover)
                                          : Image.file(File(_shopLogoPath), fit: BoxFit.cover),
                                    )
                                  : Icon(Icons.add_a_photo, size: 40, color: Colors.grey[400]),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: _pickShopLogo,
                                  icon: const Icon(Icons.image),
                                  label: const Text('Pick Logo'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                                if (_shopLogoPath.isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        _shopLogoPath = '';
                                      });
                                    },
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    label: const Text('Remove', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      
                      // Save Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            await settingsProvider.updateShopInfo(
                              name: _shopNameController.text.trim(),
                              address: _shopAddressController.text.trim(),
                              phone: _shopPhoneController.text.trim(),
                              logoPath: _shopLogoPath,
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Shop information saved successfully')),
                            );
                          },
                          icon: const Icon(Icons.save),
                          label: const Text('Save Shop Information'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // About Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'About',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const ListTile(
                        leading: Icon(Icons.info),
                        title: Text('Quaeva BD'),
                        subtitle: Text('Version 1.0.0'),
                      ),
                      const ListTile(
                        leading: Icon(Icons.description),
                        title: Text('Point of Sale System'),
                        subtitle: Text('For small retail shops in Bangladesh'),
                      ),
                      const ListTile(
                        leading: Icon(Icons.currency_exchange),
                        title: Text('Currency'),
                        subtitle: Text('Bangladeshi Taka (BDT)'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Pick shop logo using file picker
  Future<void> _pickShopLogo() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _shopLogoPath = result.files.single.path!;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e')),
      );
    }
  }

  /// Build VAT settings tab
  Widget _buildVATSettings() {
    return Consumer<SettingsProvider>(
      builder: (context, settingsProvider, child) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // VAT Configuration
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'VAT Configuration',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // VAT Enable/Disable
                      SwitchListTile(
                        title: const Text('Enable VAT'),
                        subtitle: const Text('Apply VAT to all sales'),
                        value: settingsProvider.vatEnabled,
                        onChanged: (value) {
                          settingsProvider.saveVatEnabled(value);
                        },
                        activeThumbColor: Colors.green,
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // VAT Percentage
                      if (settingsProvider.vatEnabled) ...[
                        Text(
                          'VAT Percentage: ${settingsProvider.vatPercentage.toStringAsFixed(1)}%',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Slider(
                          value: settingsProvider.vatPercentage,
                          min: 0,
                          max: 25,
                          divisions: 25,
                          label: '${settingsProvider.vatPercentage.toStringAsFixed(1)}%',
                          onChanged: (value) {
                            settingsProvider.saveVatPercentage(value);
                          },
                          activeColor: Colors.green,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Standard VAT rate for Bangladesh is 15%',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // VAT Information
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'VAT Information',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const ListTile(
                        leading: Icon(Icons.info_outline),
                        title: Text('Current VAT Status'),
                        subtitle: Text('VAT is currently applied to all sales when enabled'),
                      ),
                      const ListTile(
                        leading: Icon(Icons.calculate),
                        title: Text('VAT Calculation'),
                        subtitle: Text('VAT is calculated on the subtotal amount'),
                      ),
                      const ListTile(
                        leading: Icon(Icons.receipt),
                        title: Text('Receipt Display'),
                        subtitle: Text('VAT amount is shown separately on receipts'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Build expenses tab
  Widget _buildExpensesTab() {
    return Consumer<SettingsProvider>(
      builder: (context, settingsProvider, child) {
        return Column(
          children: [
            // Summary Card
            Container(
              padding: const EdgeInsets.all(16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.money_off, color: Colors.red, size: 32),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Expenses',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '৳${settingsProvider.getTotalExpensesAmount().toStringAsFixed(2)}',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            // Expenses List
            Expanded(
              child: settingsProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : settingsProvider.expenses.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No expenses recorded',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: _showAddExpenseDialog,
                                icon: const Icon(Icons.add),
                                label: const Text('Add First Expense'),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: settingsProvider.expenses.length,
                          itemBuilder: (context, index) {
                            final expense = settingsProvider.expenses[index];
                            return _buildExpenseCard(expense, settingsProvider);
                          },
                        ),
            ),
          ],
        );
      },
    );
  }

  /// Build expense card
  Widget _buildExpenseCard(Expense expense, SettingsProvider settingsProvider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.red,
          child: Icon(
            Icons.money_off,
            color: Colors.white,
            size: 20,
          ),
        ),
        title: Text(expense.title),
        subtitle: Text(expense.formattedDateTime),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              expense.formattedAmount,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red,
                fontSize: 16,
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  _showEditExpenseDialog(expense);
                } else if (value == 'delete') {
                  _showDeleteConfirmation(expense, settingsProvider);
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
        onTap: () => _showEditExpenseDialog(expense),
      ),
    );
  }

  /// Show add expense dialog
  void _showAddExpenseDialog() {
    showDialog(
      context: context,
      builder: (context) => ExpenseFormDialog(
        onSave: (expense) async {
          final success = await Provider.of<SettingsProvider>(context, listen: false)
              .addExpense(expense);
          
          if (!context.mounted) return;

          if (success) {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Expense added successfully')),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Failed to add expense')),
            );
          }
        },
      ),
    );
  }

  /// Show edit expense dialog
  void _showEditExpenseDialog(Expense expense) {
    showDialog(
      context: context,
      builder: (context) => ExpenseFormDialog(
        expense: expense,
        onSave: (updatedExpense) async {
          final success = await Provider.of<SettingsProvider>(context, listen: false)
              .updateExpense(updatedExpense);
          
          if (!context.mounted) return;

          if (success) {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Expense updated successfully')),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Failed to update expense')),
            );
          }
        },
      ),
    );
  }

  /// Show delete confirmation dialog
  void _showDeleteConfirmation(Expense expense, SettingsProvider settingsProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Expense'),
        content: Text('Are you sure you want to delete "${expense.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final success = await settingsProvider.deleteExpense(expense.id!);
              
              if (!context.mounted) return;

              if (success) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Expense deleted successfully')),
                );
              } else {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Failed to delete expense')),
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

  /// Build backup and restore tab
  Widget _buildBackupTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Backup Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.backup, color: Colors.green, size: 28),
                      const SizedBox(width: 8),
                      Text(
                        'Backup Data',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Create a backup of all your POS data including products, sales, and expenses. You can choose to save to app directory or select a custom location.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _createBackup(),
                      icon: const Icon(Icons.cloud_upload),
                      label: const Text('Create Backup'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _createBackupWithCustomPath(),
                      icon: const Icon(Icons.folder_open),
                      label: const Text('Choose Backup Location'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Restore Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.restore, color: Colors.orange, size: 28),
                      const SizedBox(width: 8),
                      Text(
                        'Restore Data',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Restore your POS data from a previous backup. This will replace all current data.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '⚠️ Warning: This action cannot be undone and will delete all current data.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _restoreBackup(),
                      icon: const Icon(Icons.cloud_download),
                      label: const Text('Restore from Backup'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Backup History Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.history, color: Colors.blue, size: 28),
                      const SizedBox(width: 8),
                      Text(
                        'Backup History',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (kIsWeb)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          'Backup history is not available on the web. Your backups are downloaded directly to your computer.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    FutureBuilder<List<File>>(
                      future: BackupService.getBackupFiles(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        
                        if (!snapshot.hasData || snapshot.data!.isEmpty) {
                          return Text(
                            'No backup files found',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey,
                            ),
                          );
                        }

                        final backupFiles = snapshot.data!;
                        return Column(
                          children: backupFiles.map((file) {
                            final fileName = file.path.split('/').last;
                            return ListTile(
                              leading: const Icon(Icons.description, color: Colors.blue),
                              title: Text(fileName),
                              subtitle: Text(
                                'Size: ${(file.lengthSync() / 1024).toStringAsFixed(1)} KB',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.share, color: Colors.green),
                                    onPressed: () => _shareBackup(file.path),
                                    tooltip: 'Share Backup',
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () => _deleteBackup(file.path, fileName),
                                    tooltip: 'Delete Backup',
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Create backup with progress indicator
  Future<void> _createBackup() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Creating backup...'),
          ],
        ),
      ),
    );

    try {
      final backupPath = await BackupService.createBackup();
      
      if (!mounted) return;

      Navigator.of(context).pop(); // Close progress dialog
      
      if (backupPath != null) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(backupPath == 'downloaded' ? 'Download Started' : 'Backup Created'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(backupPath == 'downloaded' 
                  ? 'Your backup file is being downloaded to your browser\'s downloads folder.' 
                  : 'Backup created successfully!'),
                if (backupPath != 'downloaded') ...[
                  const SizedBox(height: 8),
                  Text('File: ${backupPath.split('/').last}'),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
              if (backupPath != 'downloaded')
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    BackupService.shareBackup(backupPath);
                  },
                  child: const Text('Share'),
                ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to create backup. Check console for details.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop(); // Close progress dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error creating backup: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  /// Create backup with custom path selection
  Future<void> _createBackupWithCustomPath() async {
    print('Custom backup button pressed');
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Creating backup...'),
          ],
        ),
      ),
    );

    try {
      print('Calling BackupService.createBackupWithCustomPath()');
      final backupPath = await BackupService.createBackupWithCustomPath();
      print('Backup service returned: $backupPath');
      
      if (mounted) {
        Navigator.of(context).pop(); // Close progress dialog
        
        if (backupPath != null) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(backupPath == 'downloaded' ? 'Download Started' : 'Backup Created'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(backupPath == 'downloaded' 
                    ? 'Your backup file is being downloaded to your browser\'s downloads folder.' 
                    : 'Backup created successfully!'),
                  if (backupPath != 'downloaded') ...[
                    const SizedBox(height: 8),
                    Text('File: ${backupPath.split('/').last}'),
                    const SizedBox(height: 8),
                    Text('Location: $backupPath'),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
                if (backupPath != 'downloaded')
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      BackupService.shareBackup(backupPath);
                    },
                    child: const Text('Share'),
                  ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to create backup. Check console for details.'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      print('Exception in _createBackupWithCustomPath: $e');
      if (!mounted) return;
      Navigator.of(context).pop(); // Close progress dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error creating backup: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  /// Restore backup with confirmation and progress
  Future<void> _restoreBackup() async {
    final backupPath = await RestoreService.pickBackupFile();
    
    if (backupPath == null) return;

    // Validate backup file first
    final validation = await RestoreService.validateBackupFile(backupPath);
    
    if (!validation['isValid']) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Invalid Backup File'),
            content: Text(validation['error'] ?? 'Unknown error'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    // Show backup preview
    final backupInfo = validation['backupInfo'] as Map<String, dynamic>;
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Backup Info:'),
            const SizedBox(height: 8),
            Text('• Version: ${backupInfo['version']}'),
            Text('• Created: ${backupInfo['created_at']}'),
            Text('• Products: ${backupInfo['products_count']}'),
            Text('• Sales: ${backupInfo['sales_count']}'),
            Text('• Expenses: ${backupInfo['expenses_count']}'),
            const SizedBox(height: 16),
            const Text(
              '⚠️ This will replace all current data. Continue?',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Show progress dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Restoring backup...'),
          ],
        ),
      ),
    );

    try {
      final success = await RestoreService.restoreFromBackup(backupPath);
      
      if (mounted) {
        Navigator.of(context).pop(); // Close progress dialog
        
        if (success) {
          // Refresh providers to reload data
          if (mounted) {
            context.read<SettingsProvider>().loadExpenses();
            // You may need to refresh other providers here too
          }
          
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Restore Complete'),
              content: const Text('Data restored successfully! The app will now refresh.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to restore backup'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Close progress dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error restoring backup: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Share backup file
  Future<void> _shareBackup(String filePath) async {
    try {
      await BackupService.shareBackup(filePath);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sharing backup: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Delete backup file
  Future<void> _deleteBackup(String filePath, String fileName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Backup'),
        content: Text('Are you sure you want to delete "$fileName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final success = await BackupService.deleteBackup(filePath);
      
      if (mounted) {
        setState(() {}); // Refresh the backup list
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: success 
                ? const Text('Backup deleted successfully')
                : const Text('Failed to delete backup'),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting backup: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
