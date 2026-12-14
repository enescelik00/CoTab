import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../l10n/app_localizations.dart';
import '../utils/invite_code.dart';

// Opens the camera and reads the QR code of a group invite.
// Closes and returns the invite code ('K7M2QX') as soon as a CoTab QR
// code is seen. Other QR codes are ignored with a short message.
class ScanInviteScreen extends StatefulWidget {
  const ScanInviteScreen({super.key});

  @override
  State<ScanInviteScreen> createState() => _ScanInviteScreenState();
}

class _ScanInviteScreenState extends State<ScanInviteScreen> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  // The camera sees the same code many times per second; we only want to
  // close the screen once.
  bool _isDone = false;
  // The last wrong code, so its message is not shown again and again.
  String? _lastWrongText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isDone) {
      return;
    }

    for (final barcode in capture.barcodes) {
      final text = barcode.rawValue;
      if (text == null) {
        continue;
      }

      final code = inviteCodeFromQrText(text);
      if (code != null) {
        _isDone = true;
        Navigator.pop(context, code);
        return;
      }

      if (text != _lastWrongText) {
        _lastWrongText = text;
        final texts = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(texts.scanInviteWrongCode)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(texts.scanInviteTitle)),
      body: Column(
        children: [
          Expanded(
            child: MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              errorBuilder: (context, error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    texts.scanInviteCameraError,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(texts.scanInviteHint, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}
