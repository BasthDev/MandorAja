/// Normalizes Indonesian phone numbers to E.164 without '+' (e.g. 62812xxxx)
/// matching SQL constraint: phone ~ '^62[0-9]{8,13}$'
String? normalizeIndonesianPhone(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;

  String normalized;
  if (digits.startsWith('0')) {
    normalized = '62${digits.substring(1)}';
  } else if (digits.startsWith('62')) {
    normalized = digits;
  } else if (digits.startsWith('8')) {
    normalized = '62$digits';
  } else {
    return null;
  }

  final regex = RegExp(r'^62[0-9]{8,13}$');
  return regex.hasMatch(normalized) ? normalized : null;
}
