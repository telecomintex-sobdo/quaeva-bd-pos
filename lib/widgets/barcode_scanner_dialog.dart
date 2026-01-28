import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Barcode Scanner Dialog
/// Dialog for scanning product barcodes using mobile camera
class BarcodeScannerDialog extends StatefulWidget {
  final Function(String) onBarcodeScanned;

  const BarcodeScannerDialog({
    super.key,
    required this.onBarcodeScanned,
  });

  @override
  State<BarcodeScannerDialog> createState() => _BarcodeScannerDialogState();
}

class _BarcodeScannerDialogState extends State<BarcodeScannerDialog> {
  bool _isScanning = true;
  String? _lastScannedBarcode;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: EdgeInsets.zero,
      child: SizedBox(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.green,
              child: Row(
                children: [
                  const Icon(Icons.barcode_reader, color: Colors.white),
                  const SizedBox(width: 8),
                  const Text(
                    'Scan Barcode',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Scanner
            Expanded(
              child: _isScanning
                  ? MobileScanner(
                      onDetect: (capture) {
                        final List<Barcode> barcodes = capture.barcodes;
                        for (final barcode in barcodes) {
                          if (barcode.rawValue != null && 
                              barcode.rawValue != _lastScannedBarcode) {
                            _lastScannedBarcode = barcode.rawValue;
                            _handleBarcodeScanned(barcode.rawValue!);
                            break; // Process only first barcode
                          }
                        }
                      },
                    )
                  : Container(
                      color: Colors.black,
                      child: const Center(
                        child: Text(
                          'Scanner Paused',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
            ),

            // Controls
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isScanning ? _pauseScanning : _resumeScanning,
                      icon: Icon(_isScanning ? Icons.pause : Icons.play_arrow),
                      label: Text(_isScanning ? 'Pause' : 'Resume'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      label: const Text('Close'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleBarcodeScanned(String barcode) {
    // Vibrate if available
    // HapticFeedback.lightImpact(); // Can add haptic feedback
    
    // Show success feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Barcode scanned: $barcode'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );

    // Call callback and close dialog
    widget.onBarcodeScanned(barcode);
    Navigator.of(context).pop();
  }

  void _pauseScanning() {
    setState(() {
      _isScanning = false;
    });
  }

  void _resumeScanning() {
    setState(() {
      _isScanning = true;
      _lastScannedBarcode = null; // Reset to allow re-scanning same barcode
    });
  }
}
