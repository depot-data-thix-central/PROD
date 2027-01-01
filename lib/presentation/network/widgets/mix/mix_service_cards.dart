// lib/presentation/network/widgets/mix/mix_service_cards.dart
//
// Cartes « services » du fil — THIX HUB
// Charte NetworkProHome : encre/blanc, pills 28, rouge = urgence uniquement.
// Chaque carte est masquable (✕ → FeedPrefs.hide('svc:xxx'), persisté).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:thix_id/services/document_service.dart';
import 'package:thix_id/services/wallet_service.dart';
import 'package:thix_id/services/authorities_service.dart';
import 'package:thix_id/services/thidia_service.dart';
import 'package:thix_id/models/country.dart';
import 'package:thix_id/models/authority.dart';
import 'package:thix_id/models/wallet_model.dart';
import 'package:thix_id/models/thidia_video.dart';
import '../../ent_kit.dart';

// ════════════════════════════════════════════════════════════════════════════
// PALETTE NEUTRE (miroir de NetworkProHome)
// ════════════════════════════════════════════════════════════════════════════
class _N {
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF000000) : Colors.white;
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFF4F4F5);
  static Color ink(BuildContext c) => dark(c) ? Colors.white : const Color(0xFF111111);
  static Color onInk(BuildContext c) => dark(c) ? Colors.black : Colors.white;
  static Color grey(BuildContext c) => dark(c) ? const Color(0xFFA1A1AA) : const Color(0xFF6B6B70);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE8E8EA);
  static const Color live = Color(0xFFE5484D);
  static const Color ok = Color(0xFF16A34A);
  static const Color gold = Color(0xFFF59E0B);
}

// ════════════════════════════════════════════════════════════════════════════
// HELPERS UI
// ════════════════════════════════════════════════════════════════════════════
BoxDecoration _deco(BuildContext c) => BoxDecoration(
  color: _N.bg(c),
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: _N.line(c)),
  boxShadow: Ent.shadow(const Color(0xFF0A0A0B), a: 0.05, blur: 10, y: 3),
);

Widget _pill(BuildContext c, String label, IconData icon, {
  required bool primary,
  required VoidCallback onTap,
  Color? color,
}) {
  final c0 = color ?? _N.ink(c);
  return GestureDetector(
    onTap: () {
      HapticFeedback.selectionClick();
      onTap();
    },
    child: Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: primary ? c0 : Colors.transparent,
        borderRadius: BorderRadius.circular(Ent.rPill),
        border: Border.all(color: primary ? c0 : _N.line(c)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: primary ? _N.onInk(c) : c0),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: primary ? (color != null ? Colors.white : _N.onInk(c)) : c0,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _HideX extends StatelessWidget {
  final VoidCallback? onHide;
  const _HideX(this.onHide);

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onHide,
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: Icon(Icons.close_rounded, size: 15, color: _N.grey(context)),
    ),
  );
}

Widget _shell(BuildContext c, {
  required Widget child,
  VoidCallback? onHide,
  Color? bg,
  Color? border,
}) => Container(
  margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
  padding: const EdgeInsets.all(14),
  decoration: bg != null
    ? BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border ?? _N.line(c)),
        boxShadow: Ent.shadow(const Color(0xFF0A0A0B), a: 0.06, blur: 12, y: 4),
      )
    : _deco(c),
  child: Stack(
    children: [
      child,
      if (onHide != null) Positioned(top: 0, right: 0, child: _HideX(onHide)),
    ],
  ),
);

// ════════════════════════════════════════════════════════════════════════════
// PROVIDERS (données réelles du dépôt)
// ════════════════════════════════════════════════════════════════════════════
class MixVaultStats {
  final int total, sealed, public;
  final double ko;
  const MixVaultStats(this.total, this.sealed, this.public, this.ko);
}

final mixVaultStatsProvider = FutureProvider.autoDispose<MixVaultStats?>((ref) async {
  try {
    final service = DocumentService();
    final docs = await service.fetchDocuments();
    var sealed = 0, public = 0;
    double bytes = 0;
    for (final d in docs) {
      if (d.isSealed) sealed++;
      if (d.isPublic) public++;
      bytes += d.sizeBytes;
    }
    return MixVaultStats(docs.length, sealed, public, bytes / 1024);
  } catch (_) {
    return null;
  }
});

final mixWalletProvider = FutureProvider.autoDispose<WalletModel?>((ref) async {
  try {
    final service = WalletService();
    return await service.getWallet();
  } catch (_) {
    return null;
  }
});

final mixAuthoritiesProvider = FutureProvider.autoDispose<List<Authority>>((ref) async {
  try {
    final service = AuthoritiesService();
    return await service.fetchActiveAuthorities();
  } catch (_) {
    return const [];
  }
});

final mixThidiaVideosProvider = FutureProvider.autoDispose<List<ThidiaVideo>>((ref) async {
  try {
    final service = ThidiaService();
    return await service.fetchTrendingVideos(limit: 10);
  } catch (_) {
    return const [];
  }
});

/// Pays du jour (rotation quotidienne sur la liste réelle du module Pays).
Country mixCountryOfDay() {
  final list = Country.africanCountries;
  if (list.isEmpty) return Country.fallback;
  return list[DateTime.now().difference(DateTime(2026)).inDays % list.length];
}

// ════════════════════════════════════════════════════════════════════════════
// 1) SOS — CARTE PUB
// ════════════════════════════════════════════════════════════════════════════
class MixSosPromoCard extends StatelessWidget {
  final VoidCallback? onHide;
  const MixSosPromoCard({super.key, this.onHide});

  @override
  Widget build(BuildContext context) => _shell(
    context,
    onHide: onHide,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _N.live.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.emergency_rounded, size: 18, color: _N.live),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'THIX SOS',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: _N.ink(context)),
                  ),
                  Text(
                    'Connecter · Protéger · Agir',
                    style: TextStyle(fontSize: 11, color: _N.grey(context)),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Une alerte d\'urgence en 2 secondes. Votre position n\'est partagée qu\'avec vos secouristes, uniquement pendant l\'alerte.',
          style: TextStyle(fontSize: 12, height: 1.4, color: _N.ink(context)),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _pill(context, 'Découvrir', Icons.explore_outlined,
              primary: true,
              onTap: () => context.push('/thix-sos'),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _N.ok.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(Ent.rPill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(color: _N.ok, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 5),
                  const Text(
                    'Protection 24/7',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _N.ok),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
// 2) SOS — ACTION « LANCER UNE ALERTE »
// ════════════════════════════════════════════════════════════════════════════
class MixSosAlertCard extends StatelessWidget {
  final VoidCallback? onHide;
  const MixSosAlertCard({super.key, this.onHide});

  @override
  Widget build(BuildContext context) => _shell(
    context,
    onHide: onHide,
    bg: _N.live.withValues(alpha: 0.05),
    border: _N.live.withValues(alpha: 0.30),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.radar_rounded, size: 17, color: _N.live),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'En danger ?',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: _N.ink(context)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Ouvrez SOS puis maintenez le bouton 2 s pour alerter vos cercles de secours.',
          style: TextStyle(fontSize: 11.5, height: 1.35, color: _N.grey(context)),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: _pill(
            context,
            'Lancer une alerte',
            Icons.sos_rounded,
            primary: true,
            color: _N.live,
            onTap: () => context.push('/thix-sos'),
          ),
        ),
      ],
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
// 3) PAYS — « DÉCOUVRIR UN PAYS »
// ════════════════════════════════════════════════════════════════════════════
class MixCountryCard extends StatelessWidget {
  final Country country;
  final VoidCallback? onHide;
  const MixCountryCard({super.key, required this.country, this.onHide});

  @override
  Widget build(BuildContext context) {
    final pop = country.population;
    return _shell(
      context,
      onHide: onHide,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(country.flag, style: const TextStyle(fontSize: 34)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PAYS DU JOUR',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                        color: _N.grey(context),
                      ),
                    ),
                    Text(
                      country.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: _N.ink(context),
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      '${country.region} · Capitale : ${country.capital}${pop != null ? ' · ≈ ${(pop / 1000000).toStringAsFixed(pop >= 10000000 ? 0 : 1)} M hab.' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: _N.grey(context)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final t in const ['Culture & traditions', 'Institutions', 'Économie', 'Tourisme'])
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: _N.soft(context),
                    borderRadius: BorderRadius.circular(Ent.rPill),
                  ),
                  child: Text(
                    t,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _N.ink(context)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _pill(
                  context,
                  'Découvrir ${country.name}',
                  Icons.public_rounded,
                  primary: true,
                  onTap: () => context.push('/mon-pays'),
                ),
              ),
              const SizedBox(width: 8),
              _pill(
                context,
                'Autorités',
                Icons.account_balance_rounded,
                primary: false,
                onTap: () => context.push('/mon-pays'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// 4) HAUTES AUTORITÉS (bande horizontale)
// ════════════════════════════════════════════════════════════════════════════
class MixAuthoritiesBand extends StatelessWidget {
  final List<Authority> authorities;
  final VoidCallback? onHide;
  const MixAuthoritiesBand({super.key, required this.authorities, this.onHide});

  @override
  Widget build(BuildContext context) {
    if (authorities.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              MixBandHeader(
                title: 'Hautes autorités',
                icon: Icons.account_balance_rounded,
                color: _N.ink(context),
                onSeeAll: () => context.push('/mon-pays'),
                seeAllLabel: 'Voir tout',
              ),
              Positioned(top: 2, right: 12, child: _HideX(onHide)),
            ],
          ),
          SizedBox(
            height: 148,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: authorities.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (c, i) {
                final a = authorities[i];
                final img = a.photoUrl;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    c.push('/mon-pays');
                  },
                  child: Container(
                    width: 118,
                    padding: const EdgeInsets.all(10),
                    decoration: _deco(c),
                    child: Column(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: _N.line(c), width: 1.4),
                          ),
                          child: ClipOval(
                            child: img.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: img,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 140,
                                  errorWidget: (_, __, ___) => Container(
                                    color: _N.soft(c),
                                    child: Icon(Icons.person_rounded, size: 24, color: _N.grey(c)),
                                  ),
                                )
                              : Container(
                                  color: _N.soft(c),
                                  child: Icon(Icons.person_rounded, size: 24, color: _N.grey(c)),
                                ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          a.name,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: _N.ink(c),
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          a.title,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 9, color: _N.grey(c), height: 1.2),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// 5) THIX DOC — ENVOYER / SÉCURISER
// ════════════════════════════════════════════════════════════════════════════
class MixVaultCard extends StatelessWidget {
  final MixVaultStats? stats;
  final VoidCallback? onHide;
  const MixVaultCard({super.key, this.stats, this.onHide});

  @override
  Widget build(BuildContext context) {
    final s = stats;
    final pct = (s == null || s.total == 0) ? 0.0 : s.sealed / s.total;
    return _shell(
      context,
      onHide: onHide,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _N.soft(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.shield_outlined, size: 18, color: _N.ink(context)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'THIX Doc · Coffre-fort',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: _N.ink(context)),
                    ),
                    Text(
                      'Scellé · signé · audité',
                      style: TextStyle(fontSize: 10.5, color: _N.grey(context)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            s == null
              ? 'Scellez, signez et envoyez vos documents en toute sécurité (SHA-256).'
              : '${s.total} document${s.total > 1 ? 's' : ''} · ${s.sealed} scellé${s.sealed > 1 ? 's' : ''} · ${s.public} public${s.public > 1 ? 's' : ''} · ${s.ko.round()} Ko',
            style: TextStyle(fontSize: 12, height: 1.35, color: _N.ink(context)),
          ),
          if (s != null && s.total > 0) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 5,
                backgroundColor: _N.soft(context),
                color: _N.ink(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${(pct * 100).round()} % scellés SHA-256',
              style: TextStyle(fontSize: 10, color: _N.grey(context)),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _pill(
                  context,
                  'Envoyer un doc',
                  Icons.send_rounded,
                  primary: true,
                  onTap: () => context.push('/vault'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _pill(
                  context,
                  'Sécuriser',
                  Icons.lock_outline_rounded,
                  primary: false,
                  onTap: () => context.push('/vault'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// 6) THIX MONEY
// ════════════════════════════════════════════════════════════════════════════
class MixMoneyCard extends StatelessWidget {
  final WalletModel? wallet;
  final VoidCallback? onHide;
  const MixMoneyCard({super.key, this.wallet, this.onHide});

  @override
  Widget build(BuildContext context) {
    final w = wallet;
    return _shell(
      context,
      onHide: onHide,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _N.soft(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.account_balance_wallet_rounded, size: 18, color: _N.ink(context)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'THIX Money',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: _N.ink(context)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (w != null)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Solde USD', style: TextStyle(fontSize: 10, color: _N.grey(context))),
                      Text(
                        '${w.balanceUsd} \$',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _N.ink(context)),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 30, color: _N.line(context)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Solde CDF', style: TextStyle(fontSize: 10, color: _N.grey(context))),
                        Text(
                          '${w.balanceCdf} FC',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _N.ink(context)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          else
            Text(
              'Payez, transférez et gérez votre argent en USD et CDF, en toute sécurité.',
              style: TextStyle(fontSize: 12, height: 1.35, color: _N.ink(context)),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _pill(
                  context,
                  'Ouvrir le wallet',
                  Icons.arrow_forward_rounded,
                  primary: true,
                  onTap: () => context.push('/thix-money'),
                ),
              ),
              const SizedBox(width: 8),
              _pill(
                context,
                'Historique',
                Icons.receipt_long_rounded,
                primary: false,
                onTap: () => context.push('/thix-money'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// 7) AFCON 2027
// ════════════════════════════════════════════════════════════════════════════
class MixAfconCard extends StatelessWidget {
  final VoidCallback? onHide;
  const MixAfconCard({super.key, this.onHide});

  @override
  Widget build(BuildContext context) {
    final ink = _N.ink(context);
    final on = _N.onInk(context);
    return _shell(
      context,
      onHide: onHide,
      bg: ink,
      border: ink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🏆', style: TextStyle(fontSize: 26)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AFCON 2027',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: on,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'Pamoja · Kenya · Tanzanie · Ouganda',
                      style: TextStyle(fontSize: 10.5, color: on.withValues(alpha: 0.7)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: on.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(Ent.rPill),
                ),
                child: Text(
                  'Bientôt',
                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: on),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Le hub de la CAN arrive sur THIX : matchs, scores, analyses et communautés de supporters.',
            style: TextStyle(fontSize: 12, height: 1.4, color: on.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              context.push('/thix-info');
            },
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: on,
                borderRadius: BorderRadius.circular(Ent.rPill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.sports_soccer_rounded, size: 15, color: ink),
                  const SizedBox(width: 6),
                  Text(
                    "Suivre l'actualité",
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: ink),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// 8) VIDÉOS NORMALES THIDIA (16:9)
// ════════════════════════════════════════════════════════════════════════════
class MixThidiaVideosBand extends StatelessWidget {
  final List<ThidiaVideo> videos;
  final VoidCallback? onHide;
  const MixThidiaVideosBand({super.key, required this.videos, this.onHide});

  String _fmtViews(int v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M vues';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K vues';
    return '$v vues';
  }

  @override
  Widget build(BuildContext context) {
    if (videos.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              MixBandHeader(
                title: 'Thidia · À regarder',
                icon: Icons.play_circle_outline_rounded,
                color: _N.ink(context),
                onSeeAll: () => context.push('/thix-media'),
                seeAllLabel: 'Voir tout',
              ),
              Positioned(top: 2, right: 12, child: _HideX(onHide)),
            ],
          ),
          SizedBox(
            height: 196,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: videos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (c, i) {
                final v = videos[i];
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    c.push('/thix-media/video/${v.id}');
                  },
                  child: Container(
                    width: 268,
                    decoration: _deco(c),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 140,
                          width: double.infinity,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CachedNetworkImage(
                                imageUrl: v.thumbnailUrl,
                                fit: BoxFit.cover,
                                memCacheWidth: 560,
                                errorWidget: (_, __, ___) => Container(
                                  color: const Color(0xFF101012),
                                ),
                              ),
                              Container(color: Colors.black.withValues(alpha: 0.15)),
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.55),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.5),
                                      width: 1.4,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 8,
                                bottom: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.visibility_outlined, size: 11, color: Colors.white),
                                      const SizedBox(width: 4),
                                      Text(
                                        _fmtViews(v.viewCount),
                                        style: const TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                          child: Text(
                            v.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _N.ink(c),
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
