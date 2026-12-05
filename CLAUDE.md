# BTD6 Wiki — Claude Project Rules

## Project Overview

Flutter wiki app for Bloons Tower Defense 6. Targets Android, iOS, and web.
Version: see `version:` in `pubspec.yaml`. Min SDK: 21, Target: 35.

## Key Dependencies

| Package | Purpose |
|---|---|
| `go_router ^18` | Navigation |
| `provider ^6` | State management |
| `flutter_reorderable_grid_view ^5` | Drag-to-reorder favorites (`OrderableGrid`); long press released in place opens the Remove menu |
| `material_ui ^1` | Material widgets and theme (replaces the deprecated `package:flutter/material.dart`) |
| `adaptive_theme ^3` | System light/dark switching |
| `carousel_slider ^5` | Image carousels on detail pages |
| `smooth_page_indicator ^3` | Dot indicators for carousels |
| `auto_size_text ^3` | Grid card name labels |
| `firebase_analytics ^13` | Analytics events |
| `shared_preferences ^2` | Favorites persistence |

No `json_serializable` — all models use hand-written `fromJson` constructors.

## Architecture

### Data loading
- **Startup**: `requests.dart` loads index files (`assets/data/index/*.json`) into `BaseModel` lists. These are passed to `MyHomePage` via `baseEntities` map.
- **Detail pages**: load their own full JSON from `assets/data/<category>/<id>.json` inside `initState` using `rootBundle.loadString`.
- Data paths are constants in `constants.dart`: `towerDataPath`, `heroDataPath`, `bloonsDataPath`, `bossesDataPath`, `mapDataPath`.

### State
- `GlobalState` (Provider): current page index, search query, filter option.
- `FavoriteState` (Provider): favorites list backed by `SharedPreferences` + Hive.
- Both consumed via `Consumer<T>` or `context.read/watch`.

### Navigation (go_router)
Routes are defined in `utilities/router.dart`:
```
/towers          → MyHomePage (index 0)
/towers/:id      → SingleTower
/heroes          → MyHomePage (index 1)
/heroes/:id      → SingleHero
/bloons          → MyHomePage (index 2)
/bloons/:id      → SingleBloon
/bosses/:id      → BossBloon
/maps            → MyHomePage (index 3)
/maps/:id        → SingleMap
/favorites       → FavoriteScreen
```

**Navigation rules:**
- Use `context.push()` when drilling from a list into a detail page.
- Use `context.go()` when navigating *laterally* between same-type pages (e.g., bloon → related bloon). This resets the stack so back always returns to the list.
- Use `context.go()` for bottom nav tab switches.
- Detail routes are built with `_detailPage` in `utilities/router.dart`, which keys the page by the real path (`/bloons/blue`). `go_router` otherwise keys pages by the route pattern (`/bloons/:id`), so a `context.go` from one bloon to another reuses the open page and its State and never reloads the data. Any new `:id` route must use `_detailPage` too.

## UI Conventions

### Detail page structure
All detail pages follow the same pattern:

```dart
// 1. Loading guard — always include AppBar so back button is available
if (loading) {
  return Scaffold(
    appBar: AppBar(),
    body: const Center(child: CircularProgressIndicator()),
  );
}

// 2. Main body — SliverAppBar with image/carousel header
// Title goes on SliverAppBar.title (NOT FlexibleSpaceBar.title — image area stays clean)
// expandedHeight is always 300
// bgAlpha adapts to dark/light mode: 0.28 dark, 0.15 light
final bgAlpha = Theme.of(context).brightness == Brightness.dark ? 0.28 : 0.15;

return Scaffold(
  body: CustomScrollView(
    slivers: [
      SliverAppBar(
        expandedHeight: 300,
        pinned: true,
        stretch: true,
        title: Text(name, style: sliverTitleStyle),  // ← title here, not in FlexibleSpaceBar
        flexibleSpace: FlexibleSpaceBar(
          background: Stack(fit: StackFit.expand, children: [
            ColoredBox(color: accentColor.withValues(alpha: bgAlpha)),
            // image or carousel
            // bottom fade: accentColor(alpha:0) → colorScheme.surface
          ]),
        ),
      ),
      SliverToBoxAdapter(child: Padding(..., child: Column(...))),
    ],
  ),
);
```

### Uniformity rules — two levels

**Component-level** (applies to every page — non-negotiable):
- All labeled content sections → `PropertyCard` (`lib/presentation/widgets/common/property_card.dart`)
- All label/value pairs → `StatRow` (`lib/presentation/widgets/common/stat_row.dart`)
- Section spacing: **12px** between every card/section, **4px** between `StatRow` items inside a card. Never use 16px as a section separator — 16px is only acceptable as trailing bottom padding at the end of a scrollable column.
- Any `ListView.builder` used inside a `Column` (e.g. for paths or levels) must set `padding: EdgeInsets.zero` — without it Flutter adds implicit top/bottom padding that breaks the 12px section rhythm.
- Badge chip below the header for the entity's category (difficulty, class, etc.)
- `sliverTitleStyle` for all AppBar titles (20px bold, no shadow)

**Layout-level** (applies only to pages with analogous content):
- **Tower and Hero** share the same layout template:
  `Description card → Stats card → Cost card → Changes → rest`
  - Targeting (hero) is a `StatRow` inside the Stats card, same as Camo (tower)
- **Bloon, Boss, Minion, Map** each have their own content structure — use the same *components* but don't force the tower/hero column arrangement onto them

**`DetailPageScaffold.headerContent` must be a normal widget, never a `Positioned`.** The scaffold wraps it in a `Padding` inside its header Stack, so a `Positioned` there throws (`BoxParentData is not a subtype of StackParentData`) and shows as a grey box in release builds. Use `headerOverlay` for anything that needs `Positioned`.

### Showing data text
Never show a raw data key or value. Use `lib/utilities/humanize.dart`: `humanizeKey` (snake/camel/dotted keys), `humanizeValue` (also turns a comma list of ids such as `TackShooter,MonkeySub` into words), `formatChangeValue` (turns `(none) -> X` into "New: X"), `attackLabel`/`abilityLabel`, and `limitDecimals`/`formatNumber` (max 3 decimals). `camelToTitle` in `utils.dart` just calls `humanizeKey`.

Stat values: `"unlimited"` is shown as `∞` and `"N/A"` (attack speed of one-shot weapons) as `—`, through `formatStat` / `humanizeValue`, also inside dict strings and mechanics rows. Attack stats no longer use `9999999`, but some `mechanics` values still do (max bounces, zone radius ...); `formatNumber` / `formatStat` / `humanizeValue` show exactly `9999999` (and `99999`, Magus Perfectus' graveyard mana) as `∞`. A `null` mechanic in an upgrade, level or paragon means it ends there and `mechanicRows` shows it as "Status: Ends here". `test/models/displayed_text_audit_test.dart` renders every tower/hero text and flags raw-looking strings. Multi-node `damage`/`pierce` are keyed by trigger and have no guaranteed `main` key; in the data they are a plain string (one node) or a real JSON object (several), read by `_parseStat` in `attack_class.dart`. Only `versionDiff` strings still hold dict JSON text (decoded in `humanizeValue`).

Attack labels: `lib/utilities/attack_labels.dart` (`attackLabel`, `isSpawnedAttack`, `mainAttackName`). The data has no marker for attacks of towers an entity creates (spawned), so those labels are a hand-kept list there; add new ones when a game version adds a spawned tower. Spawned attacks sit after the entity's own in `attacks`, and `AttacksWidget` / `rootStatsChildren` show them under "Spawned · <name>". Never use `attacks.first` as "the entity's attack" (use `rootStatsChildren`).

### Shared detail-page widgets
| Widget | File | Purpose |
|---|---|---|
| `PropertyCard` | `widgets/common/property_card.dart` | Card with tinted header strip (primary title, `surfaceContainerHighest` bg) + content area `fromLTRB(14,10,14,12)`; requires `clipBehavior: Clip.antiAlias` |
| `StatRow` | `widgets/common/stat_row.dart` | Flex 2:3 bold-label / value row |
| `CarouselWithIndicator` | `widgets/common/carousel_with_indicator.dart` | Carousel + dots; used inside level cards |

For pages with a carousel header (boss, minion, hero_skins): the dot indicator goes in a `SliverToBoxAdapter` immediately below the `SliverAppBar`, not inside the image area. Exception: hero main page puts the indicator `Positioned(bottom: 12)` inside the header Stack so it overlays the image.

### Accent colors by section
Each page uses an accent color for the header background and badge chip. Apply it with adaptive alpha (`bgAlpha = brightness == dark ? 0.28 : 0.15`), never a hardcoded `0.18`.

| Section | Accent |
|---|---|
| Towers | `GameColors.forClass(tower.classType)` (Primary=blue, Military=olive, Magic=purple, Support=orange) |
| Heroes | `GameColors.hero` (`#9C6634` monkey brown) |
| Bloons | `colorScheme.tertiaryContainer` (or `GameColors.moab` for MOAB-class) |
| Bosses & Minions | `GameColors.danger` (`#E53935` red) |
| Maps (difficulty) | `difficultyColor()` from `map_card.dart` |

### GameColors semantic palette (`constants.dart`)
```dart
GameColors.primary   // #1E88E5 — Primary Monkeys
GameColors.military  // #6B8E23 — Military Monkeys
GameColors.magic     // #8E24AA — Magic Monkeys
GameColors.support   // #FB8C00 — Support Monkeys
GameColors.upgrade   // #F4BE1A — XP/upgrade gold
GameColors.hero      // #9C6634 — Hero accent
GameColors.danger    // #E53935 — Red Bloon / boss danger
GameColors.moab      // #0D47A1 — MOAB-class bloons
GameColors.forClass(classType) // returns the right color for a tower class
```

### Theme
- `AdaptiveTheme` with `Themes.lightTheme` / `Themes.darkTheme` in `themes/themes.dart`.
- Color schemes in `themes/color_schemes.g.dart` — dark: deep navy + orange-gold; light: warm parchment + deep amber.
- Never use `Colors.teal` — always use `Theme.of(context).colorScheme.primary`.
- Import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart` (deprecated since Flutter 3.47; the two `ThemeData`/`ColorScheme` classes are different types and do not mix).
- Do not add packages that call `MaterialLocalizations.of` / `Theme.of` from the old `package:flutter/material.dart` (e.g. the abandoned `reorderables`): under `material_ui` they throw and show a grey error box in release builds. Some packages still import the old `material.dart` but only for widgets that do not need a theme or localizations; `carousel_slider`, `smooth_page_indicator`, `context_menus` and `flutter_reorderable_grid_view` were tested on an emulator and work without any bridge. Test any new UI package in a release build. `context_menus` reads the old Material theme, so `ContextMenuOverlay` in `favorite_screen.dart` is given an explicit `buttonStyle` from the `material_ui` theme; without it the Remove label is dark in dark mode.
- Put `InkWell` inside the `Card`/`Material` it paints on, not around it (`FavoriteCard`). A widget shown in a drag-feedback overlay has no `Scaffold` above it, so an `InkWell` outside its own `Card` throws "No Material widget found" in debug builds. Test drag behavior in a debug build; release builds skip that assertion. Never use `MaterialUiCompatibilityBridge` as a fix; it is deprecated.

### Card layout for grid items (towers, heroes, maps)
MapCard-style: image fills the top (Expanded), separate bottom row with a 4px colored left-border bar + `AutoSizeText` name + subtitle + star icon. Do **not** use gradient overlays on PNG sprites (transparent backgrounds look bad).

### Text styles (all in `constants.dart`)
`subtitleStyle` (13px) · `normalStyle` (16px) · `bolderNormalStyle` (16px w600) · `smallTitleStyle` (19px bold) · `titleStyle` (21px bold) · `bigTitleStyle` (25px bold)

## Models

### Tower models
All tower/hero models live in `lib/models/towers/` (`tower/`, `hero/`, `common/`):
- `TowerModelV2` (`models/towers/tower/tower.dart`) — `unlock` field uses `?? ''` fallback
- `HeroModelV2` (`models/towers/hero/hero.dart`)
- `HeroLevelData.image` is `String?` — only present on levels with a portrait change
- `models/towers/common/stats_class.dart` is orphaned (no longer imported); do not use it.

### v57 additions (towers, heroes)
- `Attack.damageType` (per attack; the tower/hero-level `damageType` can differ), `Attack.damageModifiers` may be nested maps.
- `Ability` has `attacks`, `subTowerAttacks` (attacks of a tower the ability creates/morphs into; one or several, shown per ability), `extras` (stun/buff/cash scalars shown in the ability summary), `maxActivationsPerRound/Game` (-1 or absent = no limit), `passive`, `activateOnLivesLost`, `mechanics`.
- `Attack.projectiles` (int, default 1): projectiles one shot fires, written only when > 1. Shown as a "Projectiles" row when > 1; `damage`/`pierce` are per projectile, never multiply them. `mechanics.emission` and `mechanics.sacrifices` no longer exist in the data.
- Towers and heroes carry `camoUnlock` as free text (`"0-2-0"`, `"level 5"`).
- Optional `mechanics` object (arbitrary nested map) on tower, upgrade/paragon, hero, hero level: kept as `Map<String, dynamic>?` and rendered generically by `MechanicsCard` (`widgets/common/mechanics_card.dart`), one collapsed `MechanicTile` section per top-level key; a mechanic holding several id-keyed entries (Slow and Magma Slow) shows one small heading per entry (`mechanicGroups`) so rows only carry the field name; a heading that just repeats the section's own title is left out. Internal game ids (`mutationId`, `mutatorId`, listed in `hiddenDataKeys` in `humanize.dart`) stay in the data but are never shown, neither as mechanics rows nor inside dict text; add any other id-like key there.
- `versionDiff` may hold `attacks[..]`, `abilities[..]`, `mechanics.*` keys, so tower/hero pages put every non-`cost.` diff under the Stats card. `ChangesWidget` labels drop the `mechanics` / `filters` path segments and the nesting in between (a row reads "Discount Zone · Tower Base Ids"), every changed mechanic is a collapsed `MechanicTile` section with only its field rows. The data already has the tower / hero name left out of id keys, no internal ids and one `mechanics.<name>: Added` entry for a new mechanic (cleaned by the parser, not here). `versionDiffHistory` (older diffs) is in the JSON but not modelled.

### Bloon models
JSON format (new, from fandom dump):
- `rbe` is an `int` — model wraps it as `[rbe.toString()]` for display
- `speed` and `speedRelative` are flat floats — `Speed` is constructed directly, not via `Speed.fromJson`
- `rounds` uses `{normal: {"roundNum": count}, alternate: {...}}` — `Rounds._parseRounds()` converts to `["Round N: count"]` strings
- `children`/`parents` have `{id, count, image}` — no `name` field, derived from `id`
- `variants` have `{id, image, firstAppearance, isCamo, ...}` — `name` and `appearances` are derived

### Boss minions
`speed`, `isMoab`, `distributeDamageToChildren` are a flat value or `{normal: [...], elite: [...]}` per boss tier; `BossMinion` models them as `TieredValue<T>`. Bosses can carry `versionDiff`/`changes`.

### Map model
`MapModel` fields are all nullable — new JSONs omit fields they don't have. `single_map.dart` guards every section with `if (field != null && field!.isNotEmpty)`.

## Analytics
Use `AnalyticsHelper` (wraps Firebase). Log screen views in `initState`, log widget interactions (`widgetEngagement` event) in callbacks. Constants in `analytics/analytics_constants.dart`.

## Asset structure
```
assets/data/index/       ← startup index JSONs (id, name, type, image only)
assets/data/towers/      ← full tower JSONs
assets/data/heroes/      ← full hero JSONs
assets/data/bloons/      ← full bloon JSONs
assets/data/bosses/      ← full boss JSONs
assets/data/maps/        ← full map JSONs
assets/images/towers/    ← .webp tower portraits
assets/images/heroes/    ← .webp hero portraits
assets/images/bloons/    ← .webp bloon images
assets/images/bosses/    ← .webp boss images
assets/images/maps/      ← .webp map images
assets/images/minions/   ← .webp minion images
```
Image path helpers are in `utilities/images_url.dart` (`towerImage()`, `heroImage()`, `bloonImage()`, `bossImage()`, `minionImage()`, `mapImage()`).
