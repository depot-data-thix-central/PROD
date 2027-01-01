// lib/presentation/network/widgets/mix/mix_opportunity_bands.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../models/hub_opportunity.dart';
import '../../../providers/hub_opportunities_provider.dart';
import '../../ent_kit.dart';

// ═══════════════════════════════════════════════════════════════════════════
// HERO BAND - Grande carte avec image (1ère position)
// ═══════════════════════════════════════════════════════════════════════════
class MixOpportunitiesHeroBand extends ConsumerWidget {
  final String? country;
  final String? sector;

  const MixOpportunitiesHeroBand({super.key, this.country, this.sector});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opportunities = ref.watch(hubOpportunitiesProvider((
      country: country,
      sector: sector,
      limit: 1,
    )));

    return opportunities.when(
      data: (data) {
        if (data.isEmpty) return const SizedBox.shrink();
        final opp = data.first;
        return _HeroCard(opportunity: opp);
      },
      loading: () => _HeroSkeleton(),
      error: (e, _) => const SizedBox.shrink(),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final HubOpportunity opportunity;

  const _HeroCard({required this.opportunity});

  @override
  Widget build(BuildContext context) {
    final isDark = Ent.dark(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: GestureDetector(
        onTap: () => _openUrl(opportunity.url),
        child: Container(
          decoration: BoxDecoration(
            color: Ent.card(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Ent.hairline(context)),
            boxShadow: Ent.shadow(isDark ? Colors.black : const Color(0xFF0A0A0B), a: 0.08, blur: 16, y: 4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header avec badge type
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: opportunity.typeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(Ent.rPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(opportunity.typeIcon, size: 14, color: opportunity.typeColor),
                          const SizedBox(width: 6),
                          Text(
                            opportunity.typeLabel,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: opportunity.typeColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (opportunity.isUrgent)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _Ui.live.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(Ent.rPill),
                        ),
                        child: Text(
                          'Urgent',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: _Ui.live,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Contenu principal
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      opportunity.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Ent.text(context),
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      opportunity.organization,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Ent.grey(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      opportunity.description,
                      style: TextStyle(
                        fontSize: 13,
                        color: Ent.text(context),
                        height: 1.5,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 16),
                    // Métadonnées
                    Row(
                      children: [
                        if (opportunity.amountLabel != null) ...[
                          Icon(Icons.attach_money, size: 16, color: Ent.grey(context)),
                          const SizedBox(width: 4),
                          Text(
                            opportunity.amountLabel!,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Ent.text(context),
                            ),
                          ),
                          const SizedBox(width: 16),
                        ],
                        Icon(Icons.calendar_today, size: 16, color: Ent.grey(context)),
                        const SizedBox(width: 4),
                        Text(
                          opportunity.deadlineLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: opportunity.isUrgent ? _Ui.live : Ent.grey(context),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Bouton d'action
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: Ent.hairline(context))),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Voir les détails',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Ent.text(context),
                      ),
                    ),
                    Icon(Icons.arrow_forward, size: 20, color: Ent.text(context)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _HeroSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        height: 280,
        decoration: BoxDecoration(
          color: Ent.card(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Ent.hairline(context)),
        ),
        child: Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: Ent.text(context)),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// STRIP BAND - Bandeau horizontal de cartes compactes
// ═══════════════════════════════════════════════════════════════════════════
class MixOpportunitiesStripBand extends ConsumerWidget {
  final String? country;
  final String? sector;
  final int limit;

  const MixOpportunitiesStripBand({
    super.key,
    this.country,
    this.sector,
    this.limit = 5,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opportunities = ref.watch(hubOpportunitiesProvider((
      country: country,
      sector: sector,
      limit: limit,
    )));

    return opportunities.when(
      data: (data) {
        if (data.isEmpty) return const SizedBox.shrink();
        return _StripContent(opportunities: data);
      },
      loading: () => _StripSkeleton(),
      error: (e, _) => const SizedBox.shrink(),
    );
  }
}

class _StripContent extends StatelessWidget {
  final List<HubOpportunity> opportunities;

  const _StripContent({required this.opportunities});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            'Opportunités récentes',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Ent.text(context),
            ),
          ),
        ),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: opportunities.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => _StripCard(opportunity: opportunities[i]),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _StripCard extends StatelessWidget {
  final HubOpportunity opportunity;

  const _StripCard({required this.opportunity});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openUrl(opportunity.url),
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Ent.card(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Ent.hairline(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Type badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: opportunity.typeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(Ent.rPill),
              ),
              child: Text(
                opportunity.typeLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: opportunity.typeColor,
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Titre
            Text(
              opportunity.title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Ent.text(context),
                height: 1.3,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            // Organisation
            Text(
              opportunity.organization,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Ent.grey(context),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            // Amount + deadline
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (opportunity.amountLabel != null)
                  Text(
                    opportunity.amountLabel!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Ent.text(context),
                    ),
                  ),
                Text(
                  opportunity.deadlineLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: opportunity.isUrgent ? _Ui.live : Ent.grey(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _StripSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Container(
            width: 200,
            height: 20,
            decoration: BoxDecoration(
              color: Ent.soft(context),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => Container(
              width: 280,
              decoration: BoxDecoration(
                color: Ent.card(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Ent.hairline(context)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// GRID BAND - Grille 2x2 de cartes moyennes
// ═══════════════════════════════════════════════════════════════════════════
class MixOpportunitiesGridBand extends ConsumerWidget {
  final String? country;
  final String? sector;

  const MixOpportunitiesGridBand({super.key, this.country, this.sector});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opportunities = ref.watch(hubOpportunitiesProvider((
      country: country,
      sector: sector,
      limit: 4,
    )));

    return opportunities.when(
      data: (data) {
        if (data.isEmpty) return const SizedBox.shrink();
        return _GridContent(opportunities: data);
      },
      loading: () => _GridSkeleton(),
      error: (e, _) => const SizedBox.shrink(),
    );
  }
}

class _GridContent extends StatelessWidget {
  final List<HubOpportunity> opportunities;

  const _GridContent({required this.opportunities});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.85,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: opportunities.length,
        itemBuilder: (context, i) => _GridCard(opportunity: opportunities[i]),
      ),
    );
  }
}

class _GridCard extends StatelessWidget {
  final HubOpportunity opportunity;

  const _GridCard({required this.opportunity});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openUrl(opportunity.url),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Ent.card(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Ent.hairline(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon + type
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: opportunity.typeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(opportunity.typeIcon, size: 24, color: opportunity.typeColor),
            ),
            const SizedBox(height: 12),
            // Titre
            Text(
              opportunity.title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Ent.text(context),
                height: 1.3,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            // Organisation
            Text(
              opportunity.organization,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Ent.grey(context),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            // Amount
            if (opportunity.amountLabel != null)
              Text(
                opportunity.amountLabel!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Ent.text(context),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _GridSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.85,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: 4,
        itemBuilder: (context, i) => Container(
          decoration: BoxDecoration(
            color: Ent.card(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Ent.hairline(context)),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Palette neutre (copiée de network_pro_home.dart)
// ═══════════════════════════════════════════════════════════════════════════
class _Ui {
  static const Color live = Color(0xFFE5484D);
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
}
