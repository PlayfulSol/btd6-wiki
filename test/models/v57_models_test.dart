import 'package:flutter_test/flutter_test.dart';
import 'package:btd6wiki/models/bloons/boss/boss_health_class.dart';
import 'package:btd6wiki/models/towers/common/attack_class.dart';
import 'package:btd6wiki/models/towers/common/hero_level_class.dart';
import 'package:btd6wiki/models/towers/common/upgrade_class.dart';
import 'package:btd6wiki/presentation/widgets/common/stats_and_changes.dart'
    show attackTiles;

void main() {
  group('Attack (v57)', () {
    test('reads per-attack damageType, defaults to empty', () {
      expect(Attack.fromJson({'damageType': 'Sharp'}).damageType, 'Sharp');
      expect(Attack.fromJson({}).damageType, '');
    });

    test('formats nested and multi-type damage modifiers', () {
      final a = Attack.fromJson({
        'damageModifiers': {
          'on impact': {'boss': 5, 'moabs': 2},
          'ceramic,moabs,lead': 3,
          'zomg': 1.5,
        },
      });
      expect(a.damageModifiers,
          'On Impact · Boss: +5, On Impact · MOABs: +2, Ceramic, MOABs, Lead: +3, ZOMG: +1.5');
    });

    test('dotted modifier keys read as words', () {
      expect(
          Attack.fromJson({
            'damageModifiers': {'cluster.boss': 1, 'second_cluster.moabs': 2},
          }).damageModifiers,
          'Cluster · Boss: +1, Second Cluster · MOABs: +2');
    });

    test('attackSpeed is limited to 3 decimals', () {
      expect(Attack.fromJson({'attackSpeed': '0.0325125s'}).attackSpeed,
          '0.033s');
    });
  });

  group('Attack stat forms (2026-10-15 data)', () {
    test('unlimited range, damage and pierce show as infinity', () {
      final a = Attack.fromJson(
          {'range': 'unlimited', 'damage': 'unlimited', 'pierce': 'unlimited'});
      expect(a.range, '∞');
      expect(a.damage, '∞');
      expect(a.pierce, '∞');
    });

    test('numbers and N/A attack speed', () {
      final a = Attack.fromJson(
          {'range': 80, 'damage': '4', 'pierce': '9', 'attackSpeed': '0.55s'});
      expect([a.range, a.damage, a.pierce, a.attackSpeed],
          ['80', '4', '9', '0.55s']);
      expect(Attack.fromJson({'attackSpeed': 'N/A'}).attackSpeed, '—');
      expect(Attack.fromJson({'damage': '0.5'}).damage, '0.5');
    });

    test('objects: no main key needed, unlimited values', () {
      final a = Attack.fromJson({
        'damage': {'impact': 1, 'on impact': 1},
        'pierce': {'impact': 'unlimited', 'frag': 4},
      });
      expect(a.damage, 'Impact: 1, On Impact: 1');
      expect(a.pierce, 'Impact: ∞, Frag: 4');
    });

    test('numeric labels stay strings', () {
      expect(Attack.fromJson({'label': '2'}).label, '2');
    });

    test('projectiles defaults to 1 and is read as an int', () {
      expect(Attack.fromJson({}).projectiles, 1);
      expect(Attack.fromJson({'projectiles': 8}).projectiles, 8);
    });

    test('Projectiles row only when more than one, damage not multiplied', () {
      List<String> labels(Attack a) => attackTiles(a).map((t) => t.$1).toList();
      final one = Attack.fromJson({'damage': '1', 'pierce': '1'});
      final eight = Attack.fromJson({'damage': '1', 'pierce': '1', 'projectiles': 8});
      expect(labels(one), isNot(contains('Projectiles')));
      expect(labels(eight), contains('Projectiles'));
      final tiles = {for (final t in attackTiles(eight)) t.$1: t.$2};
      expect(tiles['Projectiles'], '8');
      expect(tiles['Damage'], '1');
      expect(tiles['Pierce'], '1');
    });
  });

  group('Ability (2026-10-15 data)', () {
    test('reads subTowerAttacks: none, one, several', () {
      expect(Ability.fromJson({'label': 'a'}).subTowerAttacks, isEmpty);
      final one = Ability.fromJson({
        'label': 'ucav_ability',
        'cooldown': 75.0,
        'subTowerAttacks': [
          {'label': 'ucav', 'damage': '12', 'range': 2000}
        ],
      });
      expect(one.subTowerAttacks.single.label, 'ucav');
      final many = Ability.fromJson({
        'label': 'transform_ability',
        'subTowerAttacks': [
          {'label': 'masqued_macaque'},
          {'label': 'masqued_macaque_moab_smack_attack'},
        ],
      });
      expect(many.subTowerAttacks.map((a) => a.label),
          ['masqued_macaque', 'masqued_macaque_moab_smack_attack']);
    });

    test('extra scalars are read, null and missing are skipped', () {
      final ab = Ability.fromJson({
        'label': 'stomp_ability',
        'cooldown': 40.0,
        'stunDuration': 6.0,
        'buffRange': null,
        'damageBonus': 0.0,
        'glueLayers': 5,
        'maxCashPerRound': 'unlimited',
      });
      expect(ab.extras, [
        ('Stun', '6s'),
        ('Damage Bonus', '0'),
        ('Max Cash Per Round', '∞'),
        ('Glue Layers', '5'),
      ]);
    });
  });

  group('Ability (v57)', () {
    test('reads attacks, limits, passive and mechanics', () {
      final ab = Ability.fromJson({
        'label': 'ability_0',
        'cooldown': 30,
        'maxActivationsPerRound': 3,
        'maxActivationsPerGame': -1,
        'passive': true,
        'activateOnLivesLost': true,
        'attacks': [
          {'label': 'main', 'damage': '5', 'damageType': 'Normal'}
        ],
        'mechanics': {
          'emission': {'count': 1}
        },
      });
      expect(ab.attacks.single.damageType, 'Normal');
      expect(ab.maxActivationsPerRound, 3);
      expect(ab.maxActivationsPerGame, -1);
      expect(ab.passive, isTrue);
      expect(ab.activateOnLivesLost, isTrue);
      expect(ab.mechanics, {
        'emission': {'count': 1}
      });
    });

    test('old ability JSON still parses', () {
      final ab = Ability.fromJson({'label': 'ability_0', 'cooldown': 20});
      expect(ab.attacks, isEmpty);
      expect(ab.maxActivationsPerRound, isNull);
      expect(ab.passive, isFalse);
      expect(ab.mechanics, isNull);
    });
  });

  group('mechanics', () {
    final base = {
      'name': 'x',
      'image': 'x.webp',
      'unlock': '0 XP',
      'upgradeBody': '',
      'cost': {'easy': '1', 'medium': '1', 'hard': '1', 'impoppable': '1'},
    };

    test('upgrade keeps mechanics, missing or empty is null', () {
      expect(
          TowerUpgrade.fromJson({
            ...base,
            'mechanics': {
              'slow': {'lifespan': 18}
            }
          }).mechanics,
          {
            'slow': {'lifespan': 18}
          });
      expect(TowerUpgrade.fromJson(base).mechanics, isNull);
      expect(TowerUpgrade.fromJson({...base, 'mechanics': {}}).mechanics,
          isNull);
    });

    test('hero level keeps mechanics', () {
      expect(
          HeroLevelData.fromJson({
            'mechanics': {
              'focusStance': {'swapWeapon': true}
            }
          }).mechanics,
          {
            'focusStance': {'swapWeapon': true}
          });
    });
  });

  group('BossMinion (v57)', () {
    final base = {'id': 'm', 'name': 'M', 'image': 'm.webp'};

    test('flat values (old format)', () {
      final m = BossMinion.fromJson({
        ...base,
        'isMoab': true,
        'speed': 20.0,
        'health': 100,
      });
      expect(m.isMoab.flat, isTrue);
      expect(m.speed!.flat, 20.0);
      expect(m.distributeDamageToChildren, isNull);
    });

    test('per-tier lists for speed, isMoab and distributeDamageToChildren', () {
      final m = BossMinion.fromJson({
        ...base,
        'isMoab': {
          'normal': [true, false],
          'elite': [false, false]
        },
        'distributeDamageToChildren': {
          'normal': [false, true],
          'elite': [true, true]
        },
        'speed': {
          'normal': [17.0, 18.0],
          'elite': [21.0, 23.0]
        },
      });
      expect(m.isMoab.isTiered, isTrue);
      expect(m.isMoab.normal, [true, false]);
      expect(m.distributeDamageToChildren!.elite, [true, true]);
      expect(m.speed!.elite, [21.0, 23.0]);
    });

    test('per-mode single numbers (previous speed format)', () {
      final m = BossMinion.fromJson({
        ...base,
        'speed': {'normal': 17.0, 'elite': 21}
      });
      expect(m.speed!.normal, [17.0]);
      expect(m.speed!.elite, [21.0]);
    });
  });
}
