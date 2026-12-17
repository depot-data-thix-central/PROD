// lib/presentation/mon_pays/africa/africa_hub.dart
//
// THIX HUB : modes, passeport, recherche, comparateur, fiche pratique,
// services par pays et vérification visa via Supabase Edge Function.
// Périmètre volontairement sans market et sans transfert d'argent.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'africa_core.dart';

const Color _kNavy = Color(0xFF062A5E);
const Color _kNavy2 = Color(0xFF0A3D91);
const Color _kGold = Color(0xFFF2B705);
const Color _kBg = Color(0xFFF4F7FC);
const Color _kBorder = Color(0xFFE6ECF5);
const Color _kMuted = Color(0xFF64748B);

typedef AfricaItemCallback = void Function(AfricaItem item);
typedef AfricaCountryCallback = void Function(String? countryCode);
typedef AfricaAdminCallback = void Function(
  String kind,
  String? countryCode,
);

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      backgroundColor: _kNavy,
    ),
  );
}

// ============================================================================
// SECTION PRINCIPALE DU HUB
// ============================================================================
class AfricaHubSection extends ConsumerWidget {
  final HubMode mode;
  final ValueChanged<HubMode> onModeChanged;
  final String? countryCode;
  final String featuredCode;
  final List<AfricaItem> items;
  final Map<String, AfricaItem> profiles;
  final bool isAdmin;
  final AfricaCountryCallback onSelectCountry;
  final AfricaAdminCallback onOpenAdmin;
  final AfricaItemCallback onShowItem;

  const AfricaHubSection({
    super.key,
    required this.mode,
    required this.onModeChanged,
    required this.countryCode,
    required this.featuredCode,
    required this.items,
    required this.profiles,
    required this.isAdmin,
    required this.onSelectCountry,
    required this.onOpenAdmin,
    required this.onShowItem,
  });

  Country get _effectiveCountry {
    return countryByCode(countryCode ?? featuredCode) ??
        kCountries.first;
  }

  List<AfricaItem> _itemsForKind(String kind) {
    return items.where((item) {
      if (item.kind != kind) return false;
      if (countryCode == null) return true;
      return item.countryCode == _effectiveCountry.code;
    }).toList();
  }

  List<AfricaItem> get _featuredItems {
    final kinds = kHubKindsByMode[mode] ?? const <String>[];
    final result = <AfricaItem>[];
    for (final kind in kinds) {
      result.addAll(_itemsForKind(kind));
    }
    return result.take(12).toList();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final country = _effectiveCountry;
    final followed =
        ref.watch(followedCountriesProvider).valueOrNull ??
            <String>{};
    final favorites =
        ref.watch(favoriteItemIdsProvider).valueOrNull ??
            <String>{};
    final stamps =
        ref.watch(passportStampsProvider).valueOrNull ??
            <String>{};
    final kinds = kHubKindsByMode[mode] ?? const <String>[];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _modeBar(),
          const SizedBox(height: 14),
          _passportCard(
            context: context,
            ref: ref,
            country: country,
            followed: followed,
            stamps: stamps,
          ),
          const SizedBox(height: 14),
          _quickActions(context, country),
          const SizedBox(height: 14),
          _servicesCard(context, country, kinds),
          const SizedBox(height: 14),
          _featuredCard(
            context: context,
            ref: ref,
            country: country,
            favorites: favorites,
          ),
        ],
      ),
    );
  }

  Widget _modeBar() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: _cardDecoration(),
      child: SizedBox(
        height: 46,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: HubMode.values.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final value = HubMode.values[index];
            final selected = value == mode;
            return InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onModeChanged(value);
              },
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: selected ? _kNavy : _kBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: selected ? _kGold : _kBorder,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      value.icon,
                      size: 17,
                      color: selected ? _kGold : _kNavy,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      value.label,
                      style: TextStyle(
                        color: selected ? Colors.white : _kNavy,
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _passportCard({
    required BuildContext context,
    required WidgetRef ref,
    required Country country,
    required Set<String> followed,
    required Set<String> stamps,
  }) {
    final isFollowed = followed.contains(country.code);
    final hasStamp = stamps.contains(country.code);
    final progress = stamps.length / kCountries.length;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_kNavy, _kNavy2],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.14),
                    border: Border.all(color: _kGold, width: 1.5),
                  ),
                  child: Text(
                    country.flag,
                    style: const TextStyle(fontSize: 30),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PASSEPORT THIX AFRICA',
                        style: TextStyle(
                          color: _kGold,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        country.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${stamps.length} / ${kCountries.length} tampons • '
                        '${followed.length} pays suivis',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress.clamp(0, 1),
                minHeight: 7,
                backgroundColor: Colors.white24,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(_kGold),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        await toggleAfricaCountryFollow(
                          country.code,
                          !isFollowed,
                        );
                        ref.invalidate(
                          followedCountriesProvider,
                        );
                      } catch (error) {
                        if (context.mounted) {
                          _snack(context, error.toString());
                        }
                      }
                    },
                    icon: Icon(
                      isFollowed
                          ? Icons.check_circle_rounded
                          : Icons.add_circle_outline_rounded,
                      size: 18,
                    ),
                    label: Text(
                      isFollowed ? 'Pays suivi' : 'Suivre le pays',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: hasStamp
                        ? null
                        : () async {
                            try {
                              await addAfricaPassportStamp(
                                country.code,
                              );
                              ref.invalidate(
                                passportStampsProvider,
                              );
                              if (context.mounted) {
                                _snack(
                                  context,
                                  'Tampon ${country.name} ajouté.',
                                );
                              }
                            } catch (error) {
                              if (context.mounted) {
                                _snack(context, error.toString());
                              }
                            }
                          },
                    icon: const Icon(
                      Icons.approval_rounded,
                      size: 18,
                    ),
                    label: Text(
                      hasStamp ? 'Tampon obtenu' : 'Tamponner',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kGold,
                      foregroundColor: _kNavy,
                      disabledBackgroundColor: Colors.white24,
                      disabledForegroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickActions(BuildContext context, Country country) {
    final actions = <_QuickAction>[
      _QuickAction(
        icon: Icons.badge_rounded,
        label: 'Vérifier\nle visa',
        color: const Color(0xFF0A3D91),
        onTap: () => showVisaCheckSheet(
          context,
          fromCountryCode: kDrcCode,
          toCountryCode: country.code,
        ),
      ),
      _QuickAction(
        icon: Icons.compare_arrows_rounded,
        label: 'Comparer\nles pays',
        color: const Color(0xFF047857),
        onTap: () => showCountryComparator(
          context,
          profiles: profiles,
          firstCountryCode: country.code,
        ),
      ),
      _QuickAction(
        icon: Icons.info_rounded,
        label: 'Fiche\npratique',
        color: const Color(0xFFB45309),
        onTap: () => showCountryPractical(
          context,
          country: country,
          profile: profiles[country.code],
          items: items,
          isAdmin: isAdmin,
          onShowItem: onShowItem,
          onOpenAdmin: onOpenAdmin,
        ),
      ),
      _QuickAction(
        icon: Icons.search_rounded,
        label: 'Recherche\nglobale',
        color: const Color(0xFF6D28D9),
        onTap: () => showAfricaGlobalSearch(
          context,
          items: items,
          onSelectCountry: onSelectCountry,
          onShowItem: onShowItem,
        ),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: actions.length,
      gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.82,
      ),
      itemBuilder: (context, index) {
        final action = actions[index];
        return InkWell(
          onTap: action.onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(9),
            decoration: _cardDecoration(radius: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: action.color.withOpacity(0.12),
                  ),
                  child: Icon(
                    action.icon,
                    color: action.color,
                    size: 23,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  action.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _kNavy,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _servicesCard(
    BuildContext context,
    Country country,
    List<String> kinds,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Services ${mode.label}',
            subtitle: mode.description,
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: kinds.length,
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, index) {
              final kind = kinds[index];
              final def = kindDefFor(kind);
              final list = _itemsForKind(kind);
              return InkWell(
                onTap: () {
                  if (list.isEmpty) {
                    if (isAdmin) {
                      onOpenAdmin(kind, country.code);
                    } else {
                      _snack(
                        context,
                        '${def.label} : contenu bientôt disponible.',
                      );
                    }
                    return;
                  }
                  showAfricaKindList(
                    context,
                    title: def.label,
                    items: list,
                    onShowItem: onShowItem,
                    onAdd: isAdmin
                        ? () => onOpenAdmin(kind, country.code)
                        : null,
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _kBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _kBorder),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              def.icon,
                              color: _kNavy2,
                              size: 27,
                            ),
                            const SizedBox(height: 7),
                            Text(
                              def.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _kNavy,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                height: 1.12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (list.isNotEmpty)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _kNavy,
                              borderRadius:
                                  BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${list.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _featuredCard({
    required BuildContext context,
    required WidgetRef ref,
    required Country country,
    required Set<String> favorites,
  }) {
    final list = _featuredItems;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'À la une : ${mode.label}',
            subtitle: countryCode == null
                ? 'Sélection panafricaine publiée par l’administration.'
                : 'Contenus publiés pour ${country.name}.',
          ),
          const SizedBox(height: 14),
          if (list.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _kBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.inbox_rounded,
                    color: _kMuted,
                    size: 34,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Aucun contenu publié dans ce mode pour le moment.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _kMuted),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => onOpenAdmin(
                        (kHubKindsByMode[mode] ??
                                const ['event'])
                            .first,
                        country.code,
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Publier le premier contenu'),
                    ),
                  ],
                ],
              ),
            )
          else
            SizedBox(
              height: 158,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: list.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final item = list[index];
                  return _hubItemCard(
                    context: context,
                    ref: ref,
                    item: item,
                    isFavorite: favorites.contains(item.id),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _hubItemCard({
    required BuildContext context,
    required WidgetRef ref,
    required AfricaItem item,
    required bool isFavorite,
  }) {
    final image = item.thumbnailUrl ?? '';
    final country = countryByCode(item.countryCode);

    return InkWell(
      onTap: () => onShowItem(item),
      borderRadius: BorderRadius.circular(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 224,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_kNavy, _kNavy2],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image.startsWith('http'))
                CachedNetworkImage(
                  imageUrl: image,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) =>
                      const SizedBox.shrink(),
                ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.05),
                      Colors.black.withOpacity(0.82),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _kGold,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    (item.tag ?? kindDefFor(item.kind).label)
                        .toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _kNavy,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: InkWell(
                  onTap: () async {
                    try {
                      await toggleAfricaFavorite(
                        item.id,
                        !isFavorite,
                      );
                      ref.invalidate(favoriteItemIdsProvider);
                    } catch (error) {
                      if (context.mounted) {
                        _snack(context, error.toString());
                      }
                    }
                  },
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.45),
                    ),
                    child: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isFavorite ? Colors.redAccent : Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (country != null)
                      Text(
                        '${country.flag} ${country.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _kGold,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    const SizedBox(height: 3),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                      ),
                    ),
                    if (item.subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAction {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

BoxDecoration _cardDecoration({double radius = 20}) {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: _kBorder),
    boxShadow: [
      BoxShadow(
        color: _kNavy.withOpacity(0.05),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

Widget _sectionTitle(String title, {String? subtitle}) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 4,
        height: 34,
        decoration: BoxDecoration(
          color: _kGold,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _kNavy,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _kMuted,
                  fontSize: 11.5,
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

// ============================================================================
// LISTE PAR TYPE DE CONTENU
// ============================================================================
Future<void> showAfricaKindList(
  BuildContext context, {
  required String title,
  required List<AfricaItem> items,
  required AfricaItemCallback onShowItem,
  VoidCallback? onAdd,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return _SheetShell(
        title: title,
        subtitle: '${items.length} contenu(s) publié(s)',
        action: onAdd == null
            ? null
            : IconButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  onAdd();
                },
                icon: const Icon(Icons.add_circle_rounded),
                color: _kNavy,
              ),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          itemCount: items.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = items[index];
            final image = item.thumbnailUrl ?? '';
            final country = countryByCode(item.countryCode);
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 54,
                  height: 54,
                  color: _kBg,
                  child: image.startsWith('http')
                      ? CachedNetworkImage(
                          imageUrl: image,
                          fit: BoxFit.cover,
                        )
                      : Icon(
                          kindDefFor(item.kind).icon,
                          color: _kNavy2,
                        ),
                ),
              ),
              title: Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _kNavy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                [
                  if (country != null)
                    '${country.flag} ${country.name}',
                  if (item.subtitle != null) item.subtitle!,
                ].join(' • '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.pop(sheetContext);
                onShowItem(item);
              },
            );
          },
        ),
      );
    },
  );
}

// ============================================================================
// RECHERCHE GLOBALE
// ============================================================================
Future<void> showAfricaGlobalSearch(
  BuildContext context, {
  required List<AfricaItem> items,
  required AfricaCountryCallback onSelectCountry,
  required AfricaItemCallback onShowItem,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _GlobalSearchSheet(
      items: items,
      onSelectCountry: onSelectCountry,
      onShowItem: onShowItem,
    ),
  );
}

class _GlobalSearchSheet extends StatefulWidget {
  final List<AfricaItem> items;
  final AfricaCountryCallback onSelectCountry;
  final AfricaItemCallback onShowItem;

  const _GlobalSearchSheet({
    required this.items,
    required this.onSelectCountry,
    required this.onShowItem,
  });

  @override
  State<_GlobalSearchSheet> createState() =>
      _GlobalSearchSheetState();
}

class _GlobalSearchSheetState extends State<_GlobalSearchSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final normalized = normalizeAfricaSearch(_query);
    final countries = normalized.isEmpty
        ? <Country>[]
        : kCountries.where((country) {
            final haystack = normalizeAfricaSearch(
              '${country.name} ${country.capital} ${country.region}',
            );
            return haystack.contains(normalized);
          }).toList();
    final results =
        searchAfricaItems(widget.items, _query).take(40).toList();

    return _SheetShell(
      title: 'Recherche globale',
      subtitle:
          'Pays, capitales, autorités, événements, opportunités, lieux...',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              autofocus: true,
              onChanged: (value) => setState(() => _query = value),
              decoration: _inputDecoration(
                label: 'Que recherchez-vous ?',
                icon: Icons.search_rounded,
              ),
            ),
          ),
          Expanded(
            child: _query.trim().isEmpty
                ? const Center(
                    child: Text(
                      'Commencez à écrire pour rechercher dans tout le hub.',
                      style: TextStyle(color: _kMuted),
                    ),
                  )
                : ListView(
                    padding:
                        const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      if (countries.isNotEmpty) ...[
                        const _SheetSectionLabel('Pays'),
                        for (final country in countries)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Text(
                              country.flag,
                              style: const TextStyle(fontSize: 30),
                            ),
                            title: Text(
                              country.name,
                              style: const TextStyle(
                                color: _kNavy,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            subtitle: Text(
                              'Capitale : ${country.capital} • '
                              'Afrique ${country.region}',
                            ),
                            onTap: () {
                              Navigator.pop(context);
                              widget.onSelectCountry(country.code);
                            },
                          ),
                        const SizedBox(height: 12),
                      ],
                      const _SheetSectionLabel('Contenus'),
                      if (results.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'Aucun contenu publié ne correspond encore.',
                            style: TextStyle(color: _kMuted),
                          ),
                        )
                      else
                        for (final item in results)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              kindDefFor(item.kind).icon,
                              color: _kNavy2,
                            ),
                            title: Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _kNavy,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: Text(
                              [
                                kindDefFor(item.kind).label,
                                if (countryByCode(item.countryCode) !=
                                    null)
                                  countryByCode(item.countryCode)!
                                      .name,
                                if (item.subtitle != null)
                                  item.subtitle!,
                              ].join(' • '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () {
                              Navigator.pop(context);
                              widget.onShowItem(item);
                            },
                          ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// FICHE PRATIQUE
// ============================================================================
Future<void> showCountryPractical(
  BuildContext context, {
  required Country country,
  required AfricaItem? profile,
  required List<AfricaItem> items,
  required bool isAdmin,
  required AfricaItemCallback onShowItem,
  required AfricaAdminCallback onOpenAdmin,
}) {
  final info = CountryPracticalInfo.fromProfile(country, profile);
  final values = <(String, String?, IconData)>[
    ('Capitale', country.capital, Icons.location_city_rounded),
    ('Région', 'Afrique ${country.region}', Icons.public_rounded),
    ('Population', info.population, Icons.groups_rounded),
    ('Langues', info.languages, Icons.translate_rounded),
    ('Superficie', info.area, Icons.square_foot_rounded),
    ('Monnaie', info.currency, Icons.payments_rounded),
    ('Indicatif', info.dialCode, Icons.phone_rounded),
    ('Fuseau horaire', info.timezone, Icons.schedule_rounded),
    ('Devise', info.motto, Icons.format_quote_rounded),
    ('Conduite', info.drivingSide, Icons.directions_car_rounded),
    ('Prise électrique', info.plugType, Icons.electrical_services_rounded),
    ('Urgences', info.emergencyNumbers, Icons.emergency_rounded),
  ];

  List<AfricaItem> byKind(String kind) {
    return items
        .where(
          (item) =>
              item.kind == kind && item.countryCode == country.code,
        )
        .toList();
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return _SheetShell(
        title: '${country.flag} ${country.name}',
        subtitle: 'Fiche pratique du pays',
        action: isAdmin
            ? IconButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  onOpenAdmin('profile', country.code);
                },
                icon: const Icon(Icons.edit_rounded),
                color: _kNavy,
              )
            : null,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: values.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.15,
                ),
                itemBuilder: (context, index) {
                  final value = values[index];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _kBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _kBorder),
                    ),
                    child: Row(
                      children: [
                        Icon(value.$3, color: _kNavy2, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                value.$1,
                                style: const TextStyle(
                                  color: _kMuted,
                                  fontSize: 10.5,
                                ),
                              ),
                              Text(
                                value.$2 ?? 'À compléter',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _kNavy,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      showVisaCheckSheet(
                        context,
                        fromCountryCode: kDrcCode,
                        toCountryCode: country.code,
                      );
                    },
                    icon: const Icon(Icons.badge_rounded),
                    label: const Text('Vérifier le visa'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      final list = byKind('embassy');
                      if (list.isEmpty) {
                        if (isAdmin) {
                          Navigator.pop(sheetContext);
                          onOpenAdmin('embassy', country.code);
                        } else {
                          _snack(
                            sheetContext,
                            'Aucune ambassade publiée pour ce pays.',
                          );
                        }
                        return;
                      }
                      Navigator.pop(sheetContext);
                      showAfricaKindList(
                        context,
                        title: 'Ambassades et consulats',
                        items: list,
                        onShowItem: onShowItem,
                      );
                    },
                    icon: const Icon(Icons.apartment_rounded),
                    label: const Text('Ambassades'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      final list = byKind('emergency');
                      if (list.isEmpty) {
                        if (isAdmin) {
                          Navigator.pop(sheetContext);
                          onOpenAdmin('emergency', country.code);
                        } else {
                          _snack(
                            sheetContext,
                            'Aucune urgence publiée pour ce pays.',
                          );
                        }
                        return;
                      }
                      Navigator.pop(sheetContext);
                      showAfricaKindList(
                        context,
                        title: 'Urgences et assistance',
                        items: list,
                        onShowItem: onShowItem,
                      );
                    },
                    icon: const Icon(Icons.emergency_rounded),
                    label: const Text('Urgences'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

// ============================================================================
// COMPARATEUR
// ============================================================================
Future<void> showCountryComparator(
  BuildContext context, {
  required Map<String, AfricaItem> profiles,
  String? firstCountryCode,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ComparatorSheet(
      profiles: profiles,
      firstCountryCode: firstCountryCode,
    ),
  );
}

class _ComparatorSheet extends StatefulWidget {
  final Map<String, AfricaItem> profiles;
  final String? firstCountryCode;

  const _ComparatorSheet({
    required this.profiles,
    this.firstCountryCode,
  });

  @override
  State<_ComparatorSheet> createState() => _ComparatorSheetState();
}

class _ComparatorSheetState extends State<_ComparatorSheet> {
  late String _first;
  late String _second;

  @override
  void initState() {
    super.initState();
    _first = widget.firstCountryCode ?? kDrcCode;
    _second = _first == 'SN' ? kDrcCode : 'SN';
  }

  @override
  Widget build(BuildContext context) {
    final firstCountry = countryByCode(_first)!;
    final secondCountry = countryByCode(_second)!;
    final firstInfo = CountryPracticalInfo.fromProfile(
      firstCountry,
      widget.profiles[_first],
    );
    final secondInfo = CountryPracticalInfo.fromProfile(
      secondCountry,
      widget.profiles[_second],
    );

    final rows = <(String, String?, String?)>[
      ('Capitale', firstCountry.capital, secondCountry.capital),
      (
        'Région',
        'Afrique ${firstCountry.region}',
        'Afrique ${secondCountry.region}',
      ),
      ('Population', firstInfo.population, secondInfo.population),
      ('Langues', firstInfo.languages, secondInfo.languages),
      ('Superficie', firstInfo.area, secondInfo.area),
      ('Monnaie', firstInfo.currency, secondInfo.currency),
      ('Indicatif', firstInfo.dialCode, secondInfo.dialCode),
      ('Fuseau', firstInfo.timezone, secondInfo.timezone),
      ('Devise', firstInfo.motto, secondInfo.motto),
    ];

    return _SheetShell(
      title: 'Comparateur de pays',
      subtitle:
          'Les champs viennent des profils publiés dans l’administration.',
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _CountryDropdown(
                    label: 'Premier pays',
                    value: _first,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _first = value);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CountryDropdown(
                    label: 'Deuxième pays',
                    value: _second,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _second = value);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: _kBorder),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _compareRow(
                    '',
                    '${firstCountry.flag} ${firstCountry.name}',
                    '${secondCountry.flag} ${secondCountry.name}',
                    header: true,
                  ),
                  for (final row in rows)
                    _compareRow(
                      row.$1,
                      row.$2 ?? 'À compléter',
                      row.$3 ?? 'À compléter',
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _compareRow(
    String label,
    String first,
    String second, {
    bool header = false,
  }) {
    final style = TextStyle(
      color: header ? Colors.white : _kNavy,
      fontWeight: header ? FontWeight.w900 : FontWeight.w700,
      fontSize: header ? 12 : 11.5,
    );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: header ? _kNavy : Colors.white,
        border: const Border(
          bottom: BorderSide(color: _kBorder),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: TextStyle(
                color: header ? Colors.white : _kMuted,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(child: Text(first, style: style)),
          const SizedBox(width: 10),
          Expanded(child: Text(second, style: style)),
        ],
      ),
    );
  }
}

// ============================================================================
// VÉRIFICATION VISA : EDGE FUNCTION TAVILY + MISTRAL
// ============================================================================
Future<void> showVisaCheckSheet(
  BuildContext context, {
  required String fromCountryCode,
  required String toCountryCode,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _VisaCheckSheet(
      fromCountryCode: fromCountryCode,
      toCountryCode: toCountryCode,
    ),
  );
}

class _VisaCheckSheet extends StatefulWidget {
  final String fromCountryCode;
  final String toCountryCode;

  const _VisaCheckSheet({
    required this.fromCountryCode,
    required this.toCountryCode,
  });

  @override
  State<_VisaCheckSheet> createState() => _VisaCheckSheetState();
}

class _VisaCheckSheetState extends State<_VisaCheckSheet> {
  final TextEditingController _durationController =
      TextEditingController(text: '30');

  late String _from;
  late String _to;
  String _purpose = 'Tourisme';
  String _passportType = 'Ordinaire';
  bool _loading = false;
  String? _error;
  AfricaAssistantResult? _result;

  @override
  void initState() {
    super.initState();
    _from = widget.fromCountryCode;
    _to = widget.toCountryCode;
    if (_from == _to) {
      _to = _from == 'SN' ? kDrcCode : 'SN';
    }
  }

  @override
  void dispose() {
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final duration = int.tryParse(_durationController.text.trim());
    if (_from == _to) {
      setState(() {
        _error = 'Choisissez deux pays différents.';
      });
      return;
    }
    if (duration == null || duration <= 0 || duration > 3650) {
      setState(() {
        _error = 'Indiquez une durée valide en jours.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });

    try {
      final result = await AfricaAssistantService.checkVisa(
        fromCountryCode: _from,
        toCountryCode: _to,
        purpose: _purpose,
        durationDays: duration,
        passportType: _passportType,
      );
      if (!mounted) return;
      setState(() => _result = result);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: 'Vérification visa',
      subtitle:
          'Recherche récente Tavily, synthèse Mistral, sources affichées.',
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _CountryDropdown(
                    label: 'Nationalité / départ',
                    value: _from,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _from = value);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CountryDropdown(
                    label: 'Destination',
                    value: _to,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _to = value);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _purpose,
                    isExpanded: true,
                    decoration: _inputDecoration(
                      label: 'Motif',
                      icon: Icons.flag_rounded,
                    ),
                    items: const [
                      'Tourisme',
                      'Affaires',
                      'Études',
                      'Famille',
                      'Travail',
                      'Transit',
                      'Événement',
                    ]
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _purpose = value);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _passportType,
                    isExpanded: true,
                    decoration: _inputDecoration(
                      label: 'Passeport',
                      icon: Icons.badge_rounded,
                    ),
                    items: const [
                      'Ordinaire',
                      'Service',
                      'Diplomatique',
                    ]
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _passportType = value);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _durationController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: _inputDecoration(
                label: 'Durée du séjour en jours',
                icon: Icons.schedule_rounded,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _submit,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.travel_explore_rounded),
                label: Text(
                  _loading
                      ? 'Vérification des sources récentes...'
                      : 'Vérifier avec les sources récentes',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              _MessageBox(
                icon: Icons.error_outline_rounded,
                color: Colors.red,
                text: _error!,
              ),
            ],
            if (_result != null) ...[
              const SizedBox(height: 18),
              _resultView(_result!),
            ],
            const SizedBox(height: 16),
            const _MessageBox(
              icon: Icons.info_outline_rounded,
              color: _kNavy2,
              text:
                  'Information indicative. Avant de voyager, confirmez '
                  'toujours sur le site officiel du gouvernement, de '
                  'l’ambassade ou du consulat de destination.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultView(AfricaAssistantResult result) {
    final checkedAt = result.checkedAt == null
        ? null
        : DateFormat('dd/MM/yyyy à HH:mm').format(
            result.checkedAt!.toLocal(),
          );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_rounded,
                color: Color(0xFF047857),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Résultat de la vérification',
                  style: TextStyle(
                    color: _kNavy,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
              if (result.cached)
                const Chip(
                  label: Text('Cache récent'),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          if (checkedAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Vérifié le $checkedAt',
              style: const TextStyle(color: _kMuted, fontSize: 11),
            ),
          ],
          if (result.summary.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              result.summary,
              style: const TextStyle(
                color: _kNavy,
                fontWeight: FontWeight.w900,
                height: 1.35,
              ),
            ),
          ],
          if (result.answer.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              result.answer,
              style: const TextStyle(height: 1.45),
            ),
          ],
          if (result.estimatedProcessingTime != null ||
              result.estimatedFee != null) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (result.estimatedProcessingTime != null)
                  Chip(
                    avatar: const Icon(Icons.schedule_rounded, size: 17),
                    label: Text(result.estimatedProcessingTime!),
                  ),
                if (result.estimatedFee != null)
                  Chip(
                    avatar: const Icon(Icons.payments_rounded, size: 17),
                    label: Text(result.estimatedFee!),
                  ),
                if (result.confidence != null)
                  Chip(
                    avatar: const Icon(Icons.insights_rounded, size: 17),
                    label: Text('Confiance : ${result.confidence}'),
                  ),
              ],
            ),
          ],
          _resultList('Documents et conditions', result.requirements),
          _resultList('Étapes à suivre', result.steps),
          _resultList('Points de vigilance', result.warnings),
          if (result.sources.isNotEmpty) ...[
            const SizedBox(height: 16),
            const _SheetSectionLabel('Sources consultées'),
            for (final source in result.sources)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      source.title,
                      style: const TextStyle(
                        color: _kNavy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SelectableText(
                      source.url,
                      style: const TextStyle(
                        color: _kNavy2,
                        fontSize: 11.5,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _resultList(String title, List<String> values) {
    if (values.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SheetSectionLabel(title),
          for (final value in values)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF047857),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      value,
                      style: const TextStyle(height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// COMPOSANTS COMMUNS
// ============================================================================
class _CountryDropdown extends StatelessWidget {
  final String label;
  final String value;
  final ValueChanged<String?> onChanged;

  const _CountryDropdown({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: _inputDecoration(
        label: label,
        icon: Icons.flag_rounded,
      ),
      items: kCountries
          .map(
            (country) => DropdownMenuItem<String>(
              value: country.code,
              child: Text(
                '${country.flag} ${country.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }
}

InputDecoration _inputDecoration({
  required String label,
  required IconData icon,
}) {
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: _kNavy2),
    filled: true,
    fillColor: _kBg,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _kBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _kBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _kNavy2, width: 1.5),
    ),
  );
}

class _SheetShell extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? action;

  const _SheetShell({
    required this.title,
    this.subtitle,
    required this.child,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.92;
    return Container(
      height: height,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(26),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: _kBorder,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _kNavy,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            color: _kMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (action != null) action!,
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                  color: _kNavy,
                ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _SheetSectionLabel extends StatelessWidget {
  final String text;

  const _SheetSectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: _kNavy,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}

class _MessageBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _MessageBox({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                height: 1.35,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
