import 'dart:math';

const int inviteCodeLength = 6;

// Letters and digits that are easy to read and type. 0/O and 1/I are left
// out because they look alike.
const String inviteCodeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

// Returns a random code like 'K7M2QX'. Checking that no other group uses
// the code is done by GroupService.
String generateInviteCode(Random random) {
  String code = '';
  for (int i = 0; i < inviteCodeLength; i++) {
    final index = random.nextInt(inviteCodeAlphabet.length);
    code = code + inviteCodeAlphabet[index];
  }
  return code;
}

// Removes spaces and makes the code uppercase, so ' k7m2qx' also works.
String normalizeInviteCode(String code) {
  return code.trim().toUpperCase();
}

// The text inside a group's QR code: 'COTAB:K7M2QX'. The prefix shows that
// the QR code belongs to CoTab, so a random QR code is not taken for a
// group.
const String inviteQrPrefix = 'COTAB:';

String inviteCodeToQrText(String code) {
  return '$inviteQrPrefix$code';
}

// Reads the invite code from the text of a scanned QR code. Returns null
// when it is not a CoTab invite (wrong prefix, wrong length or characters).
String? inviteCodeFromQrText(String text) {
  final normalized = normalizeInviteCode(text);
  if (!normalized.startsWith(inviteQrPrefix)) {
    return null;
  }

  final code = normalized.substring(inviteQrPrefix.length);
  if (code.length != inviteCodeLength) {
    return null;
  }
  for (int i = 0; i < code.length; i++) {
    if (!inviteCodeAlphabet.contains(code[i])) {
      return null;
    }
  }
  return code;
}
