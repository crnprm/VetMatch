/// Lower case with Turkish letters folded to plain ones, so "izmir",
/// "IZMIR" and "İzmir" are the same, and "corum" finds "Çorum".
String _fold(String s) {
  const plain = {
    'İ': 'i', 'I': 'i', 'ı': 'i',
    'Ç': 'c', 'ç': 'c',
    'Ğ': 'g', 'ğ': 'g',
    'Ö': 'o', 'ö': 'o',
    'Ş': 's', 'ş': 's',
    'Ü': 'u', 'ü': 'u',
  };
  final buffer = StringBuffer();
  for (final ch in s.split('')) {
    buffer.write(plain[ch] ?? ch.toLowerCase());
  }
  return buffer.toString();
}

/// True when [query] appears anywhere in [name].
bool placeMatches(String name, String query) =>
    _fold(name).contains(_fold(query.trim()));
