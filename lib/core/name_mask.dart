/// "Ayşe Yılmaz" → "Ayşe Y*****": first names stay, the surname keeps its
/// first letter. A single name is left as it is.
String maskSurname(String fullName) {
  final words = fullName.trim().split(RegExp(r'\s+'));
  if (words.length < 2) return words.join(' ');
  final letters = words.last.runes;
  final masked = String.fromCharCode(letters.first) + '*' * (letters.length - 1);
  return [...words.take(words.length - 1), masked].join(' ');
}
