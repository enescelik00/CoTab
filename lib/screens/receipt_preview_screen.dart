import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_localizations.dart';
import '../models/group.dart';
import '../services/receipt_ocr_service.dart';
import '../utils/receipt_parser.dart';
import 'receipt_review_screen.dart';

// Second step of receipt scanning: shows the photo and reads its text.
// When text was found, the receipt check screen opens with what was read.
// The raw text stays here (folded) so the team can copy it for tests.
// Returns true when an expense was saved.
class ReceiptPreviewScreen extends StatefulWidget {
  final XFile photo;
  // For tests: reads the text without the line positions.
  final Future<String> Function(String)? readText;
  // For tests: reads the lines with their positions.
  final Future<List<OcrLine>> Function(String)? readLines;
  final bool fromGallery;
  // The group data for the expense form (see ReceiptCameraScreen).
  final Group? group;
  final List<Map<String, Object?>> members;
  final String? currentUserId;

  const ReceiptPreviewScreen({
    super.key,
    required this.photo,
    this.readText,
    this.readLines,
    this.fromGallery = false,
    this.group,
    this.members = const [],
    this.currentUserId,
  });

  @override
  State<ReceiptPreviewScreen> createState() => _ReceiptPreviewScreenState();
}

class _ReceiptPreviewScreenState extends State<ReceiptPreviewScreen> {
  bool _isReading = false;
  String? _recognizedText;
  // The OCR lines with their positions, for the test report.
  List<OcrLine>? _lines;
  String? _error;

  Future<void> _readText() async {
    final texts = AppLocalizations.of(context)!;
    setState(() {
      _isReading = true;
      _error = null;
      _recognizedText = null;
    });
    try {
      String result;
      List<OcrLine>? lines;
      if (widget.readText != null) {
        result = await widget.readText!(widget.photo.path);
      } else {
        lines = await (widget.readLines ?? readReceiptLines)(widget.photo.path);
        result = orderReceiptLines(lines);
      }
      if (mounted) {
        setState(() {
          _recognizedText = result.trim();
          _lines = lines;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = texts.receiptOcrError);
    } finally {
      if (mounted) setState(() => _isReading = false);
    }

    // Text was found: check what was read on the next screen.
    final text = _recognizedText;
    if (mounted && text != null && text.isNotEmpty) {
      await _openReview(text);
    }
  }

  Future<void> _openReview(String text) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => ReceiptReviewScreen(
          receipt: parseReceiptText(text),
          photoPath: widget.photo.path,
          group: widget.group,
          members: widget.members,
          currentUserId: widget.currentUserId,
          canRetake: true,
          ocrLines: _lines,
        ),
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      // The expense was saved: go back towards the group screen.
      Navigator.pop(context, true);
    } else if (saved == false) {
      // "Take again" on the check screen: back to the camera screen.
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context)!;
    final text = _recognizedText;

    return Scaffold(
      appBar: AppBar(title: Text(texts.receiptPreviewTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(widget.photo.path),
              height: 320,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
                  Text(texts.receiptImageError),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: _isReading ? null : () => Navigator.pop(context),
            child: Text(
              widget.fromGallery
                  ? texts.receiptChooseAnother
                  : texts.receiptRetake,
            ),
          ),
          const SizedBox(height: 8),
          // After the text was read, the main button opens the check screen
          // again, so the text does not have to be read twice.
          if (text != null && text.isNotEmpty)
            FilledButton(
              onPressed: () => _openReview(text),
              child: Text(texts.receiptReviewTitle),
            )
          else
            FilledButton(
              onPressed: _isReading ? null : _readText,
              child: Text(texts.receiptReadText),
            ),
          if (_isReading) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (text != null && text.isEmpty) ...[
            const SizedBox(height: 16),
            Text(texts.receiptNoText),
          ],
          // The raw OCR text, folded. It can be selected and copied.
          if (text != null && text.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              child: ExpansionTile(
                title: Text(texts.receiptRecognizedText),
                // No lines above and below the tile inside the card.
                shape: const Border(),
                collapsedShape: const Border(),
                expandedAlignment: Alignment.centerLeft,
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [SelectableText(text)],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
