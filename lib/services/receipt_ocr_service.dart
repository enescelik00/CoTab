import 'dart:math';
import 'dart:ui';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

// One line of text found by ML Kit, with the four corners of its box in the
// photo: top-left, top-right, bottom-right, bottom-left of the text.
// For a tilted or turned photo the corners are tilted or turned too.
class OcrLine {
  final String text;
  final List<Offset> corners;

  const OcrLine({required this.text, required this.corners});

  // For a straight line, for example in tests.
  OcrLine.fromBox(this.text, Rect box)
    : corners = [box.topLeft, box.topRight, box.bottomRight, box.bottomLeft];

  Offset get center => (corners[0] + corners[1] + corners[2] + corners[3]) / 4;

  // The direction the text is written in (left to right on the receipt).
  Offset get direction => corners[1] - corners[0];

  double get height => (corners[3] - corners[0]).distance;
}

// Puts the OCR lines in reading order: rows from the top of the receipt to
// the bottom, and the parts of one row from left to right, joined with two
// spaces (e.g. "TOPLAM  *208,00").
//
// The photo is often a little tilted, or even turned by 90 degrees. Then the
// price on the right of a row is higher or lower in the photo than the name
// on the left. So the rows are not found with the photo's x and y, but with
// the receipt's own directions: "along" the text and "across" the text.
String orderReceiptLines(List<OcrLine> lines) {
  final usable = lines
      .where((line) => line.text.trim().isNotEmpty && line.corners.length == 4)
      .toList();
  if (usable.isEmpty) return '';

  // 1. The writing direction of the whole receipt: the directions of all
  // lines added up, so long lines count more than short ones.
  var along = Offset.zero;
  for (final line in usable) {
    along += line.direction;
  }
  along = along.distance == 0 ? const Offset(1, 0) : along / along.distance;
  // Turned by 90 degrees: the direction from the top to the bottom of the text.
  final across = Offset(-along.dy, along.dx);

  // 2. The position of every line in the receipt's directions.
  double alongOf(OcrLine line) =>
      line.center.dx * along.dx + line.center.dy * along.dy;
  double acrossOf(OcrLine line) =>
      line.center.dx * across.dx + line.center.dy * across.dy;

  // 3. Lines whose "across" positions are closer than half a line height
  // are on the same row. The median height ignores very big or small text.
  final heights = usable.map((line) => line.height).toList()..sort();
  final rowGap = heights[heights.length ~/ 2] / 2;

  usable.sort((a, b) => acrossOf(a).compareTo(acrossOf(b)));
  final rows = <List<OcrLine>>[];
  var rowPosition = 0.0;
  for (final line in usable) {
    final position = acrossOf(line);
    if (rows.isEmpty || position - rowPosition > rowGap) {
      rows.add([line]);
      rowPosition = position;
    } else {
      rows.last.add(line);
      // The row's position is the average of its lines.
      rowPosition += (position - rowPosition) / rows.last.length;
    }
  }

  return rows
      .map((row) {
        row.sort((a, b) => alongOf(a).compareTo(alongOf(b)));
        return row.map((line) => line.text.trim()).join('  ');
      })
      .join('\n');
}

// Reads the text lines of a receipt photo with their corners.
Future<List<OcrLine>> readReceiptLines(String imagePath) async {
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final image = InputImage.fromFilePath(imagePath);
    final result = await recognizer.processImage(image);
    final lines = <OcrLine>[];
    for (final block in result.blocks) {
      for (final line in block.lines) {
        lines.add(OcrLine(text: line.text, corners: _cornersOf(line)));
      }
    }
    return lines;
  } finally {
    await recognizer.close();
  }
}

// ML Kit gives the four corners; if they are missing, the straight box is used.
List<Offset> _cornersOf(TextLine line) {
  if (line.cornerPoints.length != 4) {
    final box = line.boundingBox;
    return [box.topLeft, box.topRight, box.bottomRight, box.bottomLeft];
  }
  return [
    for (final Point<int> point in line.cornerPoints)
      Offset(point.x.toDouble(), point.y.toDouble()),
  ];
}
