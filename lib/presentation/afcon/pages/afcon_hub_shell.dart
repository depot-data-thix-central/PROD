// ═══════════════════════════════════════════════════════════════════════════
// 📁 lib/presentation/afcon/pages/afcon_hub_shell.dart
// 🧭 SHELL HUB — Accueil · AFCON · Traducteur (FAB) · Découvrir · SOS
// ─ Point d'entrée : Navigator.push(AfconHubShell()) depuis home_hub_grid.dart
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../core/afcon_hub_theme.dart';
import 'afcon_home_page.dart';
import 'afcon_matches_page.dart';

class AfconHubShell extends StatefulWidget {
  const AfconHubShell({super.key});

  @override
  State<AfconHubShell> createState() => _AfconHubShellState();
}

class _AfconHubShellState extends State<AfconHubShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AfconHub.background,
      body: IndexedStack(
        index: _index,
        children: [
          AfconHomePage(
            onOpenSos: () => _go(4),
            onOpenTranslator: () => _go(2),
            onOpenDiscover: () => _go(3),
          ),
          const AfconMatchesPage(), // ✅ ton ancien centre de matchs (tabs)
          // TODO: remplacer par ton module traduction (ou thix_ia)
          const _HubPlaceholder(
            icon: Icons.translate_rounded,
            color: AfconHub.blue,
            title: 'Traducteur',
            subtitle: 'Traduction en direct — 45 langues.\nParlez ou tapez.',
          ),
          // TODO: remplacer par mon_pays / feed (tourisme & découverte)
          const _HubPlaceholder(
            icon: Icons.explore_rounded,
            color: AfconHub.iconTeal,
            title: 'Découvrir',
            subtitle: 'Safaris, visites & bons plans\nau Kenya, Tanzanie et Ouganda.',
          ),
          // TODO: remplacer par la feature thix_sos existante
          const _HubPlaceholder(
            icon: Icons.notifications_active_rounded,
            color: AfconHub.sosRed,
            title: 'Centre SOS',
            subtitle: 'Urgences & assistance en temps réel.',
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AfconHub.blue,
        foregroundColor: Colors.white,
        elevation: 4,
        onPressed: () => _go(2),
        child: const Icon(Icons.mic_rounded, size: 26),
      ),
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 12,
        height: 66,
        padding: EdgeInsets.zero,
        notchMargin: 8,
        shape: const CircularNotchedRectangle(),
        child: Row(
          children: [
            _NavItem(
              icon: Icons.home_rounded,
              label: 'Accueil',
              active: _index == 0,
              onTap: () => _go(0),
            ),
            _NavItem(
              icon: Icons.emoji_events_rounded,
              label: 'AFCON',
              active: _index == 1,
              onTap: () => _go(1),
            ),
            SizedBox(
              width: 72,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    'Traducteur',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: _index == 2
                          ? AfconHub.blue
                          : AfconHub.textMuted,
                    ),
                  ),
                ),
              ),
            ),
            _NavItem(
              icon: Icons.location_on_rounded,
              label: 'Découvrir',
              active: _index == 3,
              onTap: () => _go(3),
            ),
            _NavItem(
              icon: Icons.notifications_active_rounded,
              label: 'SOS',
              active: _index == 4,
              color: AfconHub.sosRed,
              onTap: () => _go(4),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color? color;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? (active ? AfconHub.blue : AfconHub.textFaint);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: c, size: 24),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: c,
                fontSize: 10,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HubPlaceholder extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _HubPlaceholder({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 36),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                color: AfconHub.textDark,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AfconHub.textMuted,
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AfconHub.tileYellow,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '🚧 Bientôt disponible',
                style: TextStyle(
                  color: AfconHub.alertText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
