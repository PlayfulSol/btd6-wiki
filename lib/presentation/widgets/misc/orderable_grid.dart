import 'package:context_menus/context_menus.dart';
import 'package:reorderables/reorderables.dart';
import 'package:provider/provider.dart';
import 'package:material_ui/material_ui.dart';
import '/hive/favorite_model.dart';
import '/analytics/analytics.dart';
import '/presentation/widgets/misc/favorite_card.dart';
import '/utilities/favorite_state.dart';

import 'draggable_pop_menu.dart';

class OrderableGrid extends StatefulWidget {
  const OrderableGrid({
    super.key,
    required this.items,
    required this.categoryType,
    required this.globalKeyGridView,
    required this.constraints,
    required this.analyticsHelper,
  });
  final List<FavoriteModel> items;
  final AnalyticsHelper analyticsHelper;

  final String categoryType;
  final GlobalKey globalKeyGridView;
  final Map<String, dynamic> constraints;

  @override
  State<OrderableGrid> createState() => _OrderableGridState();
}

class _OrderableGridState extends State<OrderableGrid> {
  final ScrollController scrollController = ScrollController();
  late List<FavoriteModel> _items;

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.items);
  }

  @override
  void didUpdateWidget(covariant OrderableGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items) {
      _items = List.from(widget.items);
    }
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> orderedItems = List.generate(
      _items.length,
      (index) => SizedBox(
        width: 120,
        height: 185,
        child: FavoriteCard(
          favItem: _items[index],
          analyticsHelper: widget.analyticsHelper,
          typeName: widget.categoryType,
          constraintsValues: widget.constraints,
        ),
      ),
    );
    return Consumer<FavoriteState>(
      builder: (context, favoriteState, child) {
        if (orderedItems.isNotEmpty) {
          return ReorderableWrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.center,
            spacing: MediaQuery.of(context).size.width * 0.02,
            runSpacing: MediaQuery.of(context).size.width * 0.02,
            reorderAnimationDuration: const Duration(milliseconds: 0),
            scrollAnimationDuration: const Duration(milliseconds: 200),
            controller: scrollController,
            padding: const EdgeInsets.all(12),
            onNoReorder: (index) {
              context.contextMenuOverlay.show(
                DraggablePopMenu(
                  selectedItem: _items[index],
                ),
              );
            },
            onReorder: (oldIndex, newIndex) {
              setState(() {
                final favItem = _items.removeAt(oldIndex);
                _items.insert(newIndex, favItem);
              });
              favoriteState.updateIndexes(widget.categoryType, _items);
            },
            children: orderedItems,
          );
        } else {
          return const SizedBox.shrink();
        }
      },
    );
  }
}
