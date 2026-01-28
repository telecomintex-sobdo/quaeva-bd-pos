# Quaeva BD - Mobile Point of Sale App

A complete Point of Sale (POS) mobile application built with Flutter for small retail shops in Bangladesh.

## 🇧🇩 Bangladesh Business Features

- **Currency**: BDT (৳) - Bangladeshi Taka
- **Default VAT**: 15% (configurable)
- **Payment Methods**: Cash, bKash, Nagad, Card
- **Offline Support**: Works completely offline with local SQLite database
- **Barcode Scanner**: Scan products using mobile camera
- **Thermal Printer**: Bluetooth thermal printer support

## 📱 Features

### 🛒 Point of Sale (POS)
- Product selection with search
- Shopping cart management
- Real-time VAT calculation
- Multiple payment methods
- Automatic stock management

### 📦 Product Management
- Add/Edit/Delete products
- Barcode support
- Stock tracking
- Search functionality
- Purchase and sell price management

### 📊 Sales & Reports
- Sales history with filtering
- Daily/weekly/monthly reports
- Payment method analytics
- Detailed sale information

### ⚙️ Settings & Configuration
- Shop information management
- VAT configuration (enable/disable, percentage)
- Expense tracking
- Customizable settings

### 🖨️ Printing
- Bluetooth thermal printer support
- Receipt printing with:
  - Shop name and details
  - Date and time
  - Product list
  - VAT breakdown
  - Payment method

## 🏗️ Architecture

**Simple Beginner-Friendly Architecture**
- **State Management**: Provider pattern
- **Database**: SQLite with sqflite
- **Structure**: Clean folder organization
- **Code Style**: Beginner-friendly with clear comments

### Project Structure
```
lib/
├── main.dart                 # App entry point
├── db/
│   └── database_helper.dart  # SQLite database operations
├── models/                   # Data models
│   ├── product.dart
│   ├── sale.dart
│   ├── sale_item.dart
│   ├── expense.dart
│   └── cart_item.dart
├── providers/                # State management
│   ├── product_provider.dart
│   ├── cart_provider.dart
│   ├── sale_provider.dart
│   └── settings_provider.dart
├── screens/                  # UI screens
│   ├── home_screen.dart
│   ├── pos_screen.dart
│   ├── products_screen.dart
│   ├── sales_history_screen.dart
│   └── settings_screen.dart
├── widgets/                  # Reusable widgets
│   ├── product_card.dart
│   ├── product_form_dialog.dart
│   ├── cart_item_card.dart
│   ├── payment_dialog.dart
│   ├── barcode_scanner_dialog.dart
│   └── expense_form_dialog.dart
└── utils/                    # Utility functions
```

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (latest stable)
- Android Studio or VS Code
- Android device/emulator for testing
- For Windows: Enable Developer Mode

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd bangladesh-pos
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   # For Android
   flutter run

   # For Windows (requires Developer Mode)
   flutter run -d windows

   # For Web
   flutter run -d chrome
   ```

### Windows Setup
Enable Developer Mode:
```cmd
start ms-settings:developers
```

## 📋 Database Schema

### Products Table
- `id` - Primary key
- `name` - Product name
- `barcode` - Barcode (optional)
- `purchase_price` - Purchase price
- `sell_price` - Selling price
- `stock` - Current stock

### Sales Table
- `id` - Primary key
- `date` - Sale date/time
- `subtotal` - Subtotal amount
- `vat_amount` - VAT amount
- `total` - Total amount
- `payment_method` - Payment method used

### Sale Items Table
- `id` - Primary key
- `sale_id` - Foreign key to sales
- `product_id` - Foreign key to products
- `quantity` - Quantity sold
- `price` - Unit price at time of sale

### Expenses Table
- `id` - Primary key
- `title` - Expense title
- `amount` - Expense amount
- `date` - Expense date

## 🔧 Configuration

### VAT Settings
- Default: 15% (Bangladesh standard)
- Can be enabled/disabled
- Adjustable percentage (0-25%)

### Shop Information
- Shop name
- Address
- Phone number

### Payment Methods
- Cash
- bKash
- Nagad
- Card

## 🖨️ Printer Setup

### Supported Printers
- Bluetooth thermal printers compatible with `blue_thermal_printer`
- Most ESC/POS compatible printers

### Setup Instructions
1. Enable Bluetooth on device
2. Pair with thermal printer
3. Select printer from app settings
4. Test print receipt

## 📱 Permissions Required

### Android
- `CAMERA` - For barcode scanning
- `BLUETOOTH` - For printer connectivity
- `BLUETOOTH_ADMIN` - For printer management
- `INTERNET` - (Optional, for future features)

## 🐛 Troubleshooting

### Common Issues

1. **Build Error on Windows**
   - Enable Developer Mode
   - Run: `start ms-settings:developers`

2. **Barcode Scanner Not Working**
   - Check camera permissions
   - Ensure good lighting
   - Hold barcode steady

3. **Printer Not Connecting**
   - Ensure Bluetooth is enabled
   - Check printer is paired
   - Verify printer compatibility

4. **Database Issues**
   - Clear app data if needed
   - Restart app
   - Check storage permissions

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Commit changes
4. Push to branch
5. Create Pull Request

## 📄 License

This project is licensed under the MIT License.

## 📞 Support

For support and questions:
- Create an issue in the repository
- Check troubleshooting guide
- Review documentation

## 🎯 Future Enhancements

- [ ] Cloud sync support
- [ ] Multiple user accounts
- [ ] Advanced reporting
- [ ] Inventory alerts
- [ ] Customer management
- [ ] Supplier management
- [ ] GST tax support
- [ ] Multi-language support

---

**Built with ❤️ for Bangladesh small businesses**
