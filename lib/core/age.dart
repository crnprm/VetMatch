/// "5 aylık", "2 yaş", "2 yaş 8 ay".
String formatAge(DateTime birthDate, DateTime now) {
  var months =
      (now.year - birthDate.year) * 12 + now.month - birthDate.month;
  if (now.day < birthDate.day) months--;
  if (months < 1) return '1 aylıktan küçük';
  if (months < 12) return '$months aylık';
  final years = months ~/ 12;
  final rest = months % 12;
  return rest == 0 ? '$years yaş' : '$years yaş $rest ay';
}
