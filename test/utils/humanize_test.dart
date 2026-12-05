import 'package:flutter_test/flutter_test.dart';
import 'package:btd6wiki/presentation/widgets/common/mechanics_card.dart';
import 'package:btd6wiki/utilities/humanize.dart';

void main() {
  group('humanizeKey', () {
    final cases = {
      'cluster.boss': 'Cluster · Boss',
      'second_cluster.moabs': 'Second Cluster · MOABs',
      'on impact.ceramic': 'On Impact · Ceramic',
      'acidPool': 'Acid Pool',
      'path1MinTier': 'Path 1 Min Tier',
      'DamageAllBfbUp': 'Damage All BFB Up',
      'Ice:Regular:Freeze_2': 'Ice · Regular · Freeze 2',
      'Ice: MermonkeyFreeze_2': 'Ice · Mermonkey Freeze 2',
      'FlurryEmission1': 'Flurry Emission 1',
      'Range:Etienne2': 'Range · Etienne 2',
      '-carpet_bomb': 'Carpet Bomb',
      ' radial': 'Radial',
      'air_unit_model_anti-moab_missile': 'Air Unit Model Anti MOAB Missile',
      'weapon_4': 'Weapon 4',
      'lead,fortified': 'Lead, Fortified',
      'bfb': 'BFB',
      'magic_35001': 'Magic 35001',
    };
    cases.forEach((raw, expected) {
      test(raw, () => expect(humanizeKey(raw), expected));
    });
  });

  group('humanizeValue', () {
    test('JSON object text', () {
      expect(humanizeValue('{"main": 1, "on impact": 100}'),
          'Main: 1 · On Impact: 100');
    });
    test('identifiers', () {
      expect(humanizeValue('TansformingTonic'), 'Tansforming Tonic');
      expect(humanizeValue('morph_mutator'), 'Morph Mutator');
      expect(humanizeValue('Village:PrimaryTraining:Range'),
          'Village · Primary Training · Range');
      expect(humanizeValue('Bfb'), 'BFB');
    });
    test('left alone', () {
      expect(humanizeValue('1.3s'), '1.3s');
      expect(humanizeValue('Sharp'), 'Sharp');
      expect(humanizeValue('right (1)'), 'right (1)');
    });
    test('booleans', () {
      expect(humanizeValue('True'), 'Yes');
      expect(humanizeValue('False'), 'No');
    });
  });

  group('limitDecimals', () {
    test('rounds to 3 decimals and trims zeros', () {
      expect(limitDecimals('0.45714286'), '0.457');
      expect(limitDecimals('0.0325125s'), '0.033s');
      expect(limitDecimals('0.6300001s'), '0.63s');
      expect(limitDecimals('0.2375s -> 0.475s'), '0.238s -> 0.475s');
    });
    test('keeps short numbers and plain text', () {
      expect(limitDecimals('1.125s'), '1.125s');
      expect(limitDecimals('0.042'), '0.042');
      expect(limitDecimals('99999.0s'), '99999.0s');
      expect(limitDecimals('Sharp'), 'Sharp');
    });
  });

  group('formatChangeValue', () {
    test('(none) -> X is a new entry', () {
      expect(formatChangeValue('(none) -> 0.45714286'), 'New: 0.457');
      expect(formatChangeValue('(none) -> True'), 'New: Yes');
    });
    test('X -> (none) is a removal', () {
      expect(formatChangeValue('5 -> (none)'), 'Removed (was 5)');
    });
    test('normal comparison keeps the arrow', () {
      expect(formatChangeValue('Energy -> Plasma'), 'Energy -> Plasma');
      expect(formatChangeValue('480 -> 450'), '480 -> 450');
    });
  });

  group('formatStat', () {
    test('unlimited and N/A become symbols', () {
      expect(formatStat('unlimited'), '∞');
      expect(formatStat('N/A'), '—');
      expect(humanizeValue('unlimited'), '∞');
      expect(humanizeValue('{"main": 1, "wind": "unlimited"}'),
          'Main: 1 · Wind: ∞');
    });
    test('numbers and times keep their value', () {
      expect(formatStat(55), '55');
      expect(formatStat('0.55s'), '0.55s');
      expect(formatStat('0.0325125s'), '0.033s');
      expect(formatStat(null), '');
    });
  });

  group('labels', () {
    test('attack and ability labels', () {
      expect(abilityLabel('ability_0'), 'Ability');
      expect(abilityLabel('overcharge_ability_paragon'), 'Overcharge Paragon');
      expect(abilityLabel('isabm'), 'ISABM');
    });
  });

  group('no-cap value 9999999 and null mechanics', () {
    test('9999999 is shown as infinity everywhere a value is formatted', () {
      expect(formatNumber(9999999), '∞');
      expect(formatNumber(9999999.0), '∞');
      expect(formatStat('9999999'), '∞');
      expect(humanizeValue('9999999'), '∞');
      expect(formatChangeValue('9999999 -> (none)'), 'Removed (was ∞)');
      expect(formatChangeValue('5 -> 9999999'), '5 -> ∞');
    });

    test('other large numbers are left alone', () {
      expect(formatNumber(99999999), '99999999');
      expect(humanizeValue('9999'), '9999');
    });

    test('a null mechanic reads as ending, not as the text null', () {
      expect(mechanicRows(null), [('Status', 'Ends here')]);
      expect(mechanicRows({'a': null}), [('A', '—')]);
      expect(mechanicRows({'maxBounces': 9999999}), [('Max Bounces', '∞')]);
    });
  });
}
