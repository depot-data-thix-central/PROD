// ═══════════════════════════════════════════════════════════════════════════
// 📁 ROUTE : lib/presentation/afcon/pages/news/afcon_news_detail_page.dart
// ═══════════════════════════════════════════════════════════════════════════
// 📰 PAGE DÉTAIL ACTUALITÉ CAN 2027
// ─ Image hero + overlay dégradé
// ─ Corps HTML sanitizé (anti-XSS via AfconSanitizer)
// ─ Mode lecture : taille de police ajustable
// ─ Actions : like / bookmark / partage (presse-papiers)
// ─ Commentaires avec optimistic update + anti-spam
// ─ Liens contextuels vers équipes / matchs / articles similaires
// ─ Aucun codegen : Riverpod manuel + state immuable
// ═══════════════════════════════════════════════════════════════════════════

import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/afcon_models.dart';
import '../../providers/afcon_match_provider.dart';
import '../../providers/afcon_news_provider.dart';
import '../../widgets/team_flag_chip.dart';
import '../matches/match_detail_page.dart';
import '../teams/team_detail_page.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 🎨 PALETTE
// ═══════════════════════════════════════════════════════════════════════════

const Color _kDark = Color(0xFF0A0E21);
const Color _kCardBg = Color(0xFF1A1F3A);
const Color _kSurface = Color(0xFF232A4D);
const Color _kGold = Color(0xFFFFB800);
const Color _kGreen = Color(0xFF006233);
const Color _kRed = Color(0xFFE30613);
const Color _kBlue = Color(0xFF2E9BFF);
const Color _kViolet = Color(0xFF9333EA);

const List<double> _fontSizes = [14, 16, 18, 20, 22];

// ═══════════════════════════════════════════════════════════════════════════
// 📄 PAGE PRINCIPALE
// ═══════════════════════════════════════════════════════════════════════════

class AfconNewsDetailPage extends ConsumerStatefulWidget {
  final AfconNews news;

  const AfconNewsDetailPage({super.key, required this.news});

  @override
  ConsumerState<AfconNewsDetailPage> createState() =>
      _AfconNewsDetailPageState();
}

class _AfconNewsDetailPageState extends ConsumerState<AfconNewsDetailPage> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _commentController = TextEditingController();

  int _fontIndex = 1;
  bool _showAppBarTitle = false;
  bool _isSubmittingComment = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(afconNewsProvider.notifier).markAsRead(widget.news.id);
      ref.read(afconNewsProvider.notifier).loadComments(widget.news.id);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final shouldShow = _scrollController.offset > 250;
    if (shouldShow != _showAppBarTitle && mounted) {
      setState(() => _showAppBarTitle = shouldShow);
    }
  }

  String _formatDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'À l\'instant';
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays} j';
    return DateFormat('dd MMMM yyyy', 'fr_FR').format(date);
  }

  String _formatCount(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }

  Future<void> _shareArticle() async {
    final text = '🏆 CAN 2027\n\n${widget.news.sanitizedTitle}\n\n'
        'Lire sur l\'app Afcon';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🔗 Lien copié dans le presse-papiers'),
        backgroundColor: _kGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showFontSizeDialog() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _FontSizeSelector(
        currentIndex: _fontIndex,
        onSelected: (i) {
          setState(() => _fontIndex = i);
          Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _submitComment() async {
    if (_isSubmittingComment) return;
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSubmittingComment = true);
    final error = await ref
        .read(afconNewsProvider.notifier)
        .postComment(widget.news.id, text);
    if (!mounted) return;
    setState(() => _isSubmittingComment = false);

    if (error == null) {
      _commentController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Commentaire publié'),
          backgroundColor: _kGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: _kRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(afconNewsProvider);
    final news = state.byId(widget.news.id) ?? widget.news;
    final fontSize = _fontSizes[_fontIndex];

    return Scaffold(
      backgroundColor: _kDark,
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          _buildHeroAppBar(news),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    news.sanitizedTitle,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: fontSize + 6,
                      fontWeight: FontWeight.bold,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _MetaRow(
                    author: news.author,
                    date: _formatDate(news.publishedAt),
                    readingTime: news.readingTimeMinutes,
                    views: news.viewsCount,
                  ),
                  if (news.tags.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _TagsRow(tags: news.tags),
                  ],
                  const SizedBox(height: 20),
                  const Divider(color: Color(0x14FFFFFF)),
                  const SizedBox(height: 20),
                  _ArticleBody(html: news.sanitizedBody, fontSize: fontSize),
                  const SizedBox(height: 32),
                  _ActionButtons(
                    isLiked: state.isLiked(news.id),
                    isBookmarked: state.isBookmarked(news.id),
                    likeCount: state.likesOf(news),
                    onLike: () => ref
                        .read(afconNewsProvider.notifier)
                        .toggleLike(news.id),
                    onBookmark: () => ref
                        .read(afconNewsProvider.notifier)
                        .toggleBookmark(news.id),
                    onShare: _shareArticle,
                  ),
                  const SizedBox(height: 32),
                  _RelatedTeamsSection(
                    teamIds: news.relatedTeamIds,
                    state: ref.watch(afconNotifierProvider),
                  ),
                  _RelatedMatchesSection(
                    matchIds: news.relatedMatchIds,
                    state: ref.watch(afconNotifierProvider),
                  ),
                  const SizedBox(height: 24),
                  const _SectionTitle(title: 'Articles similaires'),
                  const SizedBox(height: 12),
                  _SimilarArticles(news: news),
                  const SizedBox(height: 32),
                  const _SectionTitle(title: 'Commentaires'),
                  const SizedBox(height: 12),
                  _CommentComposer(
                    controller: _commentController,
                    isSubmitting: _isSubmittingComment,
                    onSubmit: _submitComment,
                  ),
                  const SizedBox(height: 16),
                  _CommentsList(
                    comments: state.commentsOf(news.id),
                    isLoading: state.isLoadingComments(news.id),
                    onLike: (c) => ref
                        .read(afconNewsProvider.notifier)
                        .likeComment(news.id, c.id),
                    onDelete: (c) => ref
                        .read(afconNewsProvider.notifier)
                        .deleteComment(news.id, c.id),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroAppBar(AfconNews news) {
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      backgroundColor: _kDark,
      leading: _CircleButton(
        icon: Icons.arrow_back,
        onTap: () => Navigator.of(context).maybePop(),
      ),
      actions: [
        _CircleButton(icon: Icons.text_fields, onTap: _showFontSizeDialog),
        const SizedBox(width: 8),
        _CircleButton(icon: Icons.share, onTap: _shareArticle),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        title: AnimatedOpacity(
          opacity: _showAppBarTitle ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          child: Text(
            news.sanitizedTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: news.imageUrl ?? '',
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: _kSurface),
              errorWidget: (_, __, ___) => Container(
                color: _kSurface,
                child: const Icon(
                  Icons.newspaper,
                  color: Colors.white24,
                  size: 64,
                ),
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0xB80A0E21),
                    Color(0xF50A0E21),
                  ],
                  stops: [0.25, 0.68, 1.0],
                ),
              ),
            ),
            if (news.isBreakingNews)
              Positioned(
                top: 60,
                left: 16,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _kRed,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.flash_on, color: Colors.white, size: 12),
                      SizedBox(width: 4),
                      Text(
                        'FLASH INFO',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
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
}

// ═══════════════════════════════════════════════════════════════════════════
// 🧩 WIDGETS
// ═══════════════════════════════════════════════════════════════════════════

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black45,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String? author;
  final String date;
  final int readingTime;
  final int views;

  const _MetaRow({
    required this.author,
    required this.date,
    required this.readingTime,
    required this.views,
  });

  String _formatViews(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [_kGreen, _kGold]),
          ),
          child: const Center(
            child: Icon(Icons.person, color: Colors.white, size: 18),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                author ?? 'Rédaction CAN 2027',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                date,
                style: const TextStyle(color: Colors.white54, fontSize: 11),
              ),
            ],
          ),
        ),
        const Icon(Icons.menu_book, color: _kGold, size: 14),
        const SizedBox(width: 4),
        Text('$readingTime min',
            style: const TextStyle(color: Colors.white54, fontSize: 11)),
        const SizedBox(width: 12),
        const Icon(Icons.visibility, color: Colors.white38, size: 14),
        const SizedBox(width: 4),
        Text(_formatViews(views),
            style: const TextStyle(color: Colors.white38, fontSize: 11)),
      ],
    );
  }
}

class _TagsRow extends StatelessWidget {
  final List<String> tags;
  const _TagsRow({required this.tags});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tags.take(6).map((tag) {
        final clean = AfconSanitizer.sanitizeText(tag);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _kGold.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kGold.withOpacity(0.3)),
          ),
          child: Text(
            '#$clean',
            style: const TextStyle(
              color: _kGold,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Affiche le HTML sanitizé en widgets Flutter.
/// NOTE : production idéale = `flutter_widget_from_html_core`.
/// Ici on parse les paragraphes pour zéro dépendance additionnelle.
class _ArticleBody extends StatelessWidget {
  final String html;
  final double fontSize;

  const _ArticleBody({required this.html, required this.fontSize});

  List<String> _extractParagraphs(String source) {
    final stripped = source
        .replaceAll('<p>', '')
        .replaceAll('</p>', '\n\n')
        .replaceAll('<h3>', '\n\n▸ ')
        .replaceAll('</h3>', '\n')
        .replaceAll('<blockquote>', '\n\n« ')
        .replaceAll('</blockquote>', ' »\n\n')
        .replaceAll('<ul>', '\n')
        .replaceAll('</ul>', '\n')
        .replaceAll('<ol>', '\n')
        .replaceAll('</ol>', '\n')
        .replaceAll('<li>', '• ')
        .replaceAll('</li>', '\n')
        .replaceAll('<strong>', '')
        .replaceAll('</strong>', '')
        .replaceAll('<em>', '')
        .replaceAll('</em>', '')
        .replaceAll('<br>', '\n')
        .replaceAll('<br/>', '\n')
        .replaceAll('<br />', '\n');
    final clean = AfconSanitizer.sanitizeText(stripped, maxLength: 20000);
    return clean
        .split('\n\n')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final paragraphs = _extractParagraphs(html);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: paragraphs.map((p) {
        final isQuote = p.startsWith('«');
        final isHighlight = p.startsWith('▸');
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Container(
            padding: isQuote
                ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
                : null,
            decoration: isQuote
                ? BoxDecoration(
                    color: _kGold.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _kGold.withOpacity(0.2)),
                  )
                : null,
            child: Text(
              isHighlight ? p.substring(2).trim() : p,
              style: TextStyle(
                color: isQuote
                    ? _kGold
                    : isHighlight
                        ? Colors.white
                        : Colors.white.withOpacity(0.85),
                fontSize: isHighlight ? fontSize + 1 : fontSize,
                fontWeight: isHighlight ? FontWeight.bold : FontWeight.normal,
                fontStyle: isQuote ? FontStyle.italic : FontStyle.normal,
                height: 1.7,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final bool isLiked;
  final bool isBookmarked;
  final int likeCount;
  final VoidCallback onLike;
  final VoidCallback onBookmark;
  final VoidCallback onShare;

  const _ActionButtons({
    required this.isLiked,
    required this.isBookmarked,
    required this.likeCount,
    required this.onLike,
    required this.onBookmark,
    required this.onShare,
  });

  String _fmt(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x14FFFFFF)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _ActionBtn(
            icon: isLiked ? Icons.favorite : Icons.favorite_border,
            label: _fmt(likeCount),
            color: isLiked ? _kRed : Colors.white54,
            onTap: onLike,
          ),
          _ActionBtn(
            icon: Icons.chat_bubble_outline,
            label: 'Commenter',
            color: Colors.white54,
            onTap: () {
              // Scroll vers les commentaires
            },
          ),
          _ActionBtn(
            icon: isBookmarked ? Icons.bookmark : Icons.bookmark_border,
            label: isBookmarked ? 'Sauvé' : 'Sauver',
            color: isBookmarked ? _kGold : Colors.white54,
            onTap: onBookmark,
          ),
          _ActionBtn(
            icon: Icons.share,
            label: 'Partager',
            color: Colors.white54,
            onTap: onShare,
          ),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                )),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 4, height: 20, color: _kGold),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _RelatedTeamsSection extends StatelessWidget {
  final List<String> teamIds;
  final AfconState state;

  const _RelatedTeamsSection({
    required this.teamIds,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final teams =
        teamIds.map((id) => state.teamById(id)).whereType<AfconTeam>().toList();
    if (teams.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(title: 'Équipes mentionnées'),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: teams.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final team = teams[i];
                return InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TeamDetailPage(teamId: team.id),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 140,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _kCardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0x14FFFFFF)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TeamFlagChip.small(team: team),
                        const SizedBox(height: 6),
                        Text(
                          team.shortName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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

class _RelatedMatchesSection extends StatelessWidget {
  final List<String> matchIds;
  final AfconState state;

  const _RelatedMatchesSection({
    required this.matchIds,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final matches = matchIds
        .map((id) => state.matchById(id))
        .whereType<AfconMatch>()
        .toList();
    if (matches.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(title: 'Matchs en rapport'),
          const SizedBox(height: 12),
          ...matches.map((match) {
            final home = state.teamById(match.homeTeamId);
            final away = state.teamById(match.awayTeamId);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MatchDetailPage(matchId: match.id),
                  ),
                ),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _kCardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0x14FFFFFF)),
                  ),
                  child: Row(
                    children: [
                      Text(home?.country.flagEmoji ?? '🏳️',
                          style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          home?.shortName ?? 'TBD',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        match.status == MatchStatus.upcoming
                            ? 'vs'
                            : match.displayScore,
                        style: const TextStyle(
                          color: _kGold,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          away?.shortName ?? 'TBD',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13),
                          textAlign: TextAlign.end,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(away?.country.flagEmoji ?? '🏳️',
                          style: const TextStyle(fontSize: 18)),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _SimilarArticles extends ConsumerWidget {
  final AfconNews news;
  const _SimilarArticles({required this.news});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(afconNewsProvider);
    final similar = state.relatedTo(news, limit: 4);
    if (similar.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Text(
          'Pas d\'articles similaires pour le moment',
          style: TextStyle(color: Colors.white38, fontSize: 12),
        ),
      );
    }
    return Column(
      children: similar
          .map((a) => _SimilarTile(
                news: a,
                onTap: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => AfconNewsDetailPage(news: a),
                    ),
                  );
                },
              ))
          .toList(),
    );
  }
}

class _SimilarTile extends StatelessWidget {
  final AfconNews news;
  final VoidCallback onTap;

  const _SimilarTile({required this.news, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _kCardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x14FFFFFF)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(
                  imageUrl: news.imageUrl ?? '',
                  width: 70,
                  height: 70,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    width: 70,
                    height: 70,
                    color: _kSurface,
                    child: const Icon(Icons.article, color: Colors.white24),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    width: 70,
                    height: 70,
                    color: _kSurface,
                    child: const Icon(Icons.article, color: Colors.white24),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      news.sanitizedTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${news.readingTimeMinutes} min de lecture',
                      style:
                          const TextStyle(color: Colors.white54, fontSize: 10),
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
}

class _CommentComposer extends StatelessWidget {
  final TextEditingController controller;
  final bool isSubmitting;
  final VoidCallback onSubmit;

  const _CommentComposer({
    required this.controller,
    required this.isSubmitting,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x14FFFFFF)),
      ),
      child: Column(
        children: [
          TextField(
            controller: controller,
            maxLines: 3,
            maxLength: 500,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Votre commentaire…',
              hintStyle: const TextStyle(color: Colors.white38),
              counterStyle: const TextStyle(color: Colors.white24, fontSize: 10),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              height: 36,
              child: ElevatedButton.icon(
                onPressed: isSubmitting ? null : onSubmit,
                icon: isSubmitting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black,
                        ),
                      )
                    : const Icon(Icons.send, size: 14),
                label: Text(isSubmitting ? 'Envoi…' : 'Publier'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kGold,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentsList extends StatelessWidget {
  final List<AfconNewsComment> comments;
  final bool isLoading;
  final ValueChanged<AfconNewsComment> onLike;
  final ValueChanged<AfconNewsComment> onDelete;

  const _CommentsList({
    required this.comments,
    required this.isLoading,
    required this.onLike,
    required this.onDelete,
  });

  String _formatDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'À l\'instant';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min';
    if (diff.inHours < 24) return '${diff.inHours} h';
    if (diff.inDays < 7) return '${diff.inDays} j';
    return DateFormat('dd MMM', 'fr_FR').format(date);
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading && comments.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(
          child: CircularProgressIndicator(color: _kGold),
        ),
      );
    }
    if (comments.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _kCardBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Column(
            children: [
              Icon(Icons.forum_outlined, size: 40, color: Colors.white24),
              SizedBox(height: 10),
              Text(
                'Aucun commentaire pour le moment.\nSoyez le premier à réagir !',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      children: comments.map((c) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _kCardBg,
            borderRadius: BorderRadius.circular(12),
            border: c.isPending
                ? Border.all(color: _kGold.withOpacity(0.3))
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _kGreen.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        c.initials,
                        style: const TextStyle(
                          color: _kGreen,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              c.authorName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (c.isPending) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: _kGold.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'ENVOI…',
                                  style: TextStyle(
                                    color: _kGold,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                            if (c.isLocalOnly) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: _kRed.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'LOCAL',
                                  style: TextStyle(
                                    color: _kRed,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          _formatDate(c.createdAt),
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  if (c.isMine)
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          size: 18, color: Colors.white38),
                      onPressed: () => onDelete(c),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                c.body,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  InkWell(
                    onTap: () => onLike(c),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.thumb_up_outlined,
                              size: 14, color: Colors.white38),
                          const SizedBox(width: 4),
                          Text(
                            '${c.likes}',
                            style: const TextStyle(
                                color: Colors.white38, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _FontSizeSelector extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelected;

  const _FontSizeSelector({
    required this.currentIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: _kDark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Taille du texte',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(_fontSizes.length, (i) {
                final isSelected = i == currentIndex;
                return InkWell(
                  onTap: () => onSelected(i),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: isSelected ? _kGold : const Color(0x14FFFFFF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? _kGold : Colors.white24,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'A',
                        style: TextStyle(
                          color: isSelected ? Colors.black : Colors.white,
                          fontSize: 12 + (i * 4),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
