/// Normalizes Indonesian phone numbers to E.164 without '+' (e.g. 62812xxxx)
/// matching SQL constraint: phone ~ '^62[0-9]{8,13}$'
String? normalizeIndonesianPhone(String raw) {
  final codes = <int>[];
  for (var i = 0; i < raw.length; i++) {
    final code = raw.codeUnitAt(i);
    if (code >= 48 && code <= 57) {
      codes.add(code);
    }
  }

  if (codes.isEmpty) return null;
  final digits = String.fromCharCodes(codes);

  final String normalized;
  if (digits.startsWith('0')) {
    normalized = '62${digits.substring(1)}';
  } else if (digits.startsWith('62')) {
    normalized = digits;
  } else if (digits.startsWith('8')) {
    normalized = '62$digits';
  } else {
    return null;
  }

  // Must match ^62[0-9]{8,13}$ (total length 10..15)
  if (normalized.length < 10 || normalized.length > 15) return null;
  return normalized;
}
