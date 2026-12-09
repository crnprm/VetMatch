/// Error text for a phone number field, or null when it looks valid: 10 to 13
/// digits (5xx…, 05xx…, +90 5xx…), with only spaces, dashes, brackets and a
/// leading + between them.
String? phoneError(String? text) {
  final value = (text ?? '').trim();
  final digits = value.replaceAll(RegExp(r'\D'), '').length;
  final valid = RegExp(r'^\+?[\d\s()-]+$').hasMatch(value) && digits >= 10 && digits <= 13;
  return valid ? null : 'Geçerli bir telefon numarası yaz.';
}
