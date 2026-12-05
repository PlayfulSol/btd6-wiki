import 'package:material_ui/material_ui.dart';
import '/presentation/widgets/common/property_card.dart';
import '/presentation/widgets/common/stat_row.dart';
import '/utilities/constants.dart';
import '/utilities/humanize.dart';

String _formatScalar(Object? v) {
  if (v == null) return notApplicableText;
  if (v is bool) return v ? 'Yes' : 'No';
  if (v is double && v == v.truncateToDouble()) return v.toInt().toString();
  if (v is String) return humanizeValue(v);
  if (v is num) return formatNumber(v);
  return v.toString();
}

/// Flattens a nested mechanics value into (label, value) rows. Nested keys are
/// joined with " · ", list entries that are maps are numbered.
void _flatten(String label, Object? value, List<(String, String)> out) {
  if (value is Map) {
    for (final e in value.entries) {
      final key = humanizeKey(e.key.toString());
      _flatten(label.isEmpty ? key : '$label · $key', e.value, out);
    }
  } else if (value is List) {
    if (value.every((e) => e is! Map && e is! List)) {
      out.add((label, value.map(_formatScalar).join(', ')));
    } else {
      for (int i = 0; i < value.length; i++) {
        _flatten('$label #${i + 1}', value[i], out);
      }
    }
  } else {
    out.add((label, _formatScalar(value)));
  }
}

/// Replaces sentinel values the data uses with their meaning, for the mechanic
/// stored under [topKey]: `morphTower.lifespan == -1` is permanent, and a
/// support zone with `range 0` + `useTowerRange` uses the tower's own range.
/// ("unlimited" is handled by [humanizeValue].)
Object? normalizeMechanic(String topKey, Object? value) {
  if (value is! Map) return value;
  final out = <String, dynamic>{
    for (final e in value.entries)
      e.key.toString(): normalizeMechanic(topKey, e.value),
  };
  if (topKey == 'morphTower' && out['lifespan'] == -1) {
    out['lifespan'] = 'Permanent';
  }
  if (topKey.startsWith('activate') &&
      topKey.endsWith('SupportZone') &&
      out['useTowerRange'] == true &&
      out['range'] == 0) {
    out['range'] = 'Tower range';
  }
  return out;
}

List<(String, String)> mechanicRows(Object? value) {
  // In an upgrade, level or paragon a `null` mechanic is one that ends there.
  if (value == null) return [('Status', 'Ends here')];
  final rows = <(String, String)>[];
  _flatten('', value, rows);
  return [
    for (final r in rows) (r.$1.isEmpty ? 'Value' : r.$1, r.$2),
  ];
}

/// Rows of one mechanic, grouped. A mechanic that holds several entries (keyed by
/// their ids, e.g. Slow and Magma Slow) gets one group per entry, headed by the
/// entry's name, so the rows only carry the field name; otherwise one group
/// without a heading.
List<(String?, List<(String, String)>)> mechanicGroups(Object? value) {
  if (value is Map &&
      value.length >= 2 &&
      value.values.every((v) => v is Map && v.isNotEmpty)) {
    return [
      for (final e in value.entries)
        (humanizeKey(e.key.toString()), mechanicRows(e.value)),
    ];
  }
  return [(null, mechanicRows(value))];
}

/// Collapsed section used for one mechanic on the Mechanics and Changes cards.
class MechanicTile extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const MechanicTile({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 4),
      dense: true,
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(
        title,
        style: subtitleStyle.copyWith(
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
      ),
      children: children,
    );
  }
}

/// Card listing the optional `mechanics` object of a tower, upgrade, hero or
/// hero level. Each top-level mechanic is a collapsed section.
class MechanicsCard extends StatelessWidget {
  final Map<String, dynamic> mechanics;
  final String title;

  const MechanicsCard({
    super.key,
    required this.mechanics,
    this.title = 'Mechanics',
  });

  @override
  Widget build(BuildContext context) {
    if (mechanics.isEmpty) return const SizedBox.shrink();
    final colorScheme = Theme.of(context).colorScheme;
    return PropertyCard(
      title: title,
      children: [
        for (final e in mechanics.entries)
          MechanicTile(
            title: humanizeKey(e.key),
            children: [
              for (final (heading, rows)
                  in mechanicGroups(normalizeMechanic(e.key, e.value))) ...[
                if (heading != null && heading != humanizeKey(e.key))
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 2),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        heading,
                        style: subtitleStyle.copyWith(color: colorScheme.primary),
                      ),
                    ),
                  ),
                StatTileGrid(items: rows),
              ],
            ],
          ),
      ],
    );
  }
}
