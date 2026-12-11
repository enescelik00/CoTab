// Development tool, not part of the app: reads receipt photos with the same
// ML Kit recognizer the app uses and saves every OCR line with its position,
// so the receipt parser can be tested with real OCR output on a computer.
//
// How to use (Android emulator or phone with USB debugging):
//   1. adb push photo.jpg /data/local/tmp/receipts/
//   2. adb shell run-as io.github.enescelik00.cotab mkdir -p files/receipts
//      adb shell run-as io.github.enescelik00.cotab cp /data/local/tmp/receipts/photo.jpg files/receipts/
//   3. flutter run -t tool/receipt_ocr_dump.dart
//   4. adb exec-out run-as io.github.enescelik00.cotab cat files/ocr_dump.json > ocr_dump.json
//   5. Save the text and corners of each photo's lines as
//      test/fixtures/receipts/ocr/<name>.json (see receipt_photo_test.dart).
//      Replace card numbers and approval codes with zeros first.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

const _appFolder = '/data/data/io.github.enescelik00.cotab/files';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: Text('OCR'))),
    ),
  );

  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  final results = <String, Object?>{};
  final photos = Directory('$_appFolder/receipts').listSync()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final photo in photos) {
    final result = await recognizer.processImage(
      InputImage.fromFilePath(photo.path),
    );
    final lines = <Map<String, Object?>>[];
    for (final block in result.blocks) {
      for (final line in block.lines) {
        lines.add({
          'text': line.text,
          'left': line.boundingBox.left,
          'top': line.boundingBox.top,
          'right': line.boundingBox.right,
          'bottom': line.boundingBox.bottom,
          'angle': line.angle,
          'corners': [
            for (final point in line.cornerPoints) [point.x, point.y],
          ],
        });
      }
    }
    results[photo.uri.pathSegments.last] = lines;
    debugPrint('OCR done: ${photo.path} (${lines.length} lines)');
  }
  await recognizer.close();
  File('$_appFolder/ocr_dump.json').writeAsStringSync(jsonEncode(results));
  debugPrint('OCR DUMP FINISHED');
}
