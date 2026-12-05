import '/utilities/humanize.dart';

String _parseStat(Object? v) {
  if (v == null) return '';
  if (v is Map) {
    return v.entries
        .map((e) => '${humanizeKey(e.key.toString())}: ${humanizeValue(e.value.toString())}')
        .join(', ');
  }
  return formatStat(v);
}

// Nested maps (a projectile label holding its own bonuses) are flattened to
// "On Impact · Boss: +5".
Iterable<String> _modifierEntries(Map<String, dynamic> mods, String prefix) sync* {
  for (final e in mods.entries) {
    final label = '$prefix${humanizeKey(e.key)}';
    final v = e.value;
    if (v is Map<String, dynamic>) {
      yield* _modifierEntries(v, '$label · ');
    } else {
      yield v is num
          ? '$label: +${formatNumber(v)}'
          : '$label: ${humanizeValue(v.toString())}';
    }
  }
}

String formatModifiers(Map<String, dynamic>? mods) {
  if (mods == null || mods.isEmpty) return '';
  return _modifierEntries(mods, '').join(', ');
}

class Attack {
  final String label;
  final String damage;
  final String pierce;
  final String attackSpeed;
  final String range;
  final bool camo;
  // Projectiles one shot fires; damage and pierce are per projectile.
  // Absent in the data means 1.
  final int projectiles;
  final String damageType;
  final String damageModifiers;
  final List<String> traits;

  Attack.fromJson(Map<String, dynamic> json)
      : label = json['label'] as String? ?? 'main',
        damage = _parseStat(json['damage']),
        pierce = _parseStat(json['pierce']),
        attackSpeed = formatStat(json['attackSpeed']),
        range = formatStat(json['range']),
        camo = json['camo'] as bool? ?? false,
        projectiles = (json['projectiles'] as num?)?.toInt() ?? 1,
        damageType = json['damageType'] as String? ?? '',
        damageModifiers = formatModifiers(
            json['damageModifiers'] as Map<String, dynamic>?),
        traits = (json['traits'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [];
}

String formatAbilityLabel(String label) => abilityLabel(label);

// Optional numeric/text fields of an ability, shown after its cooldown:
// (json key, label, unit appended to the value).
const _abilityExtras = <(String, String, String)>[
  ('stunDuration', 'Stun', 's'),
  ('aoeStunDuration', 'AoE Stun', 's'),
  ('buffDuration', 'Buff Duration', 's'),
  ('buffRange', 'Buff Range', ''),
  ('damageBonus', 'Damage Bonus', ''),
  ('additionalDamage', 'Additional Damage', ''),
  ('cashPerRound', 'Cash Per Round', ''),
  ('maxCashPerRound', 'Max Cash Per Round', ''),
  ('bossSkullMultiplier', 'Boss Skull Multiplier', ''),
  ('glueLayers', 'Glue Layers', ''),
];

List<(String, String)> _parseExtras(Map<String, dynamic> json) => [
      for (final (key, label, unit) in _abilityExtras)
        if (json[key] is num || json[key] is String)
          (label, _extraValue(json[key], unit)),
    ];

String _extraValue(Object v, String unit) {
  if (v is num) {
    final text = formatNumber(v == v.truncateToDouble() ? v.toInt() : v);
    return '$text$unit';
  }
  final text = formatStat(v);
  return text == unlimitedText ? text : '$text$unit';
}

class Ability {
  final String displayName;
  final double cooldown;
  final String damageModifiers;
  final List<Attack> attacks;
  // Attacks of a tower this ability creates, morphs into or summons.
  final List<Attack> subTowerAttacks;
  final List<(String, String)> extras;
  // -1 and absent both mean "no limit" in the data.
  final int? maxActivationsPerRound;
  final int? maxActivationsPerGame;
  final bool passive;
  final bool activateOnLivesLost;
  final Map<String, dynamic>? mechanics;

  Ability.fromJson(Map<String, dynamic> json)
      : displayName = formatAbilityLabel(json['label'] as String? ?? ''),
        cooldown = (json['cooldown'] as num?)?.toDouble() ?? 0.0,
        damageModifiers = formatModifiers(
            json['damageModifiers'] as Map<String, dynamic>?),
        attacks = parseAttacks(json['attacks']),
        subTowerAttacks = parseAttacks(json['subTowerAttacks']),
        extras = _parseExtras(json),
        maxActivationsPerRound =
            (json['maxActivationsPerRound'] as num?)?.toInt(),
        maxActivationsPerGame =
            (json['maxActivationsPerGame'] as num?)?.toInt(),
        passive = json['passive'] as bool? ?? false,
        activateOnLivesLost = json['activateOnLivesLost'] as bool? ?? false,
        mechanics = parseMechanics(json['mechanics']);
}

Map<String, dynamic>? parseMechanics(dynamic json) =>
    json is Map && json.isNotEmpty ? Map<String, dynamic>.from(json) : null;

List<Attack> parseAttacks(dynamic json) =>
    (json as List? ?? [])
        .map((e) => Attack.fromJson(e as Map<String, dynamic>))
        .toList();

List<Ability> parseAbilities(dynamic json) =>
    (json as List? ?? [])
        .map((e) => Ability.fromJson(e as Map<String, dynamic>))
        .toList();
