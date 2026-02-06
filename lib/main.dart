import 'package:codeswap/barcode_scanner_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:photo_manager/photo_manager.dart';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zxing_widget/zxing_widget.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const CodeSwapApp());
}

class CodeSwapApp extends StatelessWidget {
  const CodeSwapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodeSwap',
      themeMode: ThemeMode.system,
      theme: ThemeData.light(useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      home: const ScannerScreen(),
    );
  }
}

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  String _scannedData = '';
  bool _isScanning = false;

  Future<void> _scanBarcode() async {
    setState(() {
      _isScanning = true;
    });

    try {
      final result = await Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => const BarcodeScannerScreen()),
      );

      if (result != null && result is String) {
        setState(() {
          _scannedData = result;
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Сканирование отменено')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
      }
    } finally {
      setState(() {
        _isScanning = false;
      });
    }
  }

  Future<void> _saveDataMatrix() async {
    if (_scannedData.isNotEmpty) {
      final boundary =
          _dmKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;

      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 3.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        final pngBytes = byteData?.buffer.asUint8List();

        if (pngBytes != null) {
          try {
            final asset = await PhotoManager.editor.saveImage(
              Uint8List.fromList(pngBytes),
              filename:
                  'codeswap_image_qr_${DateTime.now().millisecondsSinceEpoch}.png',
              title: 'Saved data-matrix image',
              desc: 'Data-matrix image from scanned barcode',
            );

            if (await asset.exists) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Data-matrix сохранён в галерее'),
                  ),
                );
              }
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
            }
          }
        }
      }
    }
  }

  final GlobalKey _dmKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("CodeSwap"), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: _isScanning ? null : _scanBarcode,
              icon: const Icon(Icons.barcode_reader),
              label: Text(
                _isScanning ? 'Сканирование...' : 'Сканировать штрих-код',
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16.0),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 30),

            GestureDetector(
              onDoubleTap: () => _copyToClipboard(_scannedData),
              onLongPress: () => _copyToClipboard(_scannedData),
              child: Text(
                _scannedData.isEmpty
                    ? 'Отсканируйте штрих-код'
                    : 'Данные: $_scannedData',
                textAlign: TextAlign.center,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16.0,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 20),

            _scannedData.isNotEmpty
                ? AspectRatio(
                    aspectRatio: 1.0,
                    child: RepaintBoundary(
                      key: _dmKey,
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: DataMatrixPainter(
                          _scannedData,
                          padding: 10.0,
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                        ),
                      ),
                    ),
                  )
                : const SizedBox(height: 0.0),
            const SizedBox(height: 20.0),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: _saveDataMatrix,
                  icon: const Icon(Icons.download),
                  label: const Text('Сохранить'),
                ),
                ElevatedButton.icon(
                  onPressed: _shareDataMatrix,
                  icon: const Icon(Icons.share),
                  label: const Text('Поделиться'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future _copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Данные скопированы в буфер обмена')),
      );
    }
  }

  Future _shareDataMatrix() async {
    final boundary =
        _dmKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;

    if (boundary != null) {
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData?.buffer.asUint8List();

      if (pngBytes != null) {
        try {
          final file = XFile.fromData(
            pngBytes,
            mimeType: 'image/png',
            name: 'datamatrix.png',
          );
          await SharePlus.instance.share(
            ShareParams(
              files: [file],
              previewThumbnail: file,
              text: 'Смотрите мой DataMatrix код!',
              subject: 'DataMatrix из приложения CodeSnap',
              title: 'Поделиться DataMatrix кодом',
            ),
          );
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Ошибка при шаринге: $e')));
          }
        }
      }
    }
  }
}
