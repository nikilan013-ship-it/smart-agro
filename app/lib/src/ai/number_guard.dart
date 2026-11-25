// Number guard: every number Jarvis speaks must come from the data it was
// given (tool results or the user's own words). Rounding by up to 1 is fine
// (tamil-voice-style: "31.7 -> சுமார் 32").
final _num = RegExp(r'(?<![\w.])-?\d+(?:\.\d+)?');

List<double> numbersIn(String text) => [for (final m in _num.allMatches(text)) double.parse(m.group(0)!)];

void _collect(Object? v, List<double> out) {
  if (v is num) {
    out.add(v.toDouble());
  } else if (v is String) {
    out.addAll(numbersIn(v));
  } else if (v is Map) {
    for (final e in v.entries) {
      // Numbers inside field names are facts too: "last_24h_..." -> 24.
      for (final m in RegExp(r'\d+').allMatches('${e.key}')) {
        out.add(double.parse(m.group(0)!));
      }
      _collect(e.value, out);
    }
  } else if (v is Iterable) {
    for (final x in v) {
      _collect(x, out);
    }
  }
}

/// Numbers in [reply] that do not match any allowed source number (±1).
/// Small counts 0–3 are always allowed ("one risk", "2 சென்சார்").
List<double> unsupportedNumbers(String reply, List<Object?> sources) {
  final allowed = <double>[];
  for (final s in sources) {
    _collect(s, allowed);
  }
  return [
    for (final n in numbersIn(reply))
      if (!(n >= 0 && n <= 3 && n == n.roundToDouble()) && !allowed.any((a) => (a - n).abs() <= 1.0)) n,
  ];
}

// Number words can't be checked against the data, so the reply must use digits.
// Tamil tens/hundreds stems (the forms used for 20..99, 100) + English words.
const _numberWords = [
  'இருபத்',
  'இருபது',
  'முப்பத்',
  'முப்பது',
  'நாற்பத்',
  'நாற்பது',
  'ஐம்பத்',
  'ஐம்பது',
  'அறுபத்',
  'அறுபது',
  'எழுபத்',
  'எழுபது',
  'எண்பத்',
  'எண்பது',
  'தொண்ணூ',
  'நூறு',
  'twenty',
  'thirty',
  'forty',
  'fifty',
  'sixty',
  'seventy',
  'eighty',
  'ninety',
  'hundred',
];

/// True if [reply] writes a number >= 20 as words (unverifiable).
bool hasNumberWords(String reply) {
  final t = reply.toLowerCase();
  return _numberWords.any(t.contains);
}
