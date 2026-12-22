import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/nextwatch_repository.dart';
import '../models/models.dart';
import '../providers/mood_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/sheets.dart';
import '../widgets/state_views.dart';
import 'b_title_detail_screen.dart';

/// A 오늘의 한 편 — v2의 대표 화면.
/// 목록 대신 "한 편 + 추천 이유"를 먼저 보여 주고, 다른 후보는 최대 2편만 더(쟁점 1).
///
/// 기말: 상황(mood)은 MoodProvider가 들고 있다. E 시트에서 상황을 바꾸면 이 화면이
/// 새 Future로 다시 GET하고, 추천 카드는 AnimatedSwitcher로 부드럽게 바뀐다.
class TodayPickScreen extends StatefulWidget {
  const TodayPickScreen({super.key});

  @override
  State<TodayPickScreen> createState() => _TodayPickScreenState();
}

class _TodayPickScreenState extends State<TodayPickScreen> {
  String? _loadedMood;
  late Future<List<Pick>> _future;
  int _index = 0; // 몇 번째 후보인지 (0 · 1 · 2)

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mood = context.watch<MoodProvider>().mood;
    if (mood != _loadedMood) {
      _loadedMood = mood;
      _index = 0; // 상황이 바뀌면 1번 후보부터
      _future = context.read<NextwatchRepository>().picks(mood);
    }
  }

  void _retry() => setState(() { _future = context.read<NextwatchRepository>().picks(_loadedMood!); });

  Future<void> _chooseMood() async {
    final moodProvider = context.read<MoodProvider>();
    final picked = await showMoodSheet(context, moodProvider.mood);
    if (picked == null) return;
    moodProvider.select(picked); // → notifyListeners → didChangeDependencies → 새 GET
  }

  @override
  Widget build(BuildContext context) {
    final mood = context.watch<MoodProvider>();
    return FutureBuilder<List<Pick>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const LoadingView(message: '내 기록으로 오늘의 한 편을 고르는 중이에요…'); // P01
        }
        if (snap.hasError) {
          return ErrorView(message: snap.error.toString(), onRetry: _retry); // P09
        }
        final picks = snap.data!;
        if (picks.isEmpty) {
          return EmptyView(
            icon: Icons.movie_filter_outlined,
            title: '이 상황에 맞는 추천이 아직 없어요',
            message: '기본 추천으로 다시 골라 볼까요?',
            actionLabel: '기본 추천 보기',
            onAction: () => context.read<MoodProvider>().select('default'),
          );
        }
        final i = _index.clamp(0, picks.length - 1);
        final last = i + 1 >= picks.length;
        return _PickLayout(
          pick: picks[i],
          position: i + 1,
          total: picks.length,
          moodLabel: mood.label,
          weatherNote: mood.chosenByWeather ? mood.weather!.label : null,
          onChooseMood: _chooseMood,
          onNext: () => setState(() => _index = last ? 0 : i + 1),
          nextLabel: last ? '처음 후보로' : '다른 후보 보기',
        );
      },
    );
  }
}

class _PickLayout extends StatelessWidget {
  const _PickLayout({
    required this.pick,
    required this.position,
    required this.total,
    required this.moodLabel,
    required this.weatherNote,
    required this.onChooseMood,
    required this.onNext,
    required this.nextLabel,
  });
  final Pick pick;
  final int position;
  final int total;
  final String moodLabel;
  final String? weatherNote;
  final VoidCallback onChooseMood;
  final VoidCallback onNext;
  final String nextLabel;

  void _openDetail(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TitleDetailScreen(titleId: pick.title.id, pick: pick)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    // A-1 상황 칩 + A-2 후보 위치
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // 스크린 리더: "지금 상황 · 기본, 눌러서 상황 바꾸기"
            ActionChip(
              avatar: const Icon(Icons.tune_rounded, size: 18, color: NwColors.accent),
              // ▾: 누르면 고를 수 있다는 신호 (사용자 리뷰: 탭 수가 목표보다 많음)
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('지금 상황 · $moodLabel'),
                  const SizedBox(width: 2),
                  const Icon(Icons.expand_more_rounded, size: 18, color: NwColors.textSecondary),
                ],
              ),
              tooltip: '눌러서 상황 바꾸기',
              onPressed: onChooseMood,
              backgroundColor: NwColors.surfaceHigh,
              side: BorderSide.none,
            ),
            const Spacer(),
            Text('후보 $position / $total', style: text.bodyMedium), // P01
          ],
        ),
        if (weatherNote != null) ...[
          const SizedBox(height: 8),
          // A-8 날씨 한 줄 — 외부 API(Open-Meteo). 미리 고른 이유를 숨기지 않는다(다크패턴 없음).
          Row(
            children: [
              const Icon(Icons.umbrella_rounded, size: 18, color: NwColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text('$weatherNote엔 이런 작품 · 날씨로 골랐어요', style: text.bodyMedium),
              ),
              TextButton(onPressed: onChooseMood, child: const Text('바꾸기')),
            ],
          ),
        ],
      ],
    );

    // A-3 추천 카드 — 넓은 화면에서는 포스터를 키운다
    Widget buildCard(double posterWidth) => Semantics(
          button: true,
          label: '오늘 밤 추천 ${pick.title.title}, 내 취향 일치 ${pick.matchPercent}퍼센트. 눌러서 자세히 보기',
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _openDetail(context),
            child: Ink(
              decoration: BoxDecoration(color: NwColors.surface, borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PosterBox(item: pick.title, width: posterWidth),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('오늘 밤, 이 한 편', style: text.bodyMedium),
                        const SizedBox(height: 4),
                        Text(pick.title.title, style: text.headlineMedium),
                        const SizedBox(height: 6),
                        Text(pick.title.meta, style: text.bodyMedium),
                        const SizedBox(height: 12),
                        MatchBadge(percent: pick.matchPercent), // A-3a 취향 일치 // P02 · P10
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    // A-4 추천 이유 — 칩 3개 + 한 줄 설명 // P01 · P08
    final reasons = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('왜 이 작품이냐면', style: text.titleMedium),
        const SizedBox(height: 10),
        ReasonChips(reasons: pick.reasons),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.auto_awesome_rounded, size: 18, color: NwColors.accent),
            const SizedBox(width: 8),
            Expanded(child: Text(pick.aiComment, style: text.bodyLarge)),
          ],
        ),
      ],
    );

    // A-5 결정 버튼 · A-6 다른 후보 — 다크패턴 없음: 두 버튼을 같은 크기 · 같은 줄에 둔다.
    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                onPressed: () => showWhereToWatch(context, pick.title),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('이걸로 볼래요'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                onPressed: onNext, // P03
                icon: const Icon(Icons.skip_next_rounded),
                label: Text(nextLabel),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => _openDetail(context),
          child: const Text('자세히 보기'),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= Breakpoints.wide;
        // 카드 + 이유를 한 덩어리로 묶어 바꿀 때 함께 움직인다.
        final changing = wide
            ? Row(
                key: ValueKey(pick.id),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: buildCard(200)),
                  const SizedBox(width: 32),
                  Expanded(flex: 4, child: reasons),
                ],
              )
            : Column(
                key: ValueKey(pick.id),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [buildCard(112), const SizedBox(height: 20), reasons],
              );
        final animated = PickSwitcher(child: changing);

        if (wide) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Column(
                  children: [header, const SizedBox(height: 20), animated, const SizedBox(height: 28), actions],
                ),
              ),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [header, const SizedBox(height: 12), animated, const SizedBox(height: 24), actions],
        );
      },
    );
  }
}

/// 추천 카드 전환 애니메이션 (AI와 함께 만듦 — docs/prompt-log.md 참고).
///
/// 왜 움직이나: 상황을 바꾸거나 다른 후보를 누르면 "추천이 바뀌었다"는 것을 눈으로 알려 주려고.
/// 페이드 + 오른쪽에서 살짝 밀려 들어오기(24px). 기기에서 "동작 줄이기"가 켜져 있으면 움직이지 않는다.
class PickSwitcher extends StatelessWidget {
  const PickSwitcher({super.key, required this.child});
  final Widget child;

  static const duration = Duration(milliseconds: 320);

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
