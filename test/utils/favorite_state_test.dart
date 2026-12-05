import 'package:btd6wiki/utilities/favorite_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Item {
  _Item(this.id, this.name);
  final String id;
  final String name;
  final String image = 'x.webp';
  final String type = 'heroes';
}

void main() {
  late FavoriteState state;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    state = FavoriteState(await SharedPreferences.getInstance());
  });

  test('removing one of two favorites keeps the other', () {
    state.toggleFavorite(_Item('striker_jones', 'Striker Jones'));
    state.toggleFavorite(_Item('gwendolin', 'Gwendolin'));

    state.toggleFavorite(_Item('striker_jones', 'Striker Jones'));

    expect(state.getListOfType('heroes').map((e) => e.id), ['gwendolin']);
  });

  test('every toggle returns a new list instance', () {
    state.toggleFavorite(_Item('quincy', 'Quincy'));
    state.toggleFavorite(_Item('gwendolin', 'Gwendolin'));
    final before = state.getListOfType('heroes');

    state.toggleFavorite(_Item('quincy', 'Quincy'));

    // OrderableGrid.didUpdateWidget refreshes only when the list identity changes.
    expect(identical(state.getListOfType('heroes'), before), isFalse);
    expect(before.map((e) => e.id), ['quincy', 'gwendolin']);
  });
}
