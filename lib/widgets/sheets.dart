import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/nextwatch_repository.dart';
import '../models/models.dart';
import '../providers/history_provider.dart';
import '../theme.dart';
import 'common.dart';
import 'state_views.dart';

/// E 상황 고르기 시트 — showModalBottomSheet. 고른 상황 id를 돌려주고, A가 MoodProvider에 넣는다.
/// // P07 유연성 — 매번 필터를 조합하지 않고, 자주 쓰는 상황 4개를 한 번에 고른다.
Future<String?> showMoodSheet(BuildContext context, String currentMood) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    backgroundColor: NwColors.surface,
    builder: (context) => _MoodSheet(currentMood: currentMood),
  );
}

class _MoodSheet extends StatefulWidget {
  const _MoodSheet({required this.currentMood});
  final String currentMood;

  @override
  State<_MoodSheet> createState() => _MoodSheetState();
}

class _MoodSheetState extends State<_MoodSheet> {
  late final Future<List<Mood>> _future = context.read<NextwatchRepository>().moods(); // GET /moods

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: 380,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('지금 어떤 상황이에요?', style: Theme.of(context).textTheme.titleLarge), // E-1
            ),
            Expanded(
              child: FutureBuilder<List<Mood>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const LoadingView(message: '상황 목록을 불러오는 중이에요…');
                  }
                  if (snap.hasError) {
                    return ErrorView(
                      message: snap.error.toString(),
                      onRetry: () => Navigator.pop(context),
                    );
                  }
                  final moods = snap.data!;
                  return ListView(
                    children: [
                      for (final m in moods)
                        // E-2 상황 항목 · 현재 고른 상황에 체크 표시 // P01
                        // 고른 상황은 MoodProvider.select()로 A 오늘의 한 편에 전달된다.
                        ListTile(
                          leading: Icon(moodIcon(m.icon), color: NwColors.accent),
                          title: Text(m.label),
                          subtitle: Text(m.desc),
                          trailing: m.id == widget.currentMood
                              ? const Icon(Icons.check_circle_rounded, color: NwColors.accent)
                              : null,
                          onTap: () => Navigator.pop(context, m.id),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// F 한 줄 평가 시트 — 기말: Form + 입력 검증 + json-server POST 저장.
/// 별점 1~5개(필수) + 한 줄 평가 2~50자. 저장이 성공해야 시트가 닫힌다.
/// 사용자가 열 때만 나타난다 — 평가하라고 다시 조르지 않는다(다크패턴 없음 · 리뷰 #9).
Future<void> showRateSheet(BuildContext context, TitleItem item) async {
  final saved = await showModalBottomSheet<HistoryEntry>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true, // 키보드가 올라와도 입력칸이 가려지지 않게
    backgroundColor: NwColors.surface,
    builder: (context) => RateSheet(item: item),
  );
  if (saved == null || !context.mounted) return;
  final history = context.read<HistoryProvider>();
  // P01 피드백 — 무엇이 일어났는지 바로 알린다. "되돌리기"로 사용자 통제권 // P03
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text("'${item.title}' 평가를 저장했어요. 내 기록에서 볼 수 있어요."),
      action: SnackBarAction(
        label: '되돌리기',
        onPressed: () => history.undo(saved).catchError((_) {}),
      ),
    ),
  );
}

/// 입력 검증 규칙 — 테스트(test/validators_test.dart)에서도 그대로 쓴다.
class RateValidators {
  static const minLength = 2;
  static const maxLength = 50;

  static String? stars(int? value) =>
      (value == null || value < 1 || value > 5) ? '별점을 1개 이상 골라 주세요.' : null;

  static String? comment(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '한 줄 평가를 적어 주세요.';
    if (v.length < minLength) return '$minLength자 이상 적어 주세요.';
    if (v.length > maxLength) return '$maxLength자 이내로 적어 주세요.';
    return null;
  }
}

class RateSheet extends StatefulWidget {
  const RateSheet({super.key, required this.item});
  final TitleItem item;

  @override
  State<RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends State<RateSheet> {
  final _formKey = GlobalKey<FormState>();
  final _comment = TextEditingController();
  bool _saving = false;
  bool _submitted = false; // 한 번 저장을 눌렀으면 그다음부터는 고칠 때마다 다시 검사
  String? _error; // 서버 저장 실패 문구

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _save(int? stars) async {
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return; // 빈칸이면 칸 아래에 오류 문구
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      // async/await: POST /history 가 끝날 때까지 기다린다.
      final saved = await context.read<HistoryProvider>().add(
            title: widget.item,
            stars: stars!,
            comment: _comment.text,
          );
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '저장하지 못했어요. $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Form(
            key: _formKey,
            autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
            child: FormField<int>(
              validator: RateValidators.stars,
              builder: (starsField) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text("'${widget.item.title}' 어땠어요?", style: text.titleLarge), // F-1
                  const SizedBox(height: 4),
                  Text('별점과 한 줄을 남기면 내 기록과 취향 리포트에 바로 보여요.', style: text.bodyMedium),
                  const SizedBox(height: 16),
                  // F-2 별점 — 별 하나가 48px 이상 // P06
                  StarPicker(
                    value: starsField.value ?? 0,
                    onChanged: _saving ? null : starsField.didChange,
                  ),
                  if (starsField.hasError)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, left: 4),
                      child: Text(starsField.errorText!, style: const TextStyle(color: NwColors.error)),
                    ),
                  const SizedBox(height: 16),
                  // F-3 한 줄 평가 입력칸
                  TextFormField(
                    controller: _comment,
                    enabled: !_saving,
                    maxLength: RateValidators.maxLength,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: '한 줄 평가',
                      hintText: '예) 대사보다 여운이 길었어요',
                      helperText: '2~50자', // 사용자 리뷰 R3: 최소 글자 수를 미리 보이게
                      border: OutlineInputBorder(),
                    ),
                    validator: RateValidators.comment,
                    onFieldSubmitted: (_) => _save(starsField.value),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_error!, style: const TextStyle(color: NwColors.error)),
                    ),
                  const SizedBox(height: 8),
                  // F-4 저장 — 저장 중에는 한 번만 누르게 막고 진행을 보여 준다 // P01
                  FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                    onPressed: _saving ? null : () => _save(starsField.value),
                    icon: _saving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(_error == null ? Icons.check_rounded : Icons.refresh_rounded),
                    label: Text(_saving ? '저장하는 중…' : (_error == null ? '저장' : '다시 시도')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 별점 고르기 — 스크린 리더가 "별 3개" 처럼 읽는다.
class StarPicker extends StatelessWidget {
  const StarPicker({super.key, required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var n = 1; n <= 5; n++)
          IconButton(
            key: ValueKey('star-$n'),
            tooltip: '별 $n개', // 스크린 리더가 "별 3개"로 읽는다
            isSelected: n <= value,
            iconSize: 40,
            constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
            onPressed: onChanged == null ? null : () => onChanged!(n),
            icon: const Icon(Icons.star_outline_rounded, color: NwColors.accent),
            selectedIcon: const Icon(Icons.star_rounded, color: NwColors.accent),
          ),
      ],
    );
  }
}

/// G 어디서 볼까 다이얼로그 — "볼래요"를 누르면 구독 중인 서비스부터 보여 준다. // P06
void showWhereToWatch(BuildContext context, TitleItem item) {
  final sorted = [...item.ott]..sort((a, b) => (b.subscribed ? 1 : 0) - (a.subscribed ? 1 : 0));
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text("'${item.title}' 어디서 볼까요?"), // G-1
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final o in sorted)
            // G-2 서비스 행 — 구독 중이면 강조 // P06
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                o.subscribed ? Icons.play_circle_fill_rounded : Icons.shopping_bag_outlined,
                color: o.subscribed ? NwColors.accent : NwColors.textSecondary,
              ),
              title: Text(o.name),
              subtitle: Text(o.price),
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('닫기')),
        // G-3 다 보고 평가하기 → F 한 줄 평가 시트
        FilledButton(
          onPressed: () {
            Navigator.pop(dialogContext);
            showRateSheet(context, item);
          },
          child: const Text('다 봤어요 · 평가하기'),
        ),
      ],
    ),
  );
}
