import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:cotab/services/receipt_ocr_service.dart';

// A text line whose box is turned by [degrees] around [center], as ML Kit
// returns it for a tilted photo.
OcrLine turnedLine(String text, Offset center, double width, double degrees) {
  final angle = degrees * pi / 180;
  final along = Offset(cos(angle), sin(angle));
  final across = Offset(-sin(angle), cos(angle));
  final halfWidth = along * (width / 2);
  final halfHeight = across * 10;
  return OcrLine(
    text: text,
    corners: [
      center - halfWidth - halfHeight,
      center + halfWidth - halfHeight,
      center + halfWidth + halfHeight,
      center - halfWidth + halfHeight,
    ],
  );
}

void main() {
  test('OCR lines follow receipt rows instead of block order', () {
    final lines = [
      OcrLine.fromBox('*410,00', const Rect.fromLTWH(200, 100, 70, 20)),
      OcrLine.fromBox('TOPLAM', const Rect.fromLTWH(10, 100, 80, 20)),
      OcrLine.fromBox('15-01-2024', const Rect.fromLTWH(10, 20, 100, 20)),
      OcrLine.fromBox('13:20', const Rect.fromLTWH(220, 21, 50, 20)),
      OcrLine.fromBox('KDV', const Rect.fromLTWH(10, 70, 40, 20)),
      OcrLine.fromBox('*68,34', const Rect.fromLTWH(210, 71, 60, 20)),
    ];

    expect(
      orderReceiptLines(lines),
      '15-01-2024  13:20\nKDV  *68,34\nTOPLAM  *410,00',
    );
  });

  test('Empty OCR lines are skipped', () {
    final lines = [
      OcrLine.fromBox('  ', const Rect.fromLTWH(0, 0, 20, 20)),
      OcrLine.fromBox(' MOTORİN ', const Rect.fromLTWH(0, 30, 80, 20)),
    ];

    expect(orderReceiptLines(lines), 'MOTORİN');
  });

  test('A tilted photo keeps each price on the row of its name', () {
    // Tilted by 4 degrees: the price at x=400 is 21 pixels lower than its
    // name at x=100, more than half a line, but it is still on the same row.
    Offset point(double x, double row) {
      final angle = 4 * pi / 180;
      return Offset(
        x * cos(angle) - row * sin(angle),
        x * sin(angle) + row * cos(angle),
      );
    }

    final lines = [
      turnedLine('TATLI', point(100, 100), 80, 4),
      turnedLine('*600,00', point(400, 100), 80, 4),
      turnedLine('TOPKDV', point(100, 130), 80, 4),
      turnedLine('*54,55', point(400, 130), 80, 4),
      turnedLine('TOPLAM', point(100, 160), 80, 4),
      turnedLine('*600,00', point(400, 160), 80, 4),
    ];

    expect(
      orderReceiptLines(lines),
      'TATLI  *600,00\nTOPKDV  *54,55\nTOPLAM  *600,00',
    );
  });

  test('A photo turned by 90 degrees is read in receipt order', () {
    // The receipt lies on its side, like in a real test photo: its rows go
    // from the left of the photo to the right, and the text is written from
    // the bottom to the top.
    final lines = [
      turnedLine('*600,00', const Offset(360, 100), 80, -90),
      turnedLine('TOPLAM', const Offset(360, 400), 80, -90),
      turnedLine('TATLI', const Offset(330, 400), 80, -90),
      turnedLine('*600,00', const Offset(330, 100), 80, -90),
      turnedLine('BEYOĞLU PROFİTEROL', const Offset(300, 250), 200, -90),
    ];

    expect(
      orderReceiptLines(lines),
      'BEYOĞLU PROFİTEROL\nTATLI  *600,00\nTOPLAM  *600,00',
    );
  });
}
