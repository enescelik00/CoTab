import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:cotab/main.dart';
import 'package:cotab/widgets/invite_qr_dialog.dart';

void main() {
  testWidgets('Invite QR dialog shows the QR code and the invite code', (
    tester,
  ) async {
    await tester.pumpWidget(
      CoTabApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => const InviteQrDialog(inviteCode: 'K7M2QX'),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('K7M2QX'), findsOneWidget);
    expect(tester.getSize(find.byType(QrImageView)), const Size(200, 200));
  });
}
