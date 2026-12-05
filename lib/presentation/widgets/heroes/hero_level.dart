import 'package:carousel_slider/carousel_slider.dart';
import 'package:material_ui/material_ui.dart';
import '/models/towers/common/hero_level_class.dart';
import '/presentation/widgets/common/app_image.dart';
import '/presentation/widgets/common/carousel_with_indicator.dart';
import '/presentation/widgets/common/mechanics_card.dart';
import '/presentation/widgets/common/stat_row.dart';
import '/presentation/widgets/common/stats_and_changes.dart';
import '/analytics/analytics_constants.dart';
import '/analytics/analytics.dart';
import '/utilities/images_url.dart';
import '/utilities/constants.dart';

class HeroLevel extends StatefulWidget {
  final List<String> heroImages;
  final String heroName;
  final String heroId;
  final HeroLevelData level;
  final bool shouldShowLevelImage;
  final AnalyticsHelper analyticsHelper;

  const HeroLevel({
    super.key,
    required this.heroId,
    required this.level,
    required this.shouldShowLevelImage,
    required this.heroImages,
    required this.heroName,
    required this.analyticsHelper,
  });

  @override
  State<HeroLevel> createState() => _HeroLevelState();
}

class _HeroLevelState extends State<HeroLevel> {
  final controller = CarouselSliderController();
  int activeIndex = 0;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
      collapsedBackgroundColor: colorScheme.surfaceContainerHighest,
      title: Row(
        children: [
          Text(
            'Level ${widget.level.name}',
            style: titleStyle.copyWith(color: colorScheme.primary),
          ),
          if (widget.level.versionDiff != null)
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(left: 8),
              decoration: BoxDecoration(
                color: GameColors.danger,
                shape: BoxShape.circle,
                border: Border.all(
                    color: colorScheme.surfaceContainerHighest, width: 1.5),
              ),
            ),
        ],
      ),
      onExpansionChanged: (bool value) {
        widget.analyticsHelper.logEvent(
          name: widgetEngagement,
          parameters: {
            'screen': widget.heroId,
            'widget': expansionTile,
            'value': 'hero_${widget.level.name}_$value',
          },
        );
      },
      children: [
        if (widget.shouldShowLevelImage)
          LayoutBuilder(
            builder: (context, constraints) {
              final sw = MediaQuery.of(context).size.width;
              final imgW = sw > 600 ? 400.0 : sw * 0.56;
              final carH = sw > 600 ? 360.0 : sw * 0.5;
              final vf = sw > 600 ? 0.8 : 0.64;
              return CarouselWithIndicator(
                itemCount: widget.heroImages.length,
                controller: controller,
                activeIndex: activeIndex,
                height: carH,
                viewportFraction: vf,
                activeDotColor: colorScheme.primary,
                dotColor: colorScheme.outline.withValues(alpha: 0.4),
                onPageChanged: (i) => setState(() => activeIndex = i),
                itemBuilder: (ctx, i) => AppImage(
                  path: heroImage(widget.heroImages[i]),
                  width: imgW,
                ),
              );
            },
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.level.upgrade != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Unlocks: ${widget.level.upgrade}',
                    style: subtitleStyle.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (widget.level.upgradeBody != null) ...[
                  const SizedBox(height: 6),
                  Text(widget.level.upgradeBody!, style: normalStyle),
                ],
                const SizedBox(height: 8),
              ],
              Text(widget.level.description, style: normalStyle),
              const SizedBox(height: 10),
              Divider(height: 1, color: colorScheme.outlineVariant),
              const SizedBox(height: 8),
              StatTile(label: 'XP Cost', value: widget.level.xpCost),
              if (widget.level.attacks.isNotEmpty ||
                  widget.level.abilities.isNotEmpty) ...[
                const SizedBox(height: 12),
                AttacksWidget(
                  attacks: widget.level.attacks,
                  abilities: widget.level.abilities,
                  entityId: widget.heroId,
                ),
              ],
              if (widget.level.mechanics != null) ...[
                const SizedBox(height: 12),
                MechanicsCard(mechanics: widget.level.mechanics!),
              ],
              if (widget.level.versionDiff != null) ...[
                const SizedBox(height: 12),
                ChangesWidget(changes: widget.level.versionDiff!, attacks: widget.level.attacks, abilities: widget.level.abilities),
              ],
            ],
          ),
        ),
      ],
    ),
    );
  }
}
