import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../l10n/app_localizations.dart';
import '../utils/app_theme.dart';
import '../utils/invite_code.dart';

// Shows the invite code of a group as a QR code. Another member opens
// "Join a group", taps "Scan QR code" and points the camera at it.
class InviteQrDialog extends StatelessWidget {
  final String inviteCode;

  const InviteQrDialog({super.key, required this.inviteCode});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      title: Text(texts.inviteQrTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The white box with some space around keeps the code readable
          // in dark mode too. The fixed size (200 + 2 x 16) is needed: a
          // dialog cannot measure a QrImageView by itself.
          Container(
            width: 232,
            height: 232,
            color: qrBackgroundColor,
            padding: const EdgeInsets.all(16),
            child: QrImageView(
              data: inviteCodeToQrText(inviteCode),
              size: 200,
              backgroundColor: qrBackgroundColor,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: qrCodeColor,
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: qrCodeColor,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(inviteCode, style: textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(texts.inviteQrHint, textAlign: TextAlign.center),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.closeButton),
        ),
      ],
    );
  }
}
