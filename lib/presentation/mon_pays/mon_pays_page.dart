// lib/presentation/mon_pays/mon_pays_page.dart
//
// THIX HUB : Afrique Découverte + THIX HUB Africa.
// Page complète mise à jour :
// - hero Afrique Découverte ;
// - choix du pays par région ;
// - bannière du pays mis en avant ;
// - grille Explorer ;
// - modes Découvrir / Voyager / Business / Étudier / Diaspora ;
// - recherche globale, passeport, fiche pratique, comparateur, visa ;
// - sections panafricaines et sections du pays sélectionné ;
// - focus RDC sur l’accueil ;
// - administration Africa via AdminSheet.
//
// Les sections Autorités, Actualités, Provinces, Citoyens,
// Figures historiques, Temps forts et Vidéos sont alimentées par
// public.africa_content avec les kinds :
// authority, news, province, citizen, historical, moment, video.
//
// Périmètre volontairement sans market et sans transfert d’argent.

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'africa/africa_admin_sheet.dart';
import 'africa/africa_core.dart';
import 'africa/africa_hub.dart';

export 'africa/africa_core.dart';

const Color _kBg = Color(0xFFF4F7FC);
const Color _kBorder = Color(0xFFE6ECF5);
const Color _kMuted = Color(0xFF64748B);
const Color _kText = Color(0xFF0F172A);

const List<String> _kFeaturedRotation = [
  kDrcCode,
  'NE',
  'SN',
  'KE',
  'MA',
  'ZA',
];

const List<String> _kPriorityCountries = [
  'NE',
  'TZ',
  'RW',
  'KE',
  kDrcCode,
  'SN',
  'MA',
  'ZA',
  'NG',
  'EG',
  'CI',
  'GH',
];

class _ExploreTileDef {
  final List<String> kinds;
  final String label;
  final IconData icon;
  final Color color;
  final bool isPractical;

  const _ExploreTileDef({
    required this.kinds,
    required this.label,
    required this.icon,
    required this.color,
    this.isPractical = false,
  });

  String get adminKind => kinds.first;
}

const List<_ExploreTileDef> _kExploreTiles = [
  _ExploreTileDef(
    kinds: [
      'culture',
      'people',
      'language',
      'artist',
      'recipe',
      'proverb',
    ],
    label: 'Culture &\nTraditions',
    icon: Icons.music_note_rounded,
    color: Color(0xFFB45309),
  ),
  _ExploreTileDef(
    kinds: ['authority'],
    label: 'Institutions &\nAutorités',
    icon: Icons.account_balance_rounded,
    color: Color(0xFF0A3D91),
  ),
  _ExploreTileDef(
    kinds: [
      'investment',
      'opportunity',
      'business',
    ],
    label: 'Économie &\nInvestissements',
    icon: Icons.trending_up_rounded,
    color: Color(0xFF047857),
  ),
  _ExploreTileDef(
    kinds: [
      'wonder',
      'event',
      'festival',
    ],
    label: 'Tourisme &\nDestinations',
    icon: Icons.landscape_rounded,
    color: Color(0xFF0369A1),
  ),
  _ExploreTileDef(
    kinds: ['news'],
    label: 'Actualités\nNationales',
    icon: Icons.newspaper_rounded,
    color: Color(0xFF334155),
  ),
  _ExploreTileDef(
    kinds: [
      'scholarship',
      'university',
      'language_lesson',
    ],
    label: 'Éducation &\nOpportunités',
    icon: Icons.school_rounded,
    color: Color(0xFF6D28D9),
  ),
  _ExploreTileDef(
    kinds: [
      'profile',
      'embassy',
      'emergency',
      'visa',
      'transport',
    ],
    label: 'Carte & Infos\nPratiques',
    icon: Icons.map_rounded,
    color: Color(0xFF0F766E),
    isPractical: true,
  ),
  _ExploreTileDef(
    kinds: [
      'video',
      'moment',
    ],
    label: 'Vidéos &\nReportages',
    icon: Icons.play_circle_fill_rounded,
    color: Color(0xFF1D4ED8),
  ),
];

class MonPaysPage extends ConsumerStatefulWidget {
  const MonPaysPage({super.key});

  @override
  ConsumerState<MonPaysPage> createState() {
    return _MonPaysPageState();
  }
}

class _MonPaysPageState extends ConsumerState<MonPaysPage> {
  String? _country;
  String _featured = kDrcCode;
  String _region = 'Tous';
  HubMode _hubMode = HubMode.decouvrir;
  Timer? _heroTimer;

  @override
  void initState() {
    super.initState();
    _startHeroTimer();
  }

  @override
  void dispose() {
    _heroTimer?.cancel();
    super.dispose();
  }

  void _startHeroTimer() {
    _heroTimer?.cancel();
    _heroTimer = Timer.periodic(
      const Duration(seconds: 6),
      (_) {
        if (!mounted || _country != null) return;
        final index = _kFeaturedRotation.indexOf(_featured);
        final nextIndex =
            (index + 1) % _kFeaturedRotation.length;
        setState(() {
          _featured = _kFeaturedRotation[nextIndex];
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final contentAsync = ref.watch(africaContentProvider);
    final adminAsync = ref.watch(isAdminProvider);

    final all = contentAsync.valueOrNull ?? const <AfricaItem>[];
    final profiles = _profilesFrom(all);
    final isAdmin = adminAsync.valueOrNull ?? false;

    final effectiveCode = _country ?? _featured;
    final effectiveCountry =
        countryByCode(effectiveCode) ?? countryByCode(kDrcCode)!;
    final drcCountry = countryByCode(kDrcCode)!;

    final sections = <Widget>[
      _hero(
        all: all,
        profiles: profiles,
        country: effectiveCountry,
        isAdmin: isAdmin,
      ),
    ];

    if (contentAsync.hasError) {
      sections.addAll([
        const SizedBox(height: 14),
        _errorBanner(),
      ]);
    } else if (contentAsync.isLoading && all.isEmpty) {
      sections.addAll([
        const SizedBox(height: 14),
        _loadingBanner(),
      ]);
    }

    sections.addAll([
      const SizedBox(height: 14),
      _countrySelector(),
      const SizedBox(height: 14),
      _featuredCountryBanner(
        all: all,
        profiles: profiles,
        country: effectiveCountry,
        isAdmin: isAdmin,
      ),
      const SizedBox(height: 16),
      _exploreGrid(
        all: all,
        profiles: profiles,
        country: effectiveCountry,
        isAdmin: isAdmin,
      ),
      const SizedBox(height: 16),
      AfricaHubSection(
        mode: _hubMode,
        onModeChanged: (mode) {
          setState(() => _hubMode = mode);
        },
        countryCode: _country,
        featuredCode: _featured,
        items: all,
        profiles: profiles,
        isAdmin: isAdmin,
        onSelectCountry: _selectCountry,
        onOpenAdmin: (kind, countryCode) {
          _openAdmin(
            kind: kind,
            country: countryCode,
          );
        },
        onShowItem: (item) {
          _showItemDetail(item, profiles);
        },
      ),
      const SizedBox(height: 16),
    ]);

    if (_country == null) {
      sections.addAll(
        _panAfricanSections(
          all: all,
          profiles: profiles,
          isAdmin: isAdmin,
        ),
      );
      sections.addAll(
        _countrySections(
          all: all,
          profiles: profiles,
          country: drcCountry,
          isAdmin: isAdmin,
          isFocus: true,
        ),
      );
    } else {
      sections.addAll(
        _countrySections(
          all: all,
          profiles: profiles,
          country: effectiveCountry,
          isAdmin: isAdmin,
          isFocus: false,
        ),
      );
    }

    sections.add(
      _footerCard(
        all: all,
        profiles: profiles,
        country: effectiveCountry,
        isAdmin: isAdmin,
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _kBg,
        floatingActionButton: isAdmin
            ? FloatingActionButton.extended(
                onPressed: () {
                  _openAdmin(
                    kind: 'news',
                    country: effectiveCode,
                  );
                },
                backgroundColor: Af.navy,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'Publier',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              )
            : null,
        body: RefreshIndicator(
          color: Af.navy,
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.only(bottom: 112),
            children: sections,
          ),
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    ref.invalidate(africaContentProvider);
    ref.invalidate(isAdminProvider);
    ref.invalidate(followedCountriesProvider);
    ref.invalidate(favoriteItemIdsProvider);
    ref.invalidate(passportStampsProvider);

    try {
      await ref.read(africaContentProvider.future);
    } catch (_) {
      // Le bandeau d’erreur de la page prend le relais.
    }
  }

  Map<String, AfricaItem> _profilesFrom(
    List<AfricaItem> items,
  ) {
    final profiles = <String, AfricaItem>{};
    for (final item in items) {
      if (item.kind == 'profile' && item.countryCode != null) {
        profiles[item.countryCode!] = item;
      }
    }
    return profiles;
  }

  List<AfricaItem> _itemsByKinds(
    List<AfricaItem> all,
    List<String> kinds, {
    String? countryCode,
    bool includePanAfrican = false,
  }) {
    return all.where((item) {
      if (!kinds.contains(item.kind)) return false;
      if (countryCode == null) return true;
      if (item.countryCode == countryCode) return true;
      return includePanAfrican && item.countryCode == null;
    }).toList();
  }

  AfricaItem? _firstItem(
    List<AfricaItem> all,
    List<String> kinds, {
    String? countryCode,
    bool includePanAfrican = false,
  }) {
    final items = _itemsByKinds(
      all,
      kinds,
      countryCode: countryCode,
      includePanAfrican: includePanAfrican,
    );
    return items.isEmpty ? null : items.first;
  }

  void _selectCountry(String? code) {
    HapticFeedback.selectionClick();
    setState(() {
      _country = code;
      if (code == null) {
        _region = 'Tous';
        return;
      }
      _featured = code;
      final country = countryByCode(code);
      if (country != null &&
          _region != 'Tous' &&
          _region != country.region) {
        _region = country.region;
      }
    });
    _startHeroTimer();
  }

  void _setFeatured(String code) {
    HapticFeedback.selectionClick();
    setState(() => _featured = code);
    _startHeroTimer();
  }

  void _openGlobalSearch(
    List<AfricaItem> all,
    Map<String, AfricaItem> profiles,
  ) {
    showAfricaGlobalSearch(
      context,
      items: all,
      onSelectCountry: _selectCountry,
      onShowItem: (item) {
        _showItemDetail(item, profiles);
      },
    );
  }

  Future<void> _openAdmin({
    required String kind,
    String? country,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return AdminSheet(
          initialKind: kind,
          initialCountry: country,
        );
      },
    );

    if (result == true && mounted) {
      ref.invalidate(africaContentProvider);
    }
  }

  void _showItemDetail(
    AfricaItem item,
    Map<String, AfricaItem> profiles,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return _AfricaItemDetailSheet(
          item: item,
          profiles: profiles,
        );
      },
    );
  }

  void _openKindList({
    required String title,
    required List<AfricaItem> items,
    required Map<String, AfricaItem> profiles,
    required String kind,
    required String? countryCode,
    required bool isAdmin,
  }) {
    if (items.isEmpty) {
      if (isAdmin) {
        _openAdmin(kind: kind, country: countryCode);
      } else {
        _snack('$title : contenu bientôt disponible.');
      }
      return;
    }

    showAfricaKindList(
      context,
      title: title,
      items: items,
      onShowItem: (item) {
        _showItemDetail(item, profiles);
      },
      onAdd: isAdmin
          ? () {
              _openAdmin(kind: kind, country: countryCode);
            }
          : null,
    );
  }

  void _openPractical({
    required Country country,
    required List<AfricaItem> all,
    required Map<String, AfricaItem> profiles,
    required bool isAdmin,
  }) {
    showCountryPractical(
      context,
      country: country,
      profile: profiles[country.code],
      items: all,
      isAdmin: isAdmin,
      onShowItem: (item) {
        _showItemDetail(item, profiles);
      },
      onOpenAdmin: (kind, countryCode) {
        _openAdmin(kind: kind, country: countryCode);
      },
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Af.navy,
      ),
    );
  }

  // ==========================================================================
  // HERO
  // ==========================================================================
  Widget _hero({
    required List<AfricaItem> all,
    required Map<String, AfricaItem> profiles,
    required Country country,
    required bool isAdmin,
  }) {
    final theme = themeFor(country.code, profiles);
    final profile = profiles[country.code];
    final heroItem = _firstItem(
      all,
      const ['hero'],
      countryCode: country.code,
      includePanAfrican: true,
    );
    final imageUrl = _imageUrlOf(heroItem) ??
        _imageUrlOf(profile);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(30),
      ),
      child: Container(
        height: 332,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: theme.gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 550),
              child: imageUrl == null
                  ? const SizedBox.expand(
                      key: ValueKey('hero-no-image'),
                    )
                  : CachedNetworkImage(
                      key: ValueKey(imageUrl),
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) {
                        return const SizedBox.expand();
                      },
                    ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Af.night.withOpacity(0.42),
                    Af.night.withOpacity(0.18),
                    Af.night.withOpacity(0.82),
                  ],
                ),
              ),
            ),
            Positioned(
              right: -54,
              top: 54,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Af.gold.withOpacity(0.55),
                    width: 2,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 18,
              top: 92,
              child: Text(
                country.flag,
                style: const TextStyle(fontSize: 76),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _heroIconButton(
                          icon: Icons.arrow_back_rounded,
                          onTap: () {
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            } else {
                              _selectCountry(null);
                            }
                          },
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF0A3D91),
                                Color(0xFF00A3FF),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'T',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                'THIX HUB',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              Text(
                                'Votre Hub, Votre Univers',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _heroIconButton(
                          icon: Icons.search_rounded,
                          onTap: () {
                            _openGlobalSearch(all, profiles);
                          },
                        ),
                        if (isAdmin) ...[
                          const SizedBox(width: 8),
                          _heroIconButton(
                            icon: Icons.admin_panel_settings_rounded,
                            onTap: () {
                              _openAdmin(
                                kind: 'hero',
                                country: country.code,
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 4,
                          height: 76,
                          decoration: BoxDecoration(
                            color: Af.gold,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'AFRIQUE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 34,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const Text(
                                'DÉCOUVERTE',
                                style: TextStyle(
                                  color: Af.gold,
                                  fontSize: 34,
                                  height: 1.05,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      heroItem?.subtitle ??
                          'Explorez l’Afrique.\n'
                              'Découvrez ses peuples.\n'
                              'Comprenez ses nations.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        height: 1.25,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            if (_country == null) {
                              _selectCountry(country.code);
                            } else {
                              _openPractical(
                                country: country,
                                all: all,
                                profiles: profiles,
                                isAdmin: isAdmin,
                              );
                            }
                          },
                          icon: const Icon(
                            Icons.explore_rounded,
                            size: 19,
                          ),
                          label: Text(
                            _country == null
                                ? 'Découvrir l’Afrique'
                                : 'Fiche pratique',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Af.gold,
                            foregroundColor: Af.navy,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 13,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (_country == null &&
                              MediaQuery.of(context).size.width > 380)
                          Row(
                            children: [
                              for (final code
                                  in _kFeaturedRotation)
                                InkWell(
                                  onTap: () => _setFeatured(code),
                                  borderRadius:
                                      BorderRadius.circular(999),
                                  child: AnimatedContainer(
                                    duration: const Duration(
                                      milliseconds: 240,
                                    ),
                                    width: code == _featured ? 24 : 8,
                                    height: 8,
                                    margin: const EdgeInsets.only(
                                      left: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: code == _featured
                                          ? Af.gold
                                          : Colors.white54,
                                      borderRadius:
                                          BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.16),
          border: Border.all(
            color: Colors.white.withOpacity(0.28),
          ),
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }

  // ==========================================================================
  // CHOIX DU PAYS
  // ==========================================================================
  Widget _countrySelector() {
    final filtered = kCountries.where((country) {
      return _region == 'Tous' || country.region == _region;
    }).toList();

    filtered.sort((a, b) {
      final aIndex = _kPriorityCountries.indexOf(a.code);
      final bIndex = _kPriorityCountries.indexOf(b.code);
      final aRank = aIndex == -1 ? 999 : aIndex;
      final bRank = bIndex == -1 ? 999 : bIndex;
      if (aRank != bRank) return aRank.compareTo(bRank);
      return a.name.compareTo(b.name);
    });

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(radius: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Af.gold.withOpacity(0.16),
                  ),
                  child: const Icon(
                    Icons.public_rounded,
                    color: Color(0xFFB45309),
                    size: 27,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Choisissez un pays',
                        style: TextStyle(
                          color: Af.navy,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Découvrez un pays, sa culture et ses opportunités',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _kMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => _region = 'Tous');
                  },
                  child: const Text('Voir tous'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: kRegions.length,
                separatorBuilder: (_, __) {
                  return const SizedBox(width: 8);
                },
                itemBuilder: (context, index) {
                  final region = kRegions[index];
                  final selected = region == _region;
                  return InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _region = region);
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? Af.navy : _kBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: selected ? Af.gold : _kBorder,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        region == 'Tous'
                            ? 'Tous'
                            : 'Afrique $region',
                        style: TextStyle(
                          color: selected ? Colors.white : Af.navy,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: filtered.length + 1,
                separatorBuilder: (_, __) {
                  return const SizedBox(width: 10);
                },
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _panAfricanCard();
                  }
                  return _countryCard(filtered[index - 1]);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panAfricanCard() {
    final selected = _country == null;
    return InkWell(
      onTap: () => _selectCountry(null),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 92,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? Af.navy : _kBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? Af.gold : _kBorder,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.public_rounded,
              color: selected ? Af.gold : Af.navy,
              size: 38,
            ),
            const SizedBox(height: 8),
            Text(
              'Toute\nl’Afrique',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? Colors.white : Af.navy,
                fontSize: 11.5,
                height: 1.15,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              '54 pays',
              style: TextStyle(
                color: selected ? Colors.white70 : _kMuted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _countryCard(Country country) {
    final selected = _country == country.code;
    final featured = _country == null && _featured == country.code;

    return InkWell(
      onTap: () => _selectCountry(country.code),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 92,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected
              ? Af.navy
              : featured
                  ? Af.gold.withOpacity(0.14)
                  : _kBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected || featured ? Af.gold : _kBorder,
            width: selected || featured ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              country.flag,
              style: const TextStyle(fontSize: 42),
            ),
            const SizedBox(height: 7),
            Text(
              country.code == kDrcCode ? 'RDC' : country.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? Colors.white : Af.navy,
                fontSize: 11.5,
                height: 1.12,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              country.capital,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? Colors.white70 : _kMuted,
                fontSize: 9.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // BANNIÈRE PAYS MIS EN AVANT
  // ==========================================================================
  Widget _featuredCountryBanner({
    required List<AfricaItem> all,
    required Map<String, AfricaItem> profiles,
    required Country country,
    required bool isAdmin,
  }) {
    final theme = themeFor(country.code, profiles);
    final profile = profiles[country.code];
    final info = CountryPracticalInfo.fromProfile(
      country,
      profile,
    );
    final imageUrl = _imageUrlOf(profile);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: 238,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: theme.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (imageUrl != null)
                CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) {
                    return const SizedBox.expand();
                  },
                ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.black.withOpacity(0.72),
                      Colors.black.withOpacity(0.28),
                      Colors.black.withOpacity(0.08),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 14,
                top: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.48),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.place_rounded,
                        color: Af.gold,
                        size: 16,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        country.code == kDrcCode
                            ? 'RDC'
                            : country.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            country.flag,
                            style: const TextStyle(fontSize: 42),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            country.code == kDrcCode
                                ? 'RDC'
                                : country.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              height: 1,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            profile?.subtitle ??
                                theme.motto ??
                                'Terre de cultures, de peuples '
                                    'et de grandes découvertes',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              height: 1.25,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () {
                              if (_country == null) {
                                _selectCountry(country.code);
                              } else {
                                _openPractical(
                                  country: country,
                                  all: all,
                                  profiles: profiles,
                                  isAdmin: isAdmin,
                                );
                              }
                            },
                            icon: const Icon(
                              Icons.play_circle_outline_rounded,
                              size: 19,
                            ),
                            label: Text(
                              _country == null
                                  ? 'Découvrir ${_shortCountryName(country)}'
                                  : 'Infos pratiques',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(
                                color: Colors.white,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 138,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.52),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.18),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _statLine(
                            icon: Icons.groups_rounded,
                            label: 'Population',
                            value: info.population ?? 'À compléter',
                          ),
                          const SizedBox(height: 10),
                          _statLine(
                            icon: Icons.location_city_rounded,
                            label: 'Capitale',
                            value: country.capital,
                          ),
                          const SizedBox(height: 10),
                          _statLine(
                            icon: Icons.translate_rounded,
                            label: 'Langues',
                            value: info.languages ?? 'À compléter',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statLine({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Af.gold, size: 19),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                ),
              ),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // GRILLE EXPLORER
  // ==========================================================================
  Widget _exploreGrid({
    required List<AfricaItem> all,
    required Map<String, AfricaItem> profiles,
    required Country country,
    required bool isAdmin,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 28,
                decoration: BoxDecoration(
                  color: Af.gold,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Explorez ${_shortCountryName(country)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Af.navy,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  _openGlobalSearch(all, profiles);
                },
                child: const Text('Voir plus'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _kExploreTiles.length,
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (context, index) {
              final def = _kExploreTiles[index];
              final items = _itemsByKinds(
                all,
                def.kinds,
                countryCode: country.code,
                includePanAfrican: def.kinds.contains('news'),
              );
              return _exploreTile(
                def: def,
                items: items,
                all: all,
                profiles: profiles,
                country: country,
                isAdmin: isAdmin,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _exploreTile({
    required _ExploreTileDef def,
    required List<AfricaItem> items,
    required List<AfricaItem> all,
    required Map<String, AfricaItem> profiles,
    required Country country,
    required bool isAdmin,
  }) {
    final imageItem = items.firstWhere(
      (item) => _imageUrlOf(item) != null,
      orElse: () => const AfricaItem(
        id: '',
        kind: '',
        countryCode: null,
        title: '',
      ),
    );
    final imageUrl = _imageUrlOf(imageItem);

    return InkWell(
      onTap: () {
        if (def.isPractical) {
          _openPractical(
            country: country,
            all: all,
            profiles: profiles,
            isAdmin: isAdmin,
          );
          return;
        }
        _openKindList(
          title: def.label.replaceAll('\n', ' '),
          items: items,
          profiles: profiles,
          kind: def.adminKind,
          countryCode: country.code,
          isAdmin: isAdmin,
        );
      },
      borderRadius: BorderRadius.circular(18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: _kBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (imageUrl != null)
                      CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) {
                          return const SizedBox.expand();
                        },
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              def.color.withOpacity(0.16),
                              def.color.withOpacity(0.38),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Icon(
                          def.icon,
                          color: def.color,
                          size: 38,
                        ),
                      ),
                    if (items.isNotEmpty)
                      Positioned(
                        right: 7,
                        top: 7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Af.navy,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${items.length}',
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
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 8, 7, 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        def.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Af.navy,
                          fontSize: 10.5,
                          height: 1.15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: _kMuted,
                      size: 17,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // SECTIONS PANAFRICAINES
  // ==========================================================================
  List<Widget> _panAfricanSections({
    required List<AfricaItem> all,
    required Map<String, AfricaItem> profiles,
    required bool isAdmin,
  }) {
    final sections = <Widget>[];

    void addSection(Widget section) {
      if (sections.isNotEmpty) {
        sections.add(const SizedBox(height: 16));
      }
      sections.add(section);
    }

    final wonders = _itemsByKinds(all, const ['wonder']);
    if (wonders.isNotEmpty) {
      addSection(
        _sectionCard(
          title: 'Merveilles & destinations',
          subtitle: 'Lieux emblématiques du continent',
          actionLabel: isAdmin ? 'Ajouter' : 'Tout voir',
          onAction: () {
            if (isAdmin) {
              _openAdmin(kind: 'wonder', country: _featured);
            } else {
              _openKindList(
                title: 'Merveilles & destinations',
                items: wonders,
                profiles: profiles,
                kind: 'wonder',
                countryCode: null,
                isAdmin: isAdmin,
              );
            }
          },
          child: _horizontalCards(
            items: wonders,
            profiles: profiles,
          ),
        ),
      );
    }

    final cultures = _itemsByKinds(
      all,
      const ['culture', 'people', 'recipe'],
    );
    if (cultures.isNotEmpty) {
      addSection(
        _sectionCard(
          title: 'Cultures & peuples',
          subtitle: 'Traditions, communautés et saveurs',
          actionLabel: isAdmin ? 'Ajouter' : 'Tout voir',
          onAction: () {
            if (isAdmin) {
              _openAdmin(kind: 'culture', country: _featured);
            } else {
              _openKindList(
                title: 'Cultures & peuples',
                items: cultures,
                profiles: profiles,
                kind: 'culture',
                countryCode: null,
                isAdmin: isAdmin,
              );
            }
          },
          child: _horizontalCards(
            items: cultures,
            profiles: profiles,
          ),
        ),
      );
    }

    final languages = _itemsByKinds(
      all,
      const ['language', 'language_lesson', 'proverb'],
    );
    if (languages.isNotEmpty) {
      addSection(
        _sectionCard(
          title: 'Langues & proverbes',
          subtitle: 'Apprendre quelques mots chaque jour',
          actionLabel: isAdmin ? 'Ajouter' : 'Tout voir',
          onAction: () {
            if (isAdmin) {
              _openAdmin(
                kind: 'language_lesson',
                country: _featured,
              );
            } else {
              _openKindList(
                title: 'Langues & proverbes',
                items: languages,
                profiles: profiles,
                kind: 'language',
                countryCode: null,
                isAdmin: isAdmin,
              );
            }
          },
          child: _horizontalCards(
            items: languages,
            profiles: profiles,
          ),
        ),
      );
    }

    final figures = _itemsByKinds(
      all,
      const ['figure', 'artist', 'citizen'],
    );
    if (figures.isNotEmpty) {
      addSection(
        _sectionCard(
          title: 'Figures emblématiques',
          subtitle: 'Artistes, talents et personnalités',
          actionLabel: isAdmin ? 'Ajouter' : 'Tout voir',
          onAction: () {
            if (isAdmin) {
              _openAdmin(kind: 'figure', country: _featured);
            } else {
              _openKindList(
                title: 'Figures emblématiques',
                items: figures,
                profiles: profiles,
                kind: 'figure',
                countryCode: null,
                isAdmin: isAdmin,
              );
            }
          },
          child: _avatarCards(
            items: figures,
            profiles: profiles,
          ),
        ),
      );
    }

    final events = _itemsByKinds(
      all,
      const ['event', 'festival', 'moment'],
    );
    if (events.isNotEmpty) {
      addSection(
        _sectionCard(
          title: 'Événements & temps forts',
          subtitle: 'Festivals, rendez-vous et moments marquants',
          actionLabel: isAdmin ? 'Ajouter' : 'Tout voir',
          onAction: () {
            if (isAdmin) {
              _openAdmin(kind: 'event', country: _featured);
            } else {
              _openKindList(
                title: 'Événements & temps forts',
                items: events,
                profiles: profiles,
                kind: 'event',
                countryCode: null,
                isAdmin: isAdmin,
              );
            }
          },
          child: _horizontalCards(
            items: events,
            profiles: profiles,
          ),
        ),
      );
    }

    if (sections.isNotEmpty) {
      sections.add(const SizedBox(height: 16));
    }
    return sections;
  }

  // ==========================================================================
  // SECTIONS DU PAYS / FOCUS RDC
  // ==========================================================================
  List<Widget> _countrySections({
    required List<AfricaItem> all,
    required Map<String, AfricaItem> profiles,
    required Country country,
    required bool isAdmin,
    required bool isFocus,
  }) {
    final sections = <Widget>[];
    final shortName = _shortCountryName(country);
    final displayName =
        country.code == kDrcCode ? 'RDC' : country.name;

    void addSection(Widget section) {
      if (sections.isNotEmpty) {
        sections.add(const SizedBox(height: 16));
      }
      sections.add(section);
    }

    if (isFocus) {
      addSection(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                country.flag,
                style: const TextStyle(fontSize: 34),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Focus RDC',
                      style: TextStyle(
                        color: Af.navy,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Autorités, provinces, citoyens et actualités',
                      style: TextStyle(
                        color: _kMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _selectCountry(country.code),
                child: const Text('Ouvrir'),
              ),
            ],
          ),
        ),
      );
    }

    final authorities = _itemsByKinds(
      all,
      const ['authority'],
      countryCode: country.code,
    );
    if (authorities.isNotEmpty || isAdmin) {
      addSection(
        _sectionCard(
          title: 'Institutions & autorités',
          subtitle: 'Responsables et institutions de $shortName',
          actionLabel: isAdmin ? 'Ajouter' : 'Tout voir',
          onAction: () {
            if (isAdmin) {
              _openAdmin(
                kind: 'authority',
                country: country.code,
              );
            } else {
              _openKindList(
                title: 'Institutions & autorités',
                items: authorities,
                profiles: profiles,
                kind: 'authority',
                countryCode: country.code,
                isAdmin: isAdmin,
              );
            }
          },
          child: authorities.isEmpty
              ? _emptyState(
                  message:
                      'Aucune autorité publiée pour $displayName.',
                  isAdmin: isAdmin,
                  onAdd: () {
                    _openAdmin(
                      kind: 'authority',
                      country: country.code,
                    );
                  },
                )
              : _avatarCards(
                  items: authorities,
                  profiles: profiles,
                ),
        ),
      );
    }

    final news = _itemsByKinds(
      all,
      const ['news'],
      countryCode: country.code,
      includePanAfrican: true,
    );
    if (news.isNotEmpty || isAdmin) {
      addSection(
        _sectionCard(
          title: 'Actualités',
          subtitle: 'Informations publiées pour $shortName',
          actionLabel: isAdmin ? 'Ajouter' : 'Tout voir',
          onAction: () {
            if (isAdmin) {
              _openAdmin(kind: 'news', country: country.code);
            } else {
              _openKindList(
                title: 'Actualités',
                items: news,
                profiles: profiles,
                kind: 'news',
                countryCode: country.code,
                isAdmin: isAdmin,
              );
            }
          },
          child: news.isEmpty
              ? _emptyState(
                  message:
                      'Aucune actualité publiée pour $displayName.',
                  isAdmin: isAdmin,
                  onAdd: () {
                    _openAdmin(
                      kind: 'news',
                      country: country.code,
                    );
                  },
                )
              : _newsList(
                  items: news,
                  profiles: profiles,
                ),
        ),
      );
    }

    final provinces = _itemsByKinds(
      all,
      const ['province'],
      countryCode: country.code,
    );
    if (provinces.isNotEmpty || isAdmin) {
      addSection(
        _sectionCard(
          title: country.code == kDrcCode
              ? 'Provinces de la RDC'
              : 'Provinces & régions',
          subtitle: 'Territoires et chefs-lieux',
          actionLabel: isAdmin ? 'Ajouter' : 'Tout voir',
          onAction: () {
            if (isAdmin) {
              _openAdmin(
                kind: 'province',
                country: country.code,
              );
            } else {
              _openKindList(
                title: 'Provinces & régions',
                items: provinces,
                profiles: profiles,
                kind: 'province',
                countryCode: country.code,
                isAdmin: isAdmin,
              );
            }
          },
          child: provinces.isEmpty
              ? _emptyState(
                  message:
                      'Aucune province publiée pour $displayName.',
                  isAdmin: isAdmin,
                  onAdd: () {
                    _openAdmin(
                      kind: 'province',
                      country: country.code,
                    );
                  },
                )
              : _provinceGrid(
                  items: provinces,
                  profiles: profiles,
                ),
        ),
      );
    }

    final citizens = _itemsByKinds(
      all,
      const ['citizen', 'figure', 'artist'],
      countryCode: country.code,
    );
    if (citizens.isNotEmpty || isAdmin) {
      addSection(
        _sectionCard(
          title: 'Citoyens remarquables',
          subtitle: 'Talents et personnalités de $shortName',
          actionLabel: isAdmin ? 'Ajouter' : 'Tout voir',
          onAction: () {
            if (isAdmin) {
              _openAdmin(
                kind: 'citizen',
                country: country.code,
              );
            } else {
              _openKindList(
                title: 'Citoyens remarquables',
                items: citizens,
                profiles: profiles,
                kind: 'citizen',
                countryCode: country.code,
                isAdmin: isAdmin,
              );
            }
          },
          child: citizens.isEmpty
              ? _emptyState(
                  message:
                      'Aucun citoyen publié pour $displayName.',
                  isAdmin: isAdmin,
                  onAdd: () {
                    _openAdmin(
                      kind: 'citizen',
                      country: country.code,
                    );
                  },
                )
              : _avatarCards(
                  items: citizens,
                  profiles: profiles,
                ),
        ),
      );
    }

    final historical = _itemsByKinds(
      all,
      const ['historical'],
      countryCode: country.code,
    );
    if (historical.isNotEmpty || isAdmin) {
      addSection(
        _sectionCard(
          title: 'Figures historiques',
          subtitle: 'Mémoire et histoire de $shortName',
          actionLabel: isAdmin ? 'Ajouter' : 'Tout voir',
          onAction: () {
            if (isAdmin) {
              _openAdmin(
                kind: 'historical',
                country: country.code,
              );
            } else {
              _openKindList(
                title: 'Figures historiques',
                items: historical,
                profiles: profiles,
                kind: 'historical',
                countryCode: country.code,
                isAdmin: isAdmin,
              );
            }
          },
          child: historical.isEmpty
              ? _emptyState(
                  message:
                      'Aucune figure historique publiée pour $displayName.',
                  isAdmin: isAdmin,
                  onAdd: () {
                    _openAdmin(
                      kind: 'historical',
                      country: country.code,
                    );
                  },
                )
              : _avatarCards(
                  items: historical,
                  profiles: profiles,
                ),
        ),
      );
    }

    final moments = _itemsByKinds(
      all,
      const ['moment', 'event', 'festival'],
      countryCode: country.code,
      includePanAfrican: true,
    );
    if (moments.isNotEmpty) {
      addSection(
        _sectionCard(
          title: 'Temps forts & événements',
          subtitle: 'Rendez-vous marquants de $shortName',
          actionLabel: isAdmin ? 'Ajouter' : 'Tout voir',
          onAction: () {
            if (isAdmin) {
              _openAdmin(kind: 'event', country: country.code);
            } else {
              _openKindList(
                title: 'Temps forts & événements',
                items: moments,
                profiles: profiles,
                kind: 'event',
                countryCode: country.code,
                isAdmin: isAdmin,
              );
            }
          },
          child: _horizontalCards(
            items: moments,
            profiles: profiles,
          ),
        ),
      );
    }

    final videos = _itemsByKinds(
      all,
      const ['video'],
      countryCode: country.code,
      includePanAfrican: true,
    );
    if (videos.isNotEmpty) {
      addSection(
        _sectionCard(
          title: 'Vidéos & reportages',
          subtitle: 'Images et récits de $shortName',
          actionLabel: isAdmin ? 'Ajouter' : 'Tout voir',
          onAction: () {
            if (isAdmin) {
              _openAdmin(kind: 'video', country: country.code);
            } else {
              _openKindList(
                title: 'Vidéos & reportages',
                items: videos,
                profiles: profiles,
                kind: 'video',
                countryCode: country.code,
                isAdmin: isAdmin,
              );
            }
          },
          child: _horizontalCards(
            items: videos,
            profiles: profiles,
            showPlay: true,
          ),
        ),
      );
    }

    if ((sections.isEmpty ||
            (isFocus && sections.length == 1)) &&
        !isAdmin) {
      addSection(
        _sectionCard(
          title: 'Contenus de $shortName',
          subtitle: 'Publication en préparation',
          child: _emptyState(
            message:
                'Les contenus de $displayName arrivent bientôt. '
                'Utilise la fiche pratique, le comparateur et la '
                'vérification visa dans le hub ci-dessus.',
            isAdmin: false,
          ),
        ),
      );
    }

    if (sections.isNotEmpty) {
      sections.add(const SizedBox(height: 16));
    }
    return sections;
  }

  // ==========================================================================
  // CARTES ET LISTES
  // ==========================================================================
  Widget _sectionCard({
    required String title,
    String? subtitle,
    String? actionLabel,
    VoidCallback? onAction,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 4,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Af.gold,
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
                          color: Af.navy,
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
                if (actionLabel != null && onAction != null)
                  TextButton(
                    onPressed: onAction,
                    child: Text(actionLabel),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }

  Widget _emptyState({
    required String message,
    required bool isAdmin,
    VoidCallback? onAdd,
  }) {
    return Container(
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
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _kMuted,
              height: 1.35,
            ),
          ),
          if (isAdmin && onAdd != null) ...[
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Publier le premier contenu'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Af.navy,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _horizontalCards({
    required List<AfricaItem> items,
    required Map<String, AfricaItem> profiles,
    bool showPlay = false,
  }) {
    final visible = items.take(12).toList();
    return SizedBox(
      height: 166,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: visible.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          return _itemCard(
            item: visible[index],
            profiles: profiles,
            showPlay: showPlay,
          );
        },
      ),
    );
  }

  Widget _itemCard({
    required AfricaItem item,
    required Map<String, AfricaItem> profiles,
    bool showPlay = false,
  }) {
    final theme = themeFor(item.countryCode, profiles);
    final imageUrl = _imageUrlOf(item);
    final country = countryByCode(item.countryCode);
    final tag = item.tag ?? kindDefFor(item.kind).label;

    return InkWell(
      onTap: () => _showItemDetail(item, profiles),
      borderRadius: BorderRadius.circular(18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 232,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: theme.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (imageUrl != null)
                CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) {
                    return const SizedBox.expand();
                  },
                ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.04),
                      Colors.black.withOpacity(0.84),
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
                    color: Af.gold,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    tag.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Af.navy,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              if (showPlay || item.hasVideo)
                const Center(
                  child: Icon(
                    Icons.play_circle_fill_rounded,
                    color: Colors.white,
                    size: 52,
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
                          color: Af.gold,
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
                        height: 1.15,
                        fontWeight: FontWeight.w900,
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

  Widget _avatarCards({
    required List<AfricaItem> items,
    required Map<String, AfricaItem> profiles,
  }) {
    final visible = items.take(16).toList();
    return SizedBox(
      height: 166,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: visible.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = visible[index];
          final imageUrl = _imageUrlOf(item);
          final theme = themeFor(item.countryCode, profiles);

          return InkWell(
            onTap: () => _showItemDetail(item, profiles),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 118,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _kBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _kBorder),
              ),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: theme.gradient,
                      ),
                      border: Border.all(
                        color: Af.gold,
                        width: 2,
                      ),
                    ),
                    child: ClipOval(
                      child: imageUrl == null
                          ? Center(
                              child: Text(
                                initialsOf(item.title),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) {
                                return Center(
                                  child: Text(
                                    initialsOf(item.title),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Af.navy,
                      fontSize: 11.5,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (item.subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      item.subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _kMuted,
                        fontSize: 10,
                        height: 1.15,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _newsList({
    required List<AfricaItem> items,
    required Map<String, AfricaItem> profiles,
  }) {
    final visible = items.take(5).toList();
    return Column(
      children: [
        for (var index = 0; index < visible.length; index++) ...[
          _newsRow(
            item: visible[index],
            profiles: profiles,
          ),
          if (index != visible.length - 1)
            const Divider(height: 22),
        ],
      ],
    );
  }

  Widget _newsRow({
    required AfricaItem item,
    required Map<String, AfricaItem> profiles,
  }) {
    final imageUrl = _imageUrlOf(item);
    final country = countryByCode(item.countryCode);
    final date = item.createdAt;

    return InkWell(
      onTap: () => _showItemDetail(item, profiles),
      borderRadius: BorderRadius.circular(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 72,
              height: 72,
              color: _kBg,
              child: imageUrl == null
                  ? const Icon(
                      Icons.newspaper_rounded,
                      color: Af.navy,
                      size: 30,
                    )
                  : CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) {
                        return const Icon(
                          Icons.newspaper_rounded,
                          color: Af.navy,
                          size: 30,
                        );
                      },
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    if (country != null)
                      '${country.flag} ${country.name}',
                    if (item.tag != null) item.tag!,
                    if (date != null)
                      '${date.day.toString().padLeft(2, '0')}/'
                          '${date.month.toString().padLeft(2, '0')}/'
                          '${date.year}',
                  ].join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFB45309),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Af.navy,
                    fontSize: 14,
                    height: 1.2,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (item.subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _kMuted,
                      fontSize: 11.5,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: _kMuted,
          ),
        ],
      ),
    );
  }

  Widget _provinceGrid({
    required List<AfricaItem> items,
    required Map<String, AfricaItem> profiles,
  }) {
    final visible = items.take(12).toList();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: visible.length,
      gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.05,
      ),
      itemBuilder: (context, index) {
        final item = visible[index];
        final imageUrl = _imageUrlOf(item);

        return InkWell(
          onTap: () => _showItemDetail(item, profiles),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: _kBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _kBorder),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 46,
                    height: 46,
                    color: Colors.white,
                    child: imageUrl == null
                        ? const Icon(
                            Icons.map_rounded,
                            color: Af.navy,
                          )
                        : CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) {
                              return const Icon(
                                Icons.map_rounded,
                                color: Af.navy,
                              );
                            },
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Af.navy,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        item.subtitle ??
                            item.meta('capital') ??
                            'Province / région',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _kMuted,
                          fontSize: 10.5,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================================================
  // PIED DE PAGE / ÉTATS
  // ==========================================================================
  Widget _footerCard({
    required List<AfricaItem> all,
    required Map<String, AfricaItem> profiles,
    required Country country,
    required bool isAdmin,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Af.navy, Color(0xFF0A3D91)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.public_rounded,
                  color: Af.gold,
                  size: 30,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'THIX Africa',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Découvrir, voyager, étudier, entreprendre et '
              'rester connecté à l’Afrique.',
              style: TextStyle(
                color: Colors.white70,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    _openGlobalSearch(all, profiles);
                  },
                  icon: const Icon(Icons.search_rounded),
                  label: const Text('Recherche globale'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Af.gold,
                    foregroundColor: Af.navy,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    showVisaCheckSheet(
                      context,
                      fromCountryCode: kDrcCode,
                      toCountryCode: country.code,
                    );
                  },
                  icon: const Icon(Icons.badge_rounded),
                  label: const Text('Vérifier un visa'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                  ),
                ),
                if (isAdmin)
                  OutlinedButton.icon(
                    onPressed: () {
                      _openAdmin(
                        kind: 'profile',
                        country: country.code,
                      );
                    },
                    icon: const Icon(
                      Icons.admin_panel_settings_rounded,
                    ),
                    label: const Text('Admin pays'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(
                        color: Colors.white54,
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

  Widget _errorBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.red.withOpacity(0.25),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.red,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Impossible de charger les contenus Africa. '
                'Vérifie la migration SQL et la table africa_content.',
                style: TextStyle(color: Colors.red),
              ),
            ),
            TextButton(
              onPressed: _refresh,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loadingBanner() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: LinearProgressIndicator(
        color: Af.navy,
        backgroundColor: _kBorder,
      ),
    );
  }
}

// ============================================================================
// DÉTAIL D’UN CONTENU
// ============================================================================
class _AfricaItemDetailSheet extends StatelessWidget {
  final AfricaItem item;
  final Map<String, AfricaItem> profiles;

  const _AfricaItemDetailSheet({
    required this.item,
    required this.profiles,
  });

  @override
  Widget build(BuildContext context) {
    final theme = themeFor(item.countryCode, profiles);
    final country = countryByCode(item.countryCode);
    final imageUrl = _imageUrlOf(item);
    final metadata = item.metadata.entries.where((entry) {
      final value = entry.value?.toString().trim() ?? '';
      if (value.isEmpty) return false;
      return !const {
        'photos',
        'primary_color',
        'secondary_color',
        'accent_color',
        'emblem_url',
      }.contains(entry.key);
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.94,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                child: Container(
                  height: 292,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: theme.gradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (imageUrl != null)
                        CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) {
                            return const SizedBox.expand();
                          },
                        ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.08),
                              Colors.black.withOpacity(0.82),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 18,
                        right: 18,
                        bottom: 18,
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Af.gold,
                                borderRadius:
                                    BorderRadius.circular(7),
                              ),
                              child: Text(
                                (item.tag ??
                                        kindDefFor(item.kind).label)
                                    .toUpperCase(),
                                style: const TextStyle(
                                  color: Af.navy,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              item.title,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 27,
                                height: 1.12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            if (item.subtitle != null) ...[
                              const SizedBox(height: 7),
                              Text(
                                item.subtitle!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                  height: 1.3,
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
              Positioned(
                right: 14,
                top: 14,
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.45),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (country != null)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(
                          avatar: Text(country.flag),
                          label: Text(country.name),
                        ),
                        Chip(
                          avatar: const Icon(
                            Icons.location_city_rounded,
                            size: 18,
                          ),
                          label: Text(
                            'Capitale : ${country.capital}',
                          ),
                        ),
                        Chip(
                          avatar: const Icon(
                            Icons.public_rounded,
                            size: 18,
                          ),
                          label: Text(
                            'Afrique ${country.region}',
                          ),
                        ),
                      ],
                    ),
                  if (item.body != null &&
                      item.body!.trim().isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      item.body!,
                      style: const TextStyle(
                        color: _kText,
                        fontSize: 15,
                        height: 1.55,
                      ),
                    ),
                  ],
                  if (metadata.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    const Text(
                      'INFORMATIONS',
                      style: TextStyle(
                        color: Af.navy,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final entry in metadata)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF047857),
                              size: 19,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _metadataLabel(entry.key),
                                    style: const TextStyle(
                                      color: _kMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  SelectableText(
                                    entry.value.toString(),
                                    style: const TextStyle(
                                      color: Af.navy,
                                      fontWeight: FontWeight.w800,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (item.allPhotos.length > 1) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'GALERIE',
                      style: TextStyle(
                        color: Af.navy,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 132,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: item.allPhotos.length,
                        separatorBuilder: (_, __) {
                          return const SizedBox(width: 10);
                        },
                        itemBuilder: (context, index) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: CachedNetworkImage(
                              imageUrl: item.allPhotos[index],
                              width: 190,
                              height: 132,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) {
                                return Container(
                                  width: 190,
                                  height: 132,
                                  color: _kBg,
                                  child: const Icon(
                                    Icons.image_rounded,
                                    color: _kMuted,
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  if (item.hasVideo) ...[
                    const SizedBox(height: 22),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _kBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _kBorder),
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.play_circle_fill_rounded,
                                color: Af.navy,
                                size: 30,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Vidéo / reportage',
                                style: TextStyle(
                                  color: Af.navy,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SelectableText(
                            item.videoUrl!,
                            style: const TextStyle(
                              color: Color(0xFF0A3D91),
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// HELPERS
// ============================================================================
BoxDecoration _cardDecoration({double radius = 22}) {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: _kBorder),
    boxShadow: [
      BoxShadow(
        color: Af.navy.withOpacity(0.05),
        blurRadius: 18,
        offset: const Offset(0, 7),
      ),
    ],
  );
}

String? _imageUrlOf(AfricaItem? item) {
  if (item == null) return null;
  final candidates = [
    item.imageUrl,
    item.thumbnailUrl,
    ...item.photos,
  ];
  for (final candidate in candidates) {
    final clean = candidate?.trim();
    if (clean != null && clean.startsWith('http')) {
      return clean;
    }
  }
  return null;
}

String _shortCountryName(Country country) {
  switch (country.code) {
    case kDrcCode:
      return 'la RDC';
    case 'NE':
      return 'le Niger';
    case 'SN':
      return 'le Sénégal';
    case 'KE':
      return 'le Kenya';
    case 'MA':
      return 'le Maroc';
    case 'ZA':
      return 'l’Afrique du Sud';
    case 'TZ':
      return 'la Tanzanie';
    case 'RW':
      return 'le Rwanda';
    case 'NG':
      return 'le Nigeria';
    case 'EG':
      return 'l’Égypte';
    case 'CI':
      return 'la Côte d’Ivoire';
    case 'CG':
      return 'le Congo';
    case 'CF':
      return 'la Centrafrique';
    case 'GM':
      return 'la Gambie';
    case 'GN':
      return 'la Guinée';
    case 'GW':
      return 'la Guinée-Bissau';
    case 'GQ':
      return 'la Guinée équatoriale';
    case 'ST':
      return 'São Tomé-et-Príncipe';
    default:
      return country.name;
  }
}

String _metadataLabel(String key) {
  const labels = {
    'role': 'Fonction / rôle',
    'mandate': 'Mandat',
    'official_url': 'Site officiel',
    'source_name': 'Source',
    'source_url': 'Lien de la source',
    'published_label': 'Date',
    'capital': 'Chef-lieu',
    'population': 'Population',
    'governor': 'Gouverneur / responsable',
    'birth': 'Naissance',
    'death': 'Décès',
    'nationality': 'Nationalité',
    'date_label': 'Date',
    'location': 'Lieu',
    'competition': 'Compétition / contexte',
    'duration': 'Durée',
    'best_period': 'Meilleure période',
    'region_origin': 'Région d’origine',
    'greeting': 'Salutation',
    'translation': 'Traduction',
    'speakers': 'Locuteurs',
    'start_date': 'Date de début',
    'end_date': 'Date de fin',
    'city': 'Ville',
    'venue': 'Lieu',
    'organizer': 'Organisateur',
    'registration_url': 'Lien d’inscription',
    'organization': 'Organisation',
    'contract_type': 'Type de contrat',
    'deadline': 'Date limite',
    'application_url': 'Lien de candidature',
    'level': 'Niveau',
    'amount': 'Montant / avantages',
    'sector': 'Secteur',
    'address': 'Adresse',
    'phone': 'Téléphone',
    'email': 'Email',
    'website': 'Site web',
    'verified_label': 'Vérification',
    'represented_country': 'Pays représenté',
    'opening_hours': 'Horaires',
    'processing_time': 'Délai indicatif',
    'fee': 'Frais indicatifs',
    'validity': 'Validité / séjour',
    'application_center': 'Centre de demande',
    'programs': 'Filières principales',
    'services': 'Services',
    'origin': 'Origine',
    'ingredients': 'Ingrédients',
    'preparation_time': 'Temps de préparation',
    'language': 'Langue',
    'phrase': 'Phrase',
    'pronunciation': 'Prononciation',
    'audio_url': 'Audio',
    'meaning': 'Signification',
    'provider': 'Compagnie / prestataire',
    'departure': 'Départ',
    'arrival': 'Arrivée',
    'schedule': 'Horaires',
    'price_label': 'Prix indicatif',
    'booking_url': 'Lien officiel',
    'service_type': 'Type de service',
    'contact_url': 'Lien de contact',
    'languages': 'Langues',
    'area': 'Superficie',
    'currency': 'Monnaie',
    'dial_code': 'Indicatif',
    'timezone': 'Fuseau horaire',
    'motto': 'Devise',
    'driving_side': 'Conduite',
    'plug_type': 'Prise électrique',
    'emergency_numbers': 'Numéros d’urgence',
    'cta_label': 'Bouton',
  };

  final known = labels[key];
  if (known != null) return known;

  final text = key.replaceAll('_', ' ').trim();
  if (text.isEmpty) return 'Information';
  return '${text[0].toUpperCase()}${text.substring(1)}';
}
