import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/nextwatch_repository.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/state_views.dart';
import '../providers/history_provider.dart';
import 'b_title_detail_screen.dart';

/// C 내 기록 — 안쪽 TabBar(봤어요 · 보고 싶어요).
/// 기말: "봤어요" 목록은 HistoryProvider가 들고 있어서, F에서 평가를 저장하면 바로 맨 위에 나타난다.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // 바깥(주 메뉴) 탭 컨트롤러 — 빈 상태 버튼이 "오늘의 한 편" 탭으로 보낼 때 쓴다.
    final root = DefaultTabController.maybeOf(context);
    void goToday() => root?.animateTo(0);
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          // C-1 기록 탭
          const TabBar(
            indicatorColor: NwColors.accent,
            labelColor: NwColors.textPrimary,
            unselectedLabelColor: NwColors.textSecondary,
            tabs: [Tab(text: '봤어요'), Tab(text: '보고 싶어요')],
          ),
          Expanded(
            child: TabBarView(children: [_WatchedList(onGoToday: goToday), _Watchlist(onGoToday: goToday)]),
          ),
        ],
      ),
    );
  }
}

class _WatchedList extends StatefulWidget {
  const _WatchedList({required this.onGoToday});
  final VoidCallback onGoToday;

  @override
  State<_WatchedList> createState() => _WatchedListState();
}

class _WatchedListState extends State<_WatchedList> {
  // FutureBuilder는 "처음 불러오기"의 로딩 · 오류만 맡고, 목록은 Provider에서 읽는다.
  late Future<void> _future = context.read<HistoryProvider>().ensureLoaded();

  @override
  Widget build(BuildContext context) {
    final history = context.watch<HistoryProvider>();
    return FutureBuilder<void>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done && !history.loaded) {
          return const LoadingView(message: '내 기록을 불러오는 중이에요…');
        }
        if (snap.hasError && !history.loaded) {
          return ErrorView(
            message: snap.error.toString(),
            onRetry: () => setState(() { _future = history.reload(); }),
          );
        }
        final items = history.entries;
        if (items.isEmpty) {
          return EmptyView(
            icon: Icons.history_rounded,
            title: '아직 기록이 없어요',
            message: '본 작품에 한 줄 평가를 남기면 추천이 정확해져요.',
            actionLabel: '오늘의 한 편 보러 가기',
            onAction: widget.onGoToday,
          );
        }
        return LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth >= 1200 ? 3 : (c.maxWidth >= Breakpoints.wide ? 2 : 1);
            final good = history.goodCount;
            return CustomScrollView(
              slivers: [
                // C-3 기록 요약 (표시만, 계산 로직 아님: 받은 목록의 개수)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      '최근 ${items.length}편 · 좋았어요 $good편',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
                // C-2 기록 카드 목록 — 넓은 화면은 2~3열 그리드
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisExtent: 128,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: items.length,
                    // key: 새 기록이 맨 위에 들어올 때 카드가 섞이지 않게
                    itemBuilder: (context, i) => _HistoryCard(key: ValueKey(items[i].id), entry: items[i]),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({super.key, required this.entry});
  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TitleDetailScreen(titleId: entry.title.id)),
      ),
      child: Ink(
        decoration: BoxDecoration(color: NwColors.surface, borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            PosterBox(item: entry.title, width: 60, radius: 8),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.title.title, style: text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text('${entry.watchedAt} · ${entry.title.type}', style: text.bodyMedium),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      RatingBadge(rating: entry.rating), // C-2a 한 줄 평가 // P06
                      if (entry.stars != null) ...[
                        const SizedBox(width: 8),
                        Text('★' * entry.stars!, style: const TextStyle(color: NwColors.accent)),
                      ],
                    ],
                  ),
                  if (entry.comment != null) ...[
                    const SizedBox(height: 4),
                    Text('“${entry.comment}”', style: text.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Watchlist extends StatefulWidget {
  const _Watchlist({required this.onGoToday});
  final VoidCallback onGoToday;

  @override
  State<_Watchlist> createState() => _WatchlistState();
}

class _WatchlistState extends State<_Watchlist> {
  late Future<List<TitleItem>> _future = _fetch();

  Future<List<TitleItem>> _fetch() => context.read<NextwatchRepository>().watchlist();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<TitleItem>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const LoadingView(message: '보고 싶은 작품을 불러오는 중이에요…');
        }
        if (snap.hasError) {
          return ErrorView(
            message: snap.error.toString(),
            onRetry: () => setState(() { _future = _fetch(); }),
          );
        }
        final items = snap.data!;
        if (items.isEmpty) {
          // C-4 빈 상태 안내 // P10
          return EmptyView(
            icon: Icons.bookmark_add_outlined,
            title: '아직 보고 싶은 작품이 없어요',
            message: '고르기 어렵다면, 오늘의 한 편부터 시작해 보세요.',
            actionLabel: '오늘의 한 편 보러 가기',
            onAction: widget.onGoToday,
          );
        }
        return ListView(
          children: [
            for (final t in items) ListTile(title: Text(t.title), subtitle: Text(t.meta)),
          ],
        );
      },
    );
  }
}
