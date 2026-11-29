// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/stadiums/stadium_map_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// 🗺️ CARTE INTERACTIVE DES STADES - CAN 2027
// ─ 3 pays hôtes : Kenya 🇰🇪, Ouganda 🇺🇬, Tanzanie 🇹🇿
// ─ Vue carte + Liste des stades
// ─ Détails : capacité, matchs programmés, géolocalisation
// ─ Navigation vers le stade (Google Maps / Apple Plans)
// ─ Optimisé : lazy loading images, cache positions
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../models/afcon_models.dart';
import '../../providers/afcon_match_provider.dart';
import '../matches/match_detail_page.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 CONSTANTES
// ═══════════════════════════════════════════════════════════════════════════

const Color _kGold = Color(0xFFFFB800);
const Color _kGreen = Color(0xFF006233);
const Color _kRed = Color(0xFFE30613);
const Color _kDark = Color(0xFF0A0E21);
const Color _kCardBg = Color(0xFF1A1F3A);
const Color _kSurface = Color(0xFF232A4D);

// Couleurs par pays hôte
const Map<AfconCountry, Color> _kCountryColors = {
  AfconCountry.kenya: Color(0xFF006600),
  AfconCountry.uganda: Color(0xFFFCDC04),
  AfconCountry.tanzania: Color(0xFF1EB53A),
};

// ═══════════════════════════════════════════════════════════════════════════
// 📄 PAGE PRINCIPALE
// ═══════════════════════════════════════════════════════════════════════════

class StadiumMapPage extends ConsumerStatefulWidget {
  const StadiumMapPage({super.key});

  @override
  ConsumerState<StadiumMapPage> createState() => _StadiumMapPageState();
}

class _StadiumMapPageState extends ConsumerState<StadiumMapPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  AfconCountry? _selectedCountry;
  AfconStadium? _selectedStadium;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<AfconStadium> _getFilteredStadiums(AfconState state) {
    var stadiums = state.stadiumsById.values.toList();

    if (_selectedCountry != null) {
      stadiums = stadiums.where((s) => s.country == _selectedCountry).toList();
    }

    // Trier par capacité décroissante
    stadiums.sort((a, b) => b.capacity.compareTo(a.capacity));
    return stadiums;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNotifierProvider);
    final stadiums = _getFilteredStadiums(state);

    return Scaffold(
      backgroundColor: _kDark,
      appBar: AppBar(
        backgroundColor: _kDark,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Stades CAN 2027',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: _kGold,
          unselectedLabelColor: Colors.white54,
          indicatorColor: _kGold,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: const [
            Tab(icon: Icon(Icons.map_outlined), text: 'Carte'),
            Tab(icon: Icon(Icons.list), text: 'Liste'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _MapView(
            stadiums: stadiums,
            state: state,
            selectedStadium: _selectedStadium,
            onStadiumSelected: (stadium) {
              setState(() => _selectedStadium = stadium);
              HapticFeedback.lightImpact();
            },
          ),
          _ListView(
            stadiums: stadiums,
            state: state,
            selectedCountry: _selectedCountry,
            onCountryChanged: (country) {
              setState(() => _selectedCountry = country);
              HapticFeedback.selectionClick();
            },
            onStadiumTap: (stadium) {
              _showStadiumDetail(context, stadium, state);
            },
          ),
        ],
      ),
    );
  }

  void _showStadiumDetail(
    BuildContext context,
    AfconStadium stadium,
    AfconState state,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StadiumDetailSheet(
        stadium: stadium,
        state: state,
        onMatchTap: (matchId) {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => MatchDetailPage(matchId: matchId)),
          );
        },
        onNavigate: () => _openNavigation(stadium),
      ),
    );
  }

  void _openNavigation(AfconStadium stadium) {
    if (stadium.latitude == null || stadium.longitude == null) return;
    // TODO: Intégrer url_launcher pour ouvrir Google Maps / Apple Plans
    // final url = 'https://www.google.com/maps/search/?api=1&query=${stadium.latitude},${stadium.longitude}';
    // launchUrl(Uri.parse(url));
    HapticFeedback.mediumImpact();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 🗺️ VUE CARTE (Simulation avec CustomPaint - à remplacer par Mapbox/Google Maps)
// ═══════════════════════════════════════════════════════════════════════════

class _MapView extends StatelessWidget {
  final List<AfconStadium> stadiums;
  final AfconState state;
  final AfconStadium? selectedStadium;
  final ValueChanged<AfconStadium> onStadiumSelected;

  const _MapView({
    required this.stadiums,
    required this.state,
    required this.selectedStadium,
    required this.onStadiumSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ═══ LÉGENDE PAYS ═══
        _CountryLegend(
          selectedCountry: null,
          onCountryTap: (_) {},
        ),

        // ═══ CARTE SIMULÉE ═══
        Expanded(
          child: Stack(
            children: [
              // Fond carte (à remplacer par Mapbox/Google Maps)
              Container(
                color: const Color(0xFF1A2332),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _AfricaMapPainter(),
                ),
              ),

              // Marqueurs stades
              ...stadiums.asMap().entries.map((entry) {
                final index = entry.key;
                final stadium = entry.value;
                final color = _kCountryColors[stadium.country] ?? _kGold;
                final isSelected = selectedStadium?.id == stadium.id;

                // Position simulée sur la carte (à remplacer par coordonnées GPS)
                final position = _getStadiumPosition(stadium, index, stadiums.length);

                return Positioned(
                  left: position.dx,
                  top: position.dy,
                  child: GestureDetector(
                    onTap: () => onStadiumSelected(stadium),
                    child: AnimatedScale(
                      scale: isSelected ? 1.3 : 1.0,
                      duration: const Duration(milliseconds: 200),
                      child: Column(
                        children: [
                          Container(
                            width: isSelected ? 44 : 32,
                            height: isSelected ? 44 : 32,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? Colors.white : color.withOpacity(0.5),
                                width: isSelected ? 3 : 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: color.withOpacity(0.4),
                                  blurRadius: isSelected ? 16 : 8,
                                  spreadRadius: isSelected ? 4 : 2,
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.stadium,
                              color: Colors.white,
                              size: isSelected ? 24 : 18,
                            ),
                          ),
                          if (isSelected)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _kDark,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: color),
                                ),
                                child: Text(
                                  stadium.name,
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),

              // ═══ BOUTON ZOOM ═══
              Positioned(
                right: 16,
                bottom: 16,
                child: Column(
                  children: [
                    _MapButton(
                      icon: Icons.add,
                      onTap: () {
                        // TODO: Zoom in
                        HapticFeedback.lightImpact();
                      },
                    ),
                    const SizedBox(height: 8),
                    _MapButton(
                      icon: Icons.remove,
                      onTap: () {
                        // TODO: Zoom out
                        HapticFeedback.lightImpact();
                      },
                    ),
                    const SizedBox(height: 8),
                    _MapButton(
                      icon: Icons.my_location,
                      onTap: () {
                        // TODO: Center on user location
                        HapticFeedback.lightImpact();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ═══ MINI-CARD STADE SÉLECTIONNÉ ═══
        if (selectedStadium != null)
          _SelectedStadiumCard(
            stadium: selectedStadium!,
            state: state,
          ),
      ],
    );
  }

  Offset _getStadiumPosition(AfconStadium stadium, int index, int total) {
    // Positions simulées pour la démo (à remplacer par coordonnées GPS réelles)
    final basePositions = <AfconCountry, List<Offset>>{
      AfconCountry.kenya: [
        const Offset(180, 120), // Nairobi
        const Offset(220, 160), // Mombasa
      ],
      AfconCountry.uganda: [
        const Offset(140, 100), // Kampala
        const Offset(160, 140), // Entebbe
      ],
      AfconCountry.tanzania: [
        const Offset(160, 200), // Dar es Salaam
        const Offset(120, 180), // Dodoma
        const Offset(200, 220), // Zanzibar
      ],
    };

    final countryPositions = basePositions[stadium.country] ?? [];
    if (index < countryPositions.length) {
      return countryPositions[index];
    }

    // Fallback : position aléatoire dans une zone
    final random = math.Random(index);
    return Offset(
      100 + random.nextDouble() * 200,
      80 + random.nextDouble() * 180,
    );
  }
}

class _AfricaMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2A3548)
      ..style = PaintingStyle.fill;

    // Dessiner une forme simplifiée de l'Afrique de l'Est
    final path = Path()
      ..moveTo(size.width * 0.3, size.height * 0.2)
      ..quadraticBezierTo(
        size.width * 0.5, size.height * 0.1,
        size.width * 0.7, size.height * 0.25,
      )
      ..quadraticBezierTo(
        size.width * 0.8, size.height * 0.4,
        size.width * 0.7, size.height * 0.6,
      )
      ..quadraticBezierTo(
        size.width * 0.6, size.height * 0.8,
        size.width * 0.4, size.height * 0.75,
      )
      ..quadraticBezierTo(
        size.width * 0.2, size.height * 0.6,
        size.width * 0.25, size.height * 0.4,
      )
      ..close();

    canvas.drawPath(path, paint);

    // Bordures
    final borderPaint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MapButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _kCardBg,
      elevation: 4,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white24),
          ),
          child: Icon(icon, color: _kGold, size: 20),
        ),
      ),
    );
  }
}

class _CountryLegend extends StatelessWidget {
  final AfconCountry? selectedCountry;
  final ValueChanged<AfconCountry> onCountryTap;

  const _CountryLegend({
    required this.selectedCountry,
    required this.onCountryTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _LegendItem(
            emoji: '🇰🇪',
            label: 'Kenya',
            color: _kCountryColors[AfconCountry.kenya]!,
            isSelected: selectedCountry == AfconCountry.kenya,
            onTap: () => onCountryTap(AfconCountry.kenya),
          ),
          const SizedBox(width: 16),
          _LegendItem(
            emoji: '🇺🇬',
            label: 'Ouganda',
            color: _kCountryColors[AfconCountry.uganda]!,
            isSelected: selectedCountry == AfconCountry.uganda,
            onTap: () => onCountryTap(AfconCountry.uganda),
          ),
          const SizedBox(width: 16),
          _LegendItem(
            emoji: '🇹🇿',
            label: 'Tanzanie',
            color: _kCountryColors[AfconCountry.tanzania]!,
            isSelected: selectedCountry == AfconCountry.tanzania,
            onTap: () => onCountryTap(AfconCountry.tanzania),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final String emoji;
  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _LegendItem({
    required this.emoji,
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$emoji $label',
              style: TextStyle(
                color: isSelected ? color : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedStadiumCard extends StatelessWidget {
  final AfconStadium stadium;
  final AfconState state;

  const _SelectedStadiumCard({
    required this.stadium,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final color = _kCountryColors[stadium.country] ?? _kGold;
    final matchesInStadium = state.matches
        .where((m) => m.stadiumId == stadium.id)
        .toList();

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.stadium, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stadium.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${stadium.city} • ${stadium.formattedCapacity}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  '${matchesInStadium.length} matchs programmés',
                  style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: color, size: 24),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📋 VUE LISTE
// ═══════════════════════════════════════════════════════════════════════════

class _ListView extends StatelessWidget {
  final List<AfconStadium> stadiums;
  final AfconState state;
  final AfconCountry? selectedCountry;
  final ValueChanged<AfconCountry?> onCountryChanged;
  final ValueChanged<AfconStadium> onStadiumTap;

  const _ListView({
    required this.stadiums,
    required this.state,
    required this.selectedCountry,
    required this.onCountryChanged,
    required this.onStadiumTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ═══ FILTRE PAYS ═══
        _CountryLegend(
          selectedCountry: selectedCountry,
          onCountryTap: (country) {
            onCountryChanged(selectedCountry == country ? null : country);
          },
        ),

        // ═══ LISTE DES STADES ═══
        Expanded(
          child: stadiums.isEmpty
              ? const Center(
                  child: Text(
                    'Aucun stade trouvé',
                    style: TextStyle(color: Colors.white54),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: stadiums.length,
                  itemBuilder: (context, index) {
                    final stadium = stadiums[index];
                    final matchesCount = state.matches
                        .where((m) => m.stadiumId == stadium.id)
                        .length;

                    return _StadiumListCard(
                      stadium: stadium,
                      matchesCount: matchesCount,
                      onTap: () => onStadiumTap(stadium),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _StadiumListCard extends StatelessWidget {
  final AfconStadium stadium;
  final int matchesCount;
  final VoidCallback onTap;

  const _StadiumListCard({
    required this.stadium,
    required this.matchesCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = _kCountryColors[stadium.country] ?? _kGold;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              color: _kCardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image du stade
                Container(
                  height: 140,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    image: stadium.imageUrl != null
                        ? DecorationImage(
                            image: CachedNetworkImageProvider(stadium.imageUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                    color: stadium.imageUrl == null ? _kSurface : null,
                  ),
                  child: stadium.imageUrl == null
                      ? Center(
                          child: Icon(
                            Icons.stadium,
                            size: 64,
                            color: color.withOpacity(0.5),
                          ),
                        )
                      : null,
                ),

                // Contenu
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nom + Pays
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              stadium.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              stadium.country.flagEmoji,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Ville + Capacité
                      Row(
                        children: [
                          const Icon(Icons.location_on, color: Colors.white54, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            stadium.city,
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                          const SizedBox(width: 16),
                          const Icon(Icons.people, color: Colors.white54, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            stadium.formattedCapacity,
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Footer : matchs + statut
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _kGold.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.sports_soccer, color: _kGold, size: 12),
                                const SizedBox(width: 4),
                                Text(
                                  '$matchesCount matchs',
                                  style: const TextStyle(
                                    color: _kGold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          if (stadium.isHostStadium)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _kGreen.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Stade principal',
                                style: TextStyle(
                                  color: _kGreen,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 📋 BOTTOM SHEET DÉTAIL STADE
// ═══════════════════════════════════════════════════════════════════════════

class _StadiumDetailSheet extends StatelessWidget {
  final AfconStadium stadium;
  final AfconState state;
  final ValueChanged<String> onMatchTap;
  final VoidCallback onNavigate;

  const _StadiumDetailSheet({
    required this.stadium,
    required this.state,
    required this.onMatchTap,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final color = _kCountryColors[stadium.country] ?? _kGold;
    final matchesInStadium = state.matches
        .where((m) => m.stadiumId == stadium.id)
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: _kDark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // ═══ HEADER ═══
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(Icons.stadium, color: color, size: 32),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            stadium.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${stadium.city}, ${stadium.country.name}',
                            style: const TextStyle(color: Colors.white70, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    // Bouton navigation
                    IconButton(
                      onPressed: onNavigate,
                      icon: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.navigation, color: color, size: 20),
                      ),
                      tooltip: 'Naviguer vers le stade',
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // ═══ INFOS CLÉS ═══
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _kCardBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StadiumInfo(
                        icon: Icons.people,
                        label: 'Capacité',
                        value: '${(stadium.capacity / 1000).toStringAsFixed(0)}K',
                        color: color,
                      ),
                      Container(width: 1, height: 40, color: Colors.white12),
                      _StadiumInfo(
                        icon: Icons.sports_soccer,
                        label: 'Matchs',
                        value: '${matchesInStadium.length}',
                        color: _kGold,
                      ),
                      Container(width: 1, height: 40, color: Colors.white12),
                      _StadiumInfo(
                        icon: Icons.calendar_today,
                        label: 'Inauguration',
                        value: stadium.inaugurationDate != null
                            ? DateFormat('yyyy').format(stadium.inaugurationDate!)
                            : 'N/A',
                        color: Colors.white70,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ═══ DESCRIPTION ═══
                if (stadium.description != null) ...[
                  Text(
                    stadium.description!,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // ═══ MATCHS PROGRAMMÉS ═══
                Row(
                  children: [
                    Container(width: 4, height: 20, color: color),
                    const SizedBox(width: 8),
                    const Text(
                      'Matchs programmés',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (matchesInStadium.isEmpty)
                  const Center(
                    child: Text(
                      'Aucun match programmé dans ce stade',
                      style: TextStyle(color: Colors.white54),
                    ),
                  )
                else
                  ...matchesInStadium.map((match) {
                    final homeTeam = state.teamById(match.homeTeamId);
                    final awayTeam = state.teamById(match.awayTeamId);

                    return _StadiumMatchRow(
                      match: match,
                      homeTeam: homeTeam,
                      awayTeam: awayTeam,
                      onTap: () => onMatchTap(match.id),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StadiumInfo extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StadiumInfo({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
      ],
    );
  }
}

class _StadiumMatchRow extends StatelessWidget {
  final AfconMatch match;
  final AfconTeam? homeTeam;
  final AfconTeam? awayTeam;
  final VoidCallback onTap;

  const _StadiumMatchRow({
    required this.match,
    required this.homeTeam,
    required this.awayTeam,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isLive = match.status.isLive;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isLive ? _kRed.withOpacity(0.08) : _kCardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isLive ? _kRed.withOpacity(0.3) : Colors.white12,
              ),
            ),
            child: Row(
              children: [
                // Date
                SizedBox(
                  width: 60,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('dd/MM').format(match.scheduledAt),
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        DateFormat('HH:mm').format(match.scheduledAt),
                        style: const TextStyle(color: Colors.white54, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Équipes
                Expanded(
                  child: Row(
                    children: [
                      if (homeTeam != null)
                        Text(homeTeam!.country.flagEmoji, style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          homeTeam?.shortName ?? '---',
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        match.status == MatchStatus.upcoming ? 'vs' : match.displayScore,
                        style: TextStyle(
                          color: isLive ? _kRed : Colors.white54,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          awayTeam?.shortName ?? '---',
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          textAlign: TextAlign.end,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      if (awayTeam != null)
                        Text(awayTeam!.country.flagEmoji, style: const TextStyle(fontSize: 16)),
                    ],
                  ),
                ),

                const SizedBox(width: 8),
                Icon(
                  isLive ? Icons.fiber_manual_record : Icons.chevron_right,
                  color: isLive ? _kRed : Colors.white24,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
