import 'package:flutter_test/flutter_test.dart';
import 'package:btd6wiki/utilities/attack_labels.dart';

void main() {
  group('attackLabel', () {
    test('main and plain labels', () {
      expect(attackLabel('main'), 'Attack');
      expect(attackLabel('acidic_mixture'), 'Acidic Mixture');
      expect(attackLabel(' fireball'), 'Fireball');
      expect(attackLabel('2'), '2');
    });

    test("an entity's main attack can have its own name", () {
      expect(attackLabel('main', entityId: 'etienne'), 'Drone');
      expect(attackLabel('main', entityId: 'corvus'), 'Attack');
      expect(mainAttackName('etienne'), 'Drone');
      expect(mainAttackName(null), isNull);
    });

    test('repeated names collapse (Corvus spells, Heli)', () {
      expect(attackLabel('spear_attack_spear'), 'Spear');
      expect(attackLabel('ember_attack_ember'), 'Ember');
      expect(attackLabel('storm_attack_storm'), 'Storm');
      expect(attackLabel('ancestral_might_ancestral_might'), 'Ancestral Might');
      expect(attackLabel('malevolence_attack_malevolence'), 'Malevolence');
      expect(attackLabel('downdraft_downdraft'), 'Downdraft');
    });

    test('air unit model prefix is dropped', () {
      expect(attackLabel('air_unit_model_attack-red_tipped_darts'),
          'Attack Red Tipped Darts');
      expect(attackLabel('air_unit_model_ballistic_missile_ballistic_missile'),
          'Ballistic Missile');
    });

    test('spawned and summoned towers have names', () {
      expect(attackLabel('spirit_tower'), 'Spirit');
      expect(attackLabel('ucav_perma'), 'UCAV (permanent)');
      expect(attackLabel('ucav'), 'UCAV');
      expect(attackLabel('sentry_boom'), 'Sentry · Boom');
      expect(attackLabel('buccaneer_plane'), 'Plane');
      expect(attackLabel('masqued_macaque_moab_smack_attack'),
          'Masqued Macaque · MOAB Smack');
    });
  });

  group('isSpawnedAttack', () {
    test('labels from the attacks lists (handoff 4.3)', () {
      for (final l in [
        'ucav_perma',
        'spirit_tower',
        'sentry',
        'sentry_paragon',
        'comanche_defence_heli_primary_darts',
        'buccaneer_plane_radial',
        'perma_phoenix',
        'dark_phoenix',
        'tree_tornado',
        'trance_totem',
      ]) {
        expect(isSpawnedAttack(l), isTrue, reason: l);
      }
    });

    test('own attacks and ability-only sub towers are not', () {
      for (final l in [
        'main',
        'spear_attack_spear',
        'ancestral_might_ancestral_might',
        'weapon secondary',
        'ucav',
        'drone_swarm_drone',
      ]) {
        expect(isSpawnedAttack(l), isFalse, reason: l);
      }
    });
  });
}
