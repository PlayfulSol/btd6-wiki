import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:btd6wiki/models/towers/common/attack_class.dart';
import 'package:btd6wiki/presentation/widgets/common/stats_and_changes.dart';

Widget _wrap(Widget child) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  testWidgets('own attack, spawned attack and sub-tower attacks are separated',
      (tester) async {
    final attacks = parseAttacks([
      {'label': 'main', 'damage': '4', 'pierce': '9', 'attackSpeed': '0.55s', 'range': 80},
      {'label': 'ucav_perma', 'damage': '2', 'pierce': '25', 'attackSpeed': '0.6s', 'range': 'unlimited'},
    ]);
    final abilities = parseAbilities([
      {
        'label': 'drone_swarm_ability',
        'cooldown': 50.0,
        'subTowerAttacks': [
          {'label': 'drone_swarm_drone', 'damage': '4', 'pierce': '9', 'attackSpeed': '0.55s', 'range': 80},
        ],
      },
      {
        'label': 'ucav_ability',
        'cooldown': 75.0,
        'subTowerAttacks': [
          {'label': 'ucav', 'damage': '12', 'pierce': '30', 'attackSpeed': 'N/A', 'range': 2000},
        ],
      },
    ]);

    await tester.pumpWidget(_wrap(
        AttacksWidget(attacks: attacks, abilities: abilities, entityId: 'etienne')));

    expect(find.text('Drone'), findsOneWidget);
    expect(find.text('Spawned · UCAV (permanent)'), findsOneWidget);
    expect(find.text('Drone Swarm · Swarm Drone'), findsOneWidget);
    expect(find.text('Ucav · UCAV'), findsOneWidget);
    expect(find.text('∞'), findsWidgets);
    expect(find.text('—'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
