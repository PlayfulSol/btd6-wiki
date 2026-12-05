import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:btd6wiki/models/towers/hero/hero.dart';
import 'package:btd6wiki/models/towers/tower/tower.dart';

// Reads the bundled data from disk (flutter test runs from the project root).
// Expects the 2026-10-15 data: spawned-tower attacks, "unlimited", "N/A".
Map<String, dynamic> _load(String kind, String id) => json.decode(
    File('assets/data/$kind/$id.json').readAsStringSync())
    as Map<String, dynamic>;

List<File> _files(String kind) => Directory('assets/data/$kind')
    .listSync()
    .whereType<File>()
    .where((f) => f.path.endsWith('.json'))
    .toList();

void main() {
  group('every tower and hero JSON parses', () {
    test('towers', () {
      final files = _files('towers');
      expect(files, isNotEmpty);
      for (final f in files) {
        expect(() => TowerModelV2.fromJson(json.decode(f.readAsStringSync())),
            returnsNormally,
            reason: f.path);
      }
    });

    test('heroes', () {
      final files = _files('heroes');
      expect(files, isNotEmpty);
      for (final f in files) {
        expect(() => HeroModelV2.fromJson(json.decode(f.readAsStringSync())),
            returnsNormally,
            reason: f.path);
      }
    });
  });

  group('handoff 2026-10-15 section 11 checks', () {
    test('Etienne: Drone is main, camoUnlock level 5', () {
      final h = HeroModelV2.fromJson(_load('heroes', 'etienne'));
      expect(h.camoUnlock, 'level 5');
      final a = h.levels[3].attacks[0];
      expect([a.label, a.damage, a.pierce, a.attackSpeed, a.range],
          ['main', '1', '3', '0.7s', '60']);
      final l20 = h.levels[19];
      expect(l20.attacks.map((a) => a.label), ['main', 'ucav_perma']);
      expect(l20.abilities.map((a) => a.subTowerAttacks.single.label),
          ['drone_swarm_drone', 'ucav']);
    });

    test('Corvus: spirit_tower last at level 20', () {
      final h = HeroModelV2.fromJson(_load('heroes', 'corvus'));
      final a = h.levels[19].attacks.last;
      expect([a.label, a.damage, a.pierce, a.attackSpeed, a.range],
          ['spirit_tower', '40', '6', '1.0s', '58']);
    });

    test('Engineer: sentry_boom 4 / 30', () {
      final t = TowerModelV2.fromJson(_load('towers', 'engineer_monkey'));
      final a =
          t.paths.path1[3].attacks.firstWhere((a) => a.label == 'sentry_boom');
      expect([a.damage, a.pierce], ['4', '30']);
    });

    test('Buccaneer: plane has unlimited range', () {
      final t = TowerModelV2.fromJson(_load('towers', 'monkey_buccaneer'));
      final a = t.paths.path1[3].attacks
          .firstWhere((a) => a.label == 'buccaneer_plane');
      expect(a.range, '∞');
    });

    test('Beast Handler: Stomp on 0-4-0 and 0-5-0', () {
      final t = TowerModelV2.fromJson(_load('towers', 'beast_handler'));
      for (final (i, cooldown, stun, damage) in [
        (3, 40.0, '6s', '150'),
        (4, 25.0, '12s', '300'),
      ]) {
        final ab = t.paths.path2[i].abilities.single;
        expect(ab.cooldown, cooldown);
        expect(ab.extras, contains(('Stun', stun)));
        final a = ab.attacks.single;
        expect([a.damage, a.attackSpeed, a.range], [damage, '—', '∞']);
      }
    });

    test('projectiles: Tack Shooter 8, Adora 8, Crossbow Master 2, UCAV 10', () {
      final tack = TowerModelV2.fromJson(_load('towers', 'tack_shooter'));
      expect(tack.attacks[0].projectiles, 8);
      final adora = HeroModelV2.fromJson(_load('heroes', 'adora'));
      expect(adora.levels[17].attacks[0].projectiles, 8);
      final dart = TowerModelV2.fromJson(_load('towers', 'dart_monkey'));
      expect(dart.paths.path3[4].attacks[0].projectiles, 2);
      final etienne = HeroModelV2.fromJson(_load('heroes', 'etienne'));
      final ucav = etienne.levels[19].attacks
          .firstWhere((a) => a.label == 'ucav_perma');
      expect(ucav.projectiles, 10);
      // damage is per projectile, not multiplied
      expect(tack.attacks[0].damage, '1');
    });

    test('Bomb Shooter: no main:0 carrier', () {
      final t = TowerModelV2.fromJson(_load('towers', 'bomb_shooter'));
      expect(t.paths.path1[0].attacks[0].damage, '1');
    });

    test('Mermonkey: trance_totem deals 0', () {
      final t = TowerModelV2.fromJson(_load('towers', 'mermonkey'));
      final all = [
        for (final u in [...t.paths.path1, ...t.paths.path2, ...t.paths.path3])
          ...u.attacks,
      ];
      expect(all.firstWhere((a) => a.label == 'trance_totem').damage, '0');
    });

    test('old sentinels are gone from attack stats', () {
      // 9999999 (range/damage/pierce) and 99999.0s (attack speed) were replaced
      // by "unlimited" / "N/A". versionDiff text may still quote old values.
      void check(Object? o, String where) {
        if (o is Map) {
          for (final e in o.entries) {
            if (e.key == 'versionDiff' || e.key == 'versionDiffHistory') continue;
            if ((e.key == 'attacks' || e.key == 'subTowerAttacks') &&
                e.value is List) {
              for (final a in (e.value as List).whereType<Map>()) {
                for (final k in ['range', 'damage', 'pierce']) {
                  expect('${a[k]}'.contains('9999999'), isFalse,
                      reason: '$where ${a['label']} $k');
                }
                expect('${a['attackSpeed']}'.startsWith('99999'), isFalse,
                    reason: '$where ${a['label']} attackSpeed');
              }
            }
            check(e.value, where);
          }
        } else if (o is List) {
          for (final v in o) {
            check(v, where);
          }
        }
      }

      for (final f in [..._files('towers'), ..._files('heroes')]) {
        check(json.decode(f.readAsStringSync()), f.path);
      }
    });
  });
}
