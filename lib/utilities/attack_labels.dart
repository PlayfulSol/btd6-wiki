import 'humanize.dart';

// Attack labels come straight from the game export, so many are not readable
// ("spear_attack_spear", "air_unit_model_attack-seeking"). The data has no
// marker for an attack that belongs to a tower another tower creates (a
// "spawned" attack), so the labels are listed here by hand. Add new ones when a
// game version introduces a spawned tower (see the fandom dump handoff, 4.3).

/// Spawned-tower attacks that sit in an `attacks` list after the entity's own.
const _spawnedAttackNames = <String, String>{
  'ucav_perma': 'UCAV (permanent)',
  'spirit_tower': 'Spirit',
  'sentry': 'Sentry',
  'sentry_crushing': 'Sentry · Crushing',
  'sentry_boom': 'Sentry · Boom',
  'sentry_cold': 'Sentry · Cold',
  'sentry_energy': 'Sentry · Energy',
  'sentry_paragon': 'Paragon Sentry',
  'comanche_defence_heli_primary_darts': 'Comanche Defense · Primary Darts',
  'comanche_defence_heli_ballistic_missile':
      'Comanche Defense · Ballistic Missile',
  'buccaneer_plane': 'Plane',
  'buccaneer_plane_radial': 'Plane · Radial',
  'buccaneer_plane_anti_moab_missile': 'Plane · Anti-MOAB Missile',
  'buccaneer_paragon_plane': 'Paragon Plane',
  'buccaneer_paragon_plane_radial': 'Paragon Plane · Radial',
  'perma_phoenix': 'Permanent Phoenix',
  'dark_phoenix': 'Dark Phoenix',
  'dark_phoenix_dark_flaming_balls': 'Dark Phoenix · Flaming Balls',
  'tree_tornado': 'Tree Tornado',
  'trance_totem': 'Trance Totem',
};

/// Spawned-tower attacks that only appear inside an ability's
/// `subTowerAttacks` (always spawned, so they are not in [isSpawnedAttack]).
const _subTowerNames = <String, String>{
  'drone_swarm_drone': 'Swarm Drone',
  'ucav': 'UCAV',
  'masqued_macaque': 'Masqued Macaque',
  'masqued_macaque_moab_smack_attack': 'Masqued Macaque · MOAB Smack',
  'marine': 'Marine',
  'transformed_base_monkey': 'Transformed Monkey',
  'sentry_paragon_blue': 'Paragon Sentry · Blue',
  'sentry_paragon_blue_spawner': 'Paragon Sentry · Blue Spawner',
  'sentry_paragon_green': 'Paragon Sentry · Green',
  'sentry_paragon_green_spawner': 'Paragon Sentry · Green Spawner',
  'sentry_paragon_red': 'Paragon Sentry · Red',
  'sentry_paragon_red_spawner': 'Paragon Sentry · Red Spawner',
  'sentry_paragon_child': 'Paragon Sentry · Child',
};

/// The `main` attack of these entities is not the entity's own weapon.
const _mainAttackNames = <String, String>{
  // Etienne has no weapon of his own; his `main` attack is the Drone.
  'etienne': 'Drone',
};

// "spear_attack_spear" / "downdraft_downdraft" -> the repeated name.
final _repeatedName = RegExp(r'^(.+?)(?:_attack)?_\1$');
const _modelPrefix = 'air_unit_model_';

/// Whether [label] is an attack of a tower that the entity creates, listed in
/// the entity's own `attacks`.
bool isSpawnedAttack(String label) =>
    _spawnedAttackNames.containsKey(label.trim());

/// The name for the entity's `main` attack, when it is not just "Attack".
String? mainAttackName(String? entityId) => _mainAttackNames[entityId];

/// Readable name for an attack label. [entityId] only matters for `main`.
String attackLabel(String label, {String? entityId}) {
  final l = label.trim();
  if (l == 'main') return mainAttackName(entityId) ?? 'Attack';
  final mapped = _spawnedAttackNames[l] ?? _subTowerNames[l];
  if (mapped != null) return mapped;
  final bare = l.startsWith(_modelPrefix) ? l.substring(_modelPrefix.length) : l;
  final repeated = _repeatedName.firstMatch(bare);
  return humanizeKey(repeated != null ? repeated[1]! : bare);
}
