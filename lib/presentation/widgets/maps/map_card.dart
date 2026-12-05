import 'package:auto_size_text/auto_size_text.dart';
import 'package:material_ui/material_ui.dart';
import '/models/base/base_map.dart';
import '/presentation/widgets/common/app_image.dart';
import '/utilities/images_url.dart';
import '/utilities/constants.dart';
import '/utilities/strings.dart';

Color difficultyColor(String difficulty) {
  switch (difficulty) {
    case 'Beginner':
      return GameColors.military;
    case 'Intermediate':
      return GameColors.upgrade;
    case 'Advanced':
      return GameColors.support;
    case 'Expert':
      return GameColors.danger;
    default:
      return Colors.grey;
  }
}

const _kBadgeSize = 14.0;

class MapCard extends StatefulWidget {
  final BaseMap singleMap;
  final bool isFavorite;
  final bool showChangeBadge;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onDismissChangeBadge;

  const MapCard({
    super.key,
    required this.singleMap,
    required this.isFavorite,
    this.showChangeBadge = false,
    this.onTap,
    this.onLongPress,
    this.onDismissChangeBadge,
  });

  @override
  State<MapCard> createState() => _MapCardState();
}

class _MapCardState extends State<MapCard> with SingleTickerProviderStateMixin {
  late final AnimationController _badgeController;
  late final Animation<double> _badgeScale;
  late final Animation<double> _badgeOpacity;

  @override
  void initState() {
    super.initState();
    _badgeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _badgeScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.35)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.35, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 75,
      ),
    ]).animate(_badgeController);

    _badgeOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 25),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0),
        weight: 75,
      ),
    ]).animate(_badgeController);
  }

  @override
  void dispose() {
    _badgeController.dispose();
    super.dispose();
  }

  void _dismissBadge() {
    _badgeController.forward().then((_) {
      widget.onDismissChangeBadge?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    final color = difficultyColor(widget.singleMap.difficulty);
    final colorScheme = Theme.of(context).colorScheme;

    final card = Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
                child: AppImage(
                  path: mapImage(widget.singleMap.image),
                  semanticLabel: widget.singleMap.name,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 28,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AutoSizeText(
                          capitalizeEveryWord(widget.singleMap.name),
                          maxLines: 1,
                          minFontSize: 10,
                          style: bolderNormalStyle.copyWith(fontSize: 12),
                        ),
                        Text(
                          widget.singleMap.difficulty,
                          style: subtitleStyle.copyWith(
                              fontSize: 10, color: color),
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    widget.isFavorite
                        ? Icons.star
                        : Icons.star_border_outlined,
                    size: 16,
                    color: widget.isFavorite ? GameColors.favourite : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (!widget.showChangeBadge) return card;

    return Stack(
      children: [
        card,
        Positioned(
          top: 10,
          right: 10,
          child: GestureDetector(
            onTap: widget.onDismissChangeBadge != null ? _dismissBadge : null,
            behavior: HitTestBehavior.opaque,
            child: ScaleTransition(
              scale: _badgeScale,
              child: FadeTransition(
                opacity: _badgeOpacity,
                child: Container(
                  width: _kBadgeSize,
                  height: _kBadgeSize,
                  decoration: BoxDecoration(
                    color: GameColors.danger,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: colorScheme.surface, width: 1.35),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
