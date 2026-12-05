import 'package:context_menus/context_menus.dart';
import 'package:flutter_reorderable_grid_view/widgets/widgets.dart';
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
  bool _reordered = false;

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
    final spacing = MediaQuery.of(context).size.width * 0.02;
    return Consumer<FavoriteState>(
      builder: (context, favoriteState, child) {
        if (_items.isEmpty) return const SizedBox.shrink();
        return SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(12),
          child: ReorderableBuilder<FavoriteModel>.wrap(
            // onDragEnd runs right before onReorder, and onReorder only runs
            // when the card moved. A long press released in place opens the menu.
            onDragEnd: (index) {
              _reordered = false;
              final overlay = context.contextMenuOverlay;
              Future.microtask(() {
                if (!mounted || _reordered) return;
                overlay.show(DraggablePopMenu(selectedItem: _items[index]));
              });
            },
            onReorder: (reorderedListFunction) {
              _reordered = true;
              setState(() {
                _items = reorderedListFunction(_items);
              });
              favoriteState.updateIndexes(widget.categoryType, _items);
            },
            builder: (children) => Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.center,
              spacing: spacing,
              runSpacing: spacing,
              children: children,
            ),
            children: [
              for (final item in _items)
                SizedBox(
                  key: ValueKey('${item.type}/${item.id}'),
                  width: 120,
                  height: 185,
                  child: FavoriteCard(
                    favItem: item,
                    analyticsHelper: widget.analyticsHelper,
                    typeName: widget.categoryType,
                    constraintsValues: widget.constraints,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
