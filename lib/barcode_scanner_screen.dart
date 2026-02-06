import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  late MobileScannerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Сканирование штрих-кода')),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (result) async {
              final barcode = result.barcodes.first.rawValue;
              if (barcode != null) {
                await _controller.stop();
                if (context.mounted) {
                  Navigator.of(context).pop(barcode);
                }
              }
            },
            onDetectError: (error, stackTrace) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('Ошибка: $error')));
            },
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 32.0),
              child: ElevatedButton(
                onPressed: () async {
                  await _controller.stop();
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
                child: const Text('Отмена'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
