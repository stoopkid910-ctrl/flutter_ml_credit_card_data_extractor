import 'dart:io';

import 'package:camera/camera.dart';
import 'package:card_scanner/pages/result_page.dart';
import 'package:card_scanner/utils/string_utils.dart';
import 'package:card_scanner/widgets/credit_card_widget.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:card_scanner/utils/input_image_from_camera_image.dart';
import 'package:vibration/vibration.dart';

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  CameraController? _controller;
  final TextRecognizer _textRecognizer = TextRecognizer();
  bool _isScanBusy = false;
  bool _isCardFound = false;
  String _cardNumber = "";
  String _expiryDate = "";
  bool _isCameraInitialized = false;

  Future<void> _startScanning() async {
    final status = await Permission.camera.request();
    if (status.isGranted) {
      await _initializeCamera();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Camera permission is required to scan cards.'),
          ),
        );
      }
    }
  }

  Future<void> _stopScanning() async {
    await _controller?.stopImageStream();
    await _controller?.dispose();
    setState(() {
      _controller = null;
      _isCameraInitialized = false;
      _isCardFound = false;
      _cardNumber = "";
      _expiryDate = "";
    });
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;

    _controller = CameraController(
      cameras.first,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    try {
      await _controller!.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
        _controller!.startImageStream(_processImage);
      }
    } catch (e) {
      debugPrint("Camera initialization error: $e");
    }
  }

  Future<void> _processImage(CameraImage image) async {
    if (_isScanBusy || _isCardFound || _controller == null) return;
    _isScanBusy = true;

    try {
      final inputImage = inputImageFromCameraImage(image, _controller!);
      if (inputImage == null) return;

      final recognizedText = await _textRecognizer.processImage(inputImage);

      String? cNum;
      String? cExp;

      final cardRegex = RegExp(r'\b(?:\d[ -]*?){13,16}\b');
      final dateRegex = RegExp(r'\b(0[1-9]|1[0-2])[\/\-](\d{2}|\d{4})\b');

      for (TextBlock block in recognizedText.blocks) {
        for (TextLine line in block.lines) {
          final text = line.text;

          if (cNum == null) {
            final cardMatch = cardRegex.firstMatch(text);
            if (cardMatch != null) {
              String potentialNum = cardMatch
                  .group(0)!
                  .replaceAll(RegExp(r'[^0-9]'), '');
              if (potentialNum.length >= 13 && potentialNum.length <= 16) {
                cNum = potentialNum;
              }
            }
          }

          if (cExp == null) {
            final dateMatch = dateRegex.firstMatch(text);
            if (dateMatch != null) {
              cExp = dateMatch.group(0);
            }
          }
        }
      }

      if (cNum != null && cExp != null) {
        setState(() {
          _isCardFound = true;
        });
        // await _stopScanning();

        _cardNumber = StringUtils.formatCardNumber(cNum);
        _expiryDate = StringUtils.formatExpiryDate(cExp);

        if (await Vibration.hasVibrator()) {
          Vibration.vibrate(duration: 400);
        }
        Future.delayed(const Duration(milliseconds: 800), () async {
          if (mounted && _cardNumber.isNotEmpty && _expiryDate.isNotEmpty) {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) =>
                    ResultPage(
                      cardNumber: _cardNumber,
                      expiryDate: _expiryDate,
                    ),
                transitionDuration: const Duration(milliseconds: 1200),
              ),
            );
            _isScanBusy = false;
            await _stopScanning();
          }
        });
      }
    } catch (e) {
      debugPrint("Error processing image: $e");
    } finally {
      if (!_isCardFound) {
        _isScanBusy = false;
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool showCamera = _isCameraInitialized && _controller != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 700;
            final horizontal = isWide ? (constraints.maxWidth - 560) / 2 : 20.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontal, 12, horizontal, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            "Card Scanner",
                            style: GoogleFonts.manrope(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF17213A),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF1FF),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 14,
                                color: Color(0xFF4B6EF5),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                "Private",
                                style: GoogleFonts.manrope(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF4B6EF5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 38),
                    Text(
                      _isCardFound ? "Card detected" : "Scan your card",
                      style: GoogleFonts.manrope(
                        fontSize: 30,
                        height: 1.12,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF17213A),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _isCardFound
                          ? "Your card details are ready to review."
                          : "Position your card inside the frame. We’ll read the details automatically.",
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        height: 1.5,
                        color: const Color(0xFF7B8496),
                      ),
                    ),
                    const SizedBox(height: 28),
                    if (_isCardFound)
                      Hero(
                        tag: 'scanner',
                        child: Material(
                          type: MaterialType.transparency,
                          child: CreditCardWidget(
                            cardNumber: _cardNumber,
                            expiryDate: _expiryDate,
                          ),
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        height: isWide ? 350 : 330,
                        decoration: BoxDecoration(
                          color: showCamera
                              ? const Color(0xFF111827)
                              : const Color(0xFFEAEFF8),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: showCamera
                                ? const Color(0xFF111827)
                                : const Color(0xFFDDE4EF),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (showCamera)
                              FittedBox(
                                fit: BoxFit.cover,
                                alignment: Alignment.center,
                                child: SizedBox(
                                  width: _controller!.value.previewSize!.height,
                                  height: _controller!.value.previewSize!.width,
                                  child: CameraPreview(_controller!),
                                ),
                              )
                            else
                              Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 82,
                                      height: 82,
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.credit_card_rounded,
                                        size: 38,
                                        color: Color(0xFF4B6EF5),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Text(
                                      "Ready to scan",
                                      style: GoogleFonts.manrope(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF4B5A70),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (showCamera)
                              IgnorePointer(
                                child: CustomPaint(
                                  painter: _ScanFramePainter(),
                                ),
                              ),
                            if (showCamera)
                              Positioned(
                                top: 22,
                                left: 22,
                                right: 22,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.48),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.center_focus_strong_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        "Align card within the frame",
                                        style: GoogleFonts.manrope(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 22),
                    if (!showCamera && !_isCardFound)
                      Row(
                        children: [
                          const Icon(
                            Icons.shield_outlined,
                            size: 18,
                            color: Color(0xFF7B8496),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Card details stay on your device",
                              style: GoogleFonts.manrope(
                                fontSize: 13,
                                color: const Color(0xFF7B8496),
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: showCamera ? _stopScanning : _startScanning,
                      icon: Icon(
                        showCamera
                            ? Icons.stop_circle_outlined
                            : Icons.document_scanner_outlined,
                        size: 21,
                      ),
                      label: Text(
                        showCamera ? "Stop Scanning" : "Start Scanning",
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ScanFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const padding = 24.0;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(padding, size.height * 0.23, size.width - padding * 2,
          size.height * 0.54),
      const Radius.circular(18),
    );
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    final path = Path();
    final r = rect;
    const corner = 34.0;

    path.moveTo(r.left, r.top + corner);
    path.lineTo(r.left, r.top);
    path.lineTo(r.left + corner, r.top);
    path.moveTo(r.right - corner, r.top);
    path.lineTo(r.right, r.top);
    path.lineTo(r.right, r.top + corner);
    path.moveTo(r.right, r.bottom - corner);
    path.lineTo(r.right, r.bottom);
    path.lineTo(r.right - corner, r.bottom);
    path.moveTo(r.left + corner, r.bottom);
    path.lineTo(r.left, r.bottom);
    path.lineTo(r.left, r.bottom - corner);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
