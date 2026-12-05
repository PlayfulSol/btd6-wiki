import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:btd6wiki/models/towers/common/attack_class.dart';
import 'package:btd6wiki/models/towers/hero/hero.dart';
import 'package:btd6wiki/models/towers/tower/tower.dart';
import 'package:btd6wiki/presentation/widgets/common/mechanics_card.dart';
import 'package:btd6wiki/presentation/widgets/common/stats_and_changes.dart';
import 'package:btd6wiki/utilities/humanize.dart';

// Renders every attack list, ability list, mechanics object and version diff of
// every bundled tower and hero JSON through the real widgets and flags any
// displayed text that looks like raw data (JSON braces, snake_case, camelCase,
// null / NaN, long decimals, 9999 sentinels) or any layout exception.

final _suspicious = <String, RegExp>{
  'brace/bracket': RegExp(r'[{}\[\]]'),
  'null/NaN/Instance': RegExp(r'\bnull\b|NaN|Infinity|Instance of'),
  'underscore': RegExp(r'_'),
  'camelCase': RegExp(r'(?<!A)[a-z][A-Z]'), // "AoE" is a real label
  'long decimal': RegExp(r'\d+\.\d{4,}'),
  '9999 sentinel': RegExp(r'9999'),
};

Iterable<File> _files(String kind) => Directory('assets/data/$kind')
    .listSync()
    .whereType<File>()
    .where((f) => f.path.endsWith('.json'));

class _Audit {
  final problems = <String>[];
  int strings = 0;

  void check(String where, String text) {
    strings++;
    for (final e in _suspicious.entries) {
      if (e.value.hasMatch(text)) {
        problems.add('[${e.key}] $where: "$text"');
      }
    }
  }
}

Future<void> _pumpAndCollect(
  WidgetTester tester,
  _Audit audit,
  String where,
  Widget widget,
) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: widget)),
  ));
  final ex = tester.takeException();
  if (ex != null) audit.problems.add('[exception] $where: $ex');
  for (final r in tester.widgetList<RichText>(find.byType(RichText))) {
    final t = r.text.toPlainText();
    if (t.isNotEmpty) audit.check(where, t);
  }
}

void _mechanics(_Audit audit, String where, Map<String, dynamic>? m) {
  if (m == null) return;
  for (final e in m.entries) {
    audit.check('$where mechanics title', humanizeKey(e.key));
    for (final (k, v) in mechanicRows(normalizeMechanic(e.key, e.value))) {
      audit.check('$where mechanics.${e.key}', k);
      audit.check('$where mechanics.${e.key} = $k', v);
    }
  }
}

Future<void> _unit(
  WidgetTester tester,
  _Audit audit,
  String where,
  String entityId, {
  required List<Attack> attacks,
  required List<Ability> abilities,
  required Map<String, dynamic>? mechanics,
  required Map<String, String>? diff,
}) async {
  if (attacks.isNotEmpty || abilities.isNotEmpty) {
    await _pumpAndCollect(tester, audit, where,
        AttacksWidget(attacks: attacks, abilities: abilities, entityId: entityId));
  }
  _mechanics(audit, where, mechanics);
  for (final ab in abilities) {
    _mechanics(audit, '$where ability ${ab.displayName}', ab.mechanics);
  }
  if (diff != null) {
    await _pumpAndCollect(tester, audit, '$where changes',
        ChangesWidget(changes: diff, attacks: attacks, abilities: abilities));
  }
}

void main() {
  void phoneSize(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 30000);
    addTearDown(tester.view.reset);
  }

  testWidgets('towers: nothing raw is displayed', (tester) async {
    phoneSize(tester);
    final audit = _Audit();
    var entities = 0;
    for (final f in _files('towers')) {
      final t = TowerModelV2.fromJson(json.decode(f.readAsStringSync()));
      entities++;
      await _unit(tester, audit, t.id, t.id,
          attacks: t.attacks,
          abilities: t.abilities,
          mechanics: t.mechanics,
          diff: t.versionDiff);
      final paths = {
        'top': t.paths.path1,
        'middle': t.paths.path2,
        'bottom': t.paths.path3,
        if (t.paths.paragon != null) 'paragon': [t.paths.paragon!],
      };
      for (final p in paths.entries) {
        for (var i = 0; i < p.value.length; i++) {
          final u = p.value[i];
          audit.check('${t.id} ${p.key}[$i] name', u.name);
          await _unit(tester, audit, '${t.id} ${p.key}[$i] ${u.name}', t.id,
              attacks: u.attacks,
              abilities: u.abilities,
              mechanics: u.mechanics,
              diff: u.changes);
        }
      }
    }
    // ignore: avoid_print
    print('towers: $entities entities, ${audit.strings} strings checked, '
        '${audit.problems.length} problems');
    expect(audit.problems, isEmpty, reason: audit.problems.join('\n'));
  });

  testWidgets('heroes: nothing raw is displayed', (tester) async {
    phoneSize(tester);
    final audit = _Audit();
    var entities = 0;
    for (final f in _files('heroes')) {
      final h = HeroModelV2.fromJson(json.decode(f.readAsStringSync()));
      entities++;
      await _unit(tester, audit, h.id, h.id,
          attacks: h.attacks,
          abilities: h.abilities,
          mechanics: h.mechanics,
          diff: h.versionDiff);
      for (var i = 0; i < h.levels.length; i++) {
        final l = h.levels[i];
        await _unit(tester, audit, '${h.id} level ${i + 1} ${l.name}', h.id,
            attacks: l.attacks,
            abilities: l.abilities,
            mechanics: l.mechanics,
            diff: l.versionDiff);
      }
    }
    // ignore: avoid_print
    print('heroes: $entities entities, ${audit.strings} strings checked, '
        '${audit.problems.length} problems');
    expect(audit.problems, isEmpty, reason: audit.problems.join('\n'));
  });
}
