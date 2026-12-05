import 'package:material_ui/material_ui.dart';
import '/models/towers/common/attack_class.dart' show Attack, Ability;
import '/presentation/widgets/common/mechanics_card.dart';
import '/presentation/widgets/common/property_card.dart';
import '/presentation/widgets/common/stat_row.dart';
import '/utilities/attack_labels.dart';
import '/utilities/constants.dart';
import '/utilities/humanize.dart';

/// Returns only the entries whose keys start with [prefix] (excluding
/// the metadata keys fromVersion/toVersion).
Map<String, String>? filterDiff(Map<String, String>? vd, String prefix) {
  if (vd == null) return null;
  final result = <String, String>{};
  for (final e in vd.entries) {
    if (e.key == 'fromVersion' || e.key == 'toVersion' || e.key.startsWith(prefix)) {
      result[e.key] = e.value;
    }
  }
  final hasData = result.keys.any((k) => k != 'fromVersion' && k != 'toVersion');
  return hasData ? result : null;
}

/// Returns the entries whose keys do NOT start with [prefix] (plus the
/// fromVersion/toVersion metadata). Null when nothing else is left.
Map<String, String>? filterDiffExcept(Map<String, String>? vd, String prefix) {
  if (vd == null) return null;
  final result = <String, String>{};
  for (final e in vd.entries) {
    if (e.key == 'fromVersion' ||
        e.key == 'toVersion' ||
        !e.key.startsWith(prefix)) {
      result[e.key] = e.value;
    }
  }
  final hasData = result.keys.any((k) => k != 'fromVersion' && k != 'toVersion');
  return hasData ? result : null;
}

/// Whether [vd] has any change entries that do not match [prefix].
bool diffHasOtherThan(Map<String, String>? vd, String prefix) =>
    filterDiffExcept(vd, prefix) != null;

/// Whether [vd] has any change entries matching [prefix].
bool diffHasPrefix(Map<String, String>? vd, String prefix) {
  if (vd == null) return false;
  return vd.keys.any((k) =>
      k != 'fromVersion' && k != 'toVersion' && k.startsWith(prefix));
}

/// Standard badge-title widget for a [PropertyCard] that has changes.
Widget cardBadgeTitle(BuildContext context, String title) {
  final colorScheme = Theme.of(context).colorScheme;
  return Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: bolderNormalStyle.copyWith(
            fontSize: 19,
            color: colorScheme.primary,
          ),
        ),
      ),
      Container(
        width: 10,
        height: 10,
        margin: const EdgeInsets.only(left: 8),
        decoration: BoxDecoration(
          color: GameColors.danger,
          shape: BoxShape.circle,
          border: Border.all(
              color: colorScheme.surfaceContainerHighest, width: 1.5),
        ),
      ),
    ],
  );
}

const _changeKeyLabels = {
  'cost.easy': 'Cost (Easy)',
  'cost.medium': 'Cost (Medium)',
  'cost.hard': 'Cost (Hard)',
  'cost.impoppable': 'Cost (Impoppable)',
  'unlock': 'XP Cost',
  'stats.damage': 'Damage',
  'stats.pierce': 'Pierce',
  'stats.attackSpeed': 'Attack Speed',
  'stats.range': 'Range',
  'stats.camo': 'Camo',
  'stats.damageType': 'Damage Type',
  'stats.footprint': 'Footprint',
};

String _singularize(String word) {
  if (word.endsWith('ies')) return '${word.substring(0, word.length - 3)}y';
  if (word.endsWith('s') && word.length > 2) return word.substring(0, word.length - 1);
  return word;
}

String _formatChangeKey(
  String key, {
  List<Attack>? attacks,
  List<Ability>? abilities,
}) {
  if (_changeKeyLabels.containsKey(key)) return _changeKeyLabels[key]!;
  // "mechanics" and "filters" only describe where the value sits in the data;
  // the label starts at the mechanic itself.
  var parts = key
      .split('.')
      .where((p) => p != 'mechanics' && p != 'filters')
      .toList();
  // A mechanic row reads "Mechanic · Field": the nesting in between is data layout.
  if (key.startsWith('mechanics.') && parts.length > 2) {
    parts = [parts.first, parts.last];
  }
  final formatted = <String>[];
  for (final part in parts) {
    final arrayMatch = RegExp(r'^(\w+)\[([^\]]+)\]$').firstMatch(part);
    if (arrayMatch != null) {
      final type = arrayMatch[1]!;
      final raw = arrayMatch[2]!.trim();
      final numericIndex = int.tryParse(raw);
      if (numericIndex != null) {
        if (type == 'attacks' && attacks != null && numericIndex < attacks.length) {
          formatted.add(attackLabel(attacks[numericIndex].label));
        } else if (type == 'abilities' && abilities != null && numericIndex < abilities.length) {
          formatted.add(abilities[numericIndex].displayName);
        } else {
          final base = _singularize(humanizeKey(type));
          formatted.add(numericIndex == 0 ? base : '$base ${numericIndex + 1}');
        }
      } else {
        if (type == 'attacks' || type == 'subTowerAttacks') {
          formatted.add(attackLabel(raw));
        } else if (type == 'abilities') {
          formatted.add(abilityLabel(raw));
        } else {
          formatted.add(_singularize(humanizeKey(raw)));
        }
      }
    } else {
      formatted.add(humanizeKey(part));
    }
  }
  return formatted.join(' · ');
}

String _formatTrait(String trait) =>
    trait[0].toUpperCase() + trait.substring(1);

bool _sameStats(Attack a, Attack b) =>
    a.damage == b.damage &&
    a.pierce == b.pierce &&
    a.attackSpeed == b.attackSpeed &&
    a.range == b.range &&
    a.camo == b.camo &&
    a.projectiles == b.projectiles &&
    a.damageType == b.damageType &&
    a.damageModifiers == b.damageModifiers &&
    _traitsEqual(a.traits, b.traits);

bool _traitsEqual(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Label/value rows for one attack. [hideDamageType] drops the attack's own
/// damage type when a surrounding card already shows the same value.
List<(String, String)> attackTiles(Attack a, {String? hideDamageType}) => [
      ('Damage', a.damage),
      ('Pierce', a.pierce),
      ('Attack Speed', a.attackSpeed),
      ('Range', a.range),
      if (a.projectiles > 1) ('Projectiles', '${a.projectiles}'),
      ('Camo', a.camo ? 'Yes' : 'No'),
      if (a.damageType.isNotEmpty && a.damageType != hideDamageType)
        ('Damage Type', a.damageType),
      if (a.damageModifiers.isNotEmpty) ('Damage Mods', a.damageModifiers),
      if (a.traits.isNotEmpty)
        ('Traits', a.traits.map((t) => _formatTrait(t)).join(', ')),
    ].where((e) => e.$2.isNotEmpty).toList();

String _abilitySummary(Ability ab) {
  final parts = <String>[
    if (ab.passive)
      'Passive'
    else
      '${formatNumber(ab.cooldown == ab.cooldown.roundToDouble() ? ab.cooldown.toInt() : ab.cooldown)}s cooldown',
    if (ab.activateOnLivesLost) 'Triggers on lives lost',
    if ((ab.maxActivationsPerRound ?? 0) > 0)
      '${ab.maxActivationsPerRound} per round',
    if ((ab.maxActivationsPerGame ?? 0) > 0)
      '${ab.maxActivationsPerGame} per game',
    for (final (label, value) in ab.extras) '$label: $value',
    if (ab.damageModifiers.isNotEmpty) ab.damageModifiers,
  ];
  return parts.join(' · ');
}

List<Attack> _dedupeAttacks(List<Attack> attacks) {
  final seen = <Attack>[];
  for (final a in attacks) {
    if (!seen.any((s) => _sameStats(s, a))) seen.add(a);
  }
  return seen;
}

Widget _divider(ColorScheme cs) => Container(height: 1, color: cs.outlineVariant);

Widget _attackHeading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: subtitleStyle.copyWith(fontWeight: FontWeight.w600),
      ),
    );

/// Own attacks first, then the ones of towers the entity creates (the data
/// lists the latter after the former, see `attack_labels.dart`).
List<Attack> _ownFirst(List<Attack> attacks) => [
      ...attacks.where((a) => !isSpawnedAttack(a.label)),
      ...attacks.where((a) => isSpawnedAttack(a.label)),
    ];

/// Heading for [a] in an attack list: spawned attacks say so.
String _attackTitle(Attack a, String? entityId) {
  final name = attackLabel(a.label, entityId: entityId);
  return isSpawnedAttack(a.label) ? 'Spawned · $name' : name;
}

/// Children of a tower's or hero's root "Stats" card: every attack (own first,
/// spawned after) followed by the flat fields in [fields] (footprint, damage
/// type, target, camo unlock ...).
List<Widget> rootStatsChildren(
  BuildContext context, {
  required List<Attack> attacks,
  required String damageType,
  required List<(String, String)> fields,
  String? entityId,
}) {
  final cs = Theme.of(context).colorScheme;
  final rest = fields.where((e) => e.$2.isNotEmpty).toList();
  final ordered = _ownFirst(attacks);
  final mainName = mainAttackName(entityId);

  if (ordered.length > 1) {
    return [
      for (int i = 0; i < ordered.length; i++) ...[
        if (i > 0) ...[
          const SizedBox(height: 8),
          _divider(cs),
          const SizedBox(height: 8),
        ],
        _attackHeading(_attackTitle(ordered[i], entityId)),
        StatTileGrid(items: attackTiles(ordered[i])),
      ],
      const SizedBox(height: 8),
      _divider(cs),
      const SizedBox(height: 8),
      StatTileGrid(items: rest),
    ];
  }
  return [
    if (mainName != null && ordered.isNotEmpty) _attackHeading(mainName),
    StatTileGrid(items: [
      if (ordered.isNotEmpty)
        ...attackTiles(ordered.first, hideDamageType: damageType),
      ...rest,
    ]),
  ];
}

class AttacksWidget extends StatelessWidget {
  final List<Attack> attacks;
  final List<Ability> abilities;
  // Only used to name an entity's `main` attack (Etienne: Drone).
  final String? entityId;

  const AttacksWidget({
    super.key,
    required this.attacks,
    this.abilities = const [],
    this.entityId,
  });

  @override
  Widget build(BuildContext context) {
    if (attacks.isEmpty && abilities.isEmpty) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final deduped = _dedupeAttacks(_ownFirst(attacks));
    final showLabels =
        deduped.length > 1 || mainAttackName(entityId) != null;
    final rows = <Widget>[];

    for (int i = 0; i < deduped.length; i++) {
      final a = deduped[i];
      if (i > 0) {
        rows.add(const SizedBox(height: 8));
        rows.add(_divider(colorScheme));
        rows.add(const SizedBox(height: 8));
      }
      if (showLabels) rows.add(_attackHeading(_attackTitle(a, entityId)));
      rows.add(StatTileGrid(items: attackTiles(a)));
    }

    if (abilities.isNotEmpty) {
      if (rows.isNotEmpty) {
        rows.add(Container(height: 0.5, color: colorScheme.outlineVariant));
      }
      rows.add(StatTileGrid(
        items: abilities.map((ab) => (ab.displayName, _abilitySummary(ab))).toList(),
      ));
      for (final ab in abilities) {
        for (final a in _dedupeAttacks(ab.attacks)) {
          rows.add(const SizedBox(height: 8));
          rows.add(_attackHeading('${ab.displayName} · ${attackLabel(a.label)}'));
          rows.add(StatTileGrid(items: attackTiles(a)));
        }
        // Each summoned / morphed tower is named; `main` is the old label of
        // Phoenix, Lord Phoenix and Ball of Light.
        for (final a in _dedupeAttacks(ab.subTowerAttacks)) {
          final name = a.label == 'main' ? 'Summoned' : attackLabel(a.label);
          rows.add(const SizedBox(height: 8));
          rows.add(_attackHeading('${ab.displayName} · $name'));
          rows.add(StatTileGrid(items: attackTiles(a)));
        }
        if (ab.mechanics != null) {
          rows.add(const SizedBox(height: 8));
          rows.add(MechanicsCard(
            mechanics: ab.mechanics!,
            title: '${ab.displayName} Mechanics',
          ));
        }
      }
    }

    return PropertyCard(
      title: 'Stats',
      children: rows,
    );
  }
}

class ChangesWidget extends StatelessWidget {
  final Map<String, String> changes;
  final List<Attack> attacks;
  final List<Ability> abilities;

  const ChangesWidget({
    super.key,
    required this.changes,
    this.attacks = const [],
    this.abilities = const [],
  });

  /// Splits [entries] into plain rows and one group per changed mechanic
  /// (`mechanics.<name>.<field>`). A mechanic that was added as a whole arrives
  /// as one `mechanics.<name>: Added` entry and stays a plain row.
  (List<(String, String)>, Map<String, List<(String, String)>>) _changeItems(
      List<MapEntry<String, String>> entries) {
    final items = <(String, String)>[];
    final groups = <String, List<(String, String)>>{};
    for (final e in entries) {
      final p = e.key.split('.');
      if (p.length > 2 && p.first == 'mechanics') {
        // Inside the mechanic's own group the row only needs the field; a
        // leading entry name that repeats the mechanic's name is dropped too.
        final title = humanizeKey(p[1]);
        final parts = p
            .skip(2)
            .where((x) => x != 'filters')
            .map(humanizeKey)
            .toList();
        if (parts.length > 1 && parts.first == title) parts.removeAt(0);
        groups
            .putIfAbsent(p[1], () => [])
            .add((parts.join(' · '), formatChangeValue(e.value)));
      } else {
        items.add((
          _formatChangeKey(e.key, attacks: attacks, abilities: abilities),
          formatChangeValue(e.value),
        ));
      }
    }
    return (items, groups);
  }

  @override
  Widget build(BuildContext context) {
    final entries = changes.entries
        .where((e) => e.key != 'fromVersion' && e.key != 'toVersion')
        .toList();

    if (entries.isEmpty) return const SizedBox.shrink();

    final from = changes['fromVersion'];
    final to = changes['toVersion'];
    final hasVersions =
        from != null && to != null && from != 'unknown' && to != 'unknown';

    final colorScheme = Theme.of(context).colorScheme;
    final titleStyle = bolderNormalStyle.copyWith(
      fontSize: 19,
      color: colorScheme.primary,
    );

    final titleText =
        hasVersions ? 'Changes (v$from -> v$to)' : 'Changes';
    final (plain, groups) = _changeItems(entries);

    return PropertyCard(
      title: titleText,
      titleWidget: arrowText(context, titleText, titleStyle, iconSize: 16),
      children: [
        if (plain.isNotEmpty) StatTileGrid(items: plain),
        for (final g in groups.entries)
          MechanicTile(
            title: humanizeKey(g.key),
            children: [StatTileGrid(items: g.value)],
          ),
      ],
    );
  }
}
