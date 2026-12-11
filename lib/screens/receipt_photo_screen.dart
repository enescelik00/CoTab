import 'dart:io';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

// Shows the receipt photo of an expense on the whole screen.
// The photo can be zoomed with two fingers.
class ReceiptPhotoScreen extends StatelessWidget {
  // The receipt image on this phone.
  final String path;

  const ReceiptPhotoScreen({super.key, required this.path});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(texts.receiptPhotoTitle)),
      body: InteractiveViewer(
        maxScale: 5,
        child: Center(
          child: Image.file(
            File(path),
            errorBuilder: (context, error, stackTrace) => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                texts.receiptPhotoMissing,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
