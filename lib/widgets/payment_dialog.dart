import 'package:flutter/material.dart';

/// Payment Dialog
/// Dialog for selecting payment method and completing sale
class PaymentDialog extends StatefulWidget {
  final Function(String) onPaymentComplete;

  const PaymentDialog({
    super.key,
    required this.onPaymentComplete,
  });

  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  String _selectedPaymentMethod = 'Cash';

  final List<String> _paymentMethods = [
    'Cash',
    'bKash',
    'Nagad',
    'Card',
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select Payment Method'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Choose how the customer will pay:'),
          const SizedBox(height: 16),
          RadioGroup<String>(
            groupValue: _selectedPaymentMethod,
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _selectedPaymentMethod = value;
                });
              }
            },
            child: Column(
              children: _paymentMethods.map((method) => RadioListTile<String>(
                title: Text(method),
                value: method,
              )).toList(),
            ),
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
            widget.onPaymentComplete(_selectedPaymentMethod);
            Navigator.of(context).pop();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
          ),
          child: const Text('Complete Payment'),
        ),
      ],
    );
  }
}
