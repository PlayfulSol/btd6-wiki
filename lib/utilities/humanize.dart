import 'dart:convert';

// Plain-Dart helpers that turn data identifiers (snake_case, camelCase,
// dotted keys, JSON text) and long numbers into text a player can read.

const _acronyms = <String, String>{
  'moab': 'MOAB',
  'moabs': 'MOABs',
  'bfb': 'BFB',
  'zomg': 'ZOMG',
  'ddt': 'DDT',
  'bad': 'BAD',
  'isabm': 'ISABM',
};

final _wordBoundary = RegExp(
  r'(?<=[a-z])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])|(?<=[A-Za-z])(?=\d)|(?<=\d)(?=[A-Za-z])',
);

String _humanizeWord(String w) {
  final lower = w.toLowerCase();
  if (_acronyms.containsKey(lower)) return _acronyms[lower]!;
  if (w == w.toUpperCase()) return w;
  return w[0].toUpperCase() + w.substring(1);
}

String _humanizeItem(String raw) {
  final spaced = raw
      .replaceAll(RegExp(r'[_\-]'), ' ')
      .replaceAllMapped(_wordBoundary, (_) => ' ');
  return spaced
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map(_humanizeWord)
      .join(' ');
}

/// `cluster.boss` -> `Cluster · Boss`, `path1MinTier` -> `Path 1 Min Tier`,
/// `Ice:Regular:Freeze_2` -> `Ice · Regular · Freeze 2`, `lead,fortified` ->
/// `Lead, Fortified`. `.` and `:` are hierarchy separators, `,` a list.
String humanizeKey(String raw) {
  final s = raw.trim().replaceFirst(RegExp(r'^-+'), '');
  return s
      .split(RegExp(r'[.:]'))
      .map((segment) => segment
          .split(',')
          .map(_humanizeItem)
          .where((p) => p.isNotEmpty)
          .join(', '))
      .where((p) => p.isNotEmpty)
      .join(' · ');
}

final _decimals = RegExp(r'(\d+)\.(\d{4,})');

/// Rounds every number in [s] that has more than 3 decimals to 3 decimals
/// (half up, on the decimal text so 0.2375 -> 0.238), dropping trailing zeros
/// (`0.45714286` -> `0.457`, `0.0325125s` -> `0.033s`).
String limitDecimals(String s) => s.replaceAllMapped(_decimals, (m) {
      final frac = m[2]!;
      var scaled = BigInt.parse('${m[1]}${frac.substring(0, 3)}');
      if (frac.codeUnitAt(3) >= 0x35) scaled += BigInt.one;
      final digits = scaled.toString().padLeft(4, '0');
      final whole = digits.substring(0, digits.length - 3);
      final decimals = digits.substring(digits.length - 3).replaceFirst(RegExp(r'0+$'), '');
      return decimals.isEmpty ? whole : '$whole.$decimals';
    });

/// A number with at most 3 decimals and no trailing zeros. The game's
/// "no cap" value 9999999 is shown as `∞`.
String formatNumber(num n) =>
    n == _noCap || n == _noCapMana ? unlimitedText : limitDecimals(n.toString());

// The game stores "no cap" (max bounces, zone radius, charges ...) as 9999999
// (99999 for Magus Perfectus' graveyard mana).
const _noCap = 9999999;
const _noCapMana = 99999;
bool _isNoCap(String s) => RegExp(r'^(9999999|99999)(\.0+)?$').hasMatch(s);

// The data writes "unlimited" for values that have no cap (range, damage,
// pierce, layers, lifespan ...) and "N/A" for an attack speed that does not
// apply (one-shot weapons fired by an ability or a spawn).
const _unlimited = 'unlimited';
const _notApplicable = 'N/A';
const unlimitedText = '∞';
const notApplicableText = '—';

/// Display text for one stat value (number, `"0.55s"`, `"unlimited"`, `"N/A"`).
String formatStat(Object? v) {
  if (v == null) return '';
  final s = v.toString().trim();
  if (s == _unlimited || _isNoCap(s)) return unlimitedText;
  if (s == _notApplicable) return notApplicableText;
  return limitDecimals(s);
}

final _identifier = RegExp(r'^[A-Za-z][A-Za-z0-9_:\-]*$');
final _identifierHint = RegExp(r'[_:\-]|[a-z][A-Z]');
// "TackShooter,MonkeySub" / "Stun, SaudaBleed": a comma list of identifiers.
final _identifierList = RegExp(
    r'^[A-Za-z][A-Za-z0-9_:\-]*(\s*,\s*[A-Za-z][A-Za-z0-9_:\-]*)+$');

String _humanizeJson(Object? v) {
  if (v is Map) {
    return v.entries
        .map((e) => '${humanizeKey(e.key.toString())}: ${_humanizeJson(e.value)}')
        .join(' · ');
  }
  if (v is List) return v.map(_humanizeJson).join(', ');
  return humanizeValue(v.toString());
}

/// Display text for a data value: JSON object text becomes `Main: 1 · Impact:
/// 100`, identifier-looking strings become words, `True`/`False` become
/// `Yes`/`No`, and long decimals are rounded. Anything else is left alone.
String humanizeValue(String raw) {
  final s = raw.trim();
  if (s == _unlimited || _isNoCap(s)) return unlimitedText;
  if (s == _notApplicable) return notApplicableText;
  if (s.startsWith('{')) {
    try {
      return limitDecimals(_humanizeJson(json.decode(s)));
    } catch (_) {}
  }
  if (s == 'True') return 'Yes';
  if (s == 'False') return 'No';
  if (_identifier.hasMatch(s)) {
    if (_acronyms.containsKey(s.toLowerCase())) return _acronyms[s.toLowerCase()]!;
    if (_identifierHint.hasMatch(s)) return humanizeKey(s);
  }
  if (_identifierList.hasMatch(s) && _identifierHint.hasMatch(s)) {
    return humanizeKey(s);
  }
  return limitDecimals(s);
}

const _none = '(none)';

/// Text for one Changes entry. `(none) -> X` is a standalone addition and
/// `X -> (none)` a removal, so neither is shown as a comparison.
String formatChangeValue(String raw) {
  final parts = raw.split(' -> ');
  if (parts.length != 2) return humanizeValue(raw);
  final from = parts[0].trim();
  final to = parts[1].trim();
  if (from == _none && to == _none) return '';
  if (from == _none) return 'New: ${humanizeValue(to)}';
  if (to == _none) return 'Removed (was ${humanizeValue(from)})';
  return '${humanizeValue(from)} -> ${humanizeValue(to)}';
}

final _genericAbilityLabel = RegExp(r'^ability_\d+$');

String abilityLabel(String label) {
  final l = label.trim();
  if (_genericAbilityLabel.hasMatch(l)) return 'Ability';
  return humanizeKey(l.replaceAll('_ability', ''));
}
