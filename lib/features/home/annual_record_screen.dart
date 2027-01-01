import "package:flutter/material.dart";

import "../../design_system/design_system.dart";
import "../../design_system/tokens/app_panel_colors.dart";
import "../moderation/care_notice.dart";
import "../moderation/public_record_moderation.dart";
import "../question/quarterly_questions.dart";
import "../question/question_history.dart";
import "../question/today_question_store.dart";
import "../report/annual_comparison_service.dart";
import "checkin_stickers.dart";
import "daily_checkin_store.dart";
import "my_records_visibility.dart";
import "record_journal_model.dart";
import "record_panel.dart";
import "report_cards.dart";
import "share_image.dart";

/// 한 해에 쓴 글 하나.
class AnnualRecordEntry {
  const AnnualRecordEntry({
    required this.date,
    required this.answer,
    this.question = "",
  });

  final DateTime date;
  final String answer;
  final String question;

  int get year => date.year;
}

/// 같은 질문에 해마다 쓴 글. 오래된 해부터.
List<AnnualRecordEntry> buildAnnualRecordEntries({
  required Iterable<TodayQuestionRecord> records,
  required String question,
  required DateTime baseDate,
}) {
  return sameQuestionRecordsByYear(
        records: records,
        question: question,
        baseDate: baseDate,
      )
      .map(
        (TodayQuestionRecord record) => AnnualRecordEntry(
          date: myRecordsDisplayDate(record),
          answer: record.answer,
          question: normalizedQuestionText(record.questionText),
        ),
      )
      .toList(growable: false);
}

Future<void> openAnnualRecord(
  BuildContext context, {
  required String question,
  required List<AnnualRecordEntry> entries,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => AnnualRecordScreen(question: question, entries: entries),
    ),
  );
}

/// 같은 질문에 해마다 쓴 글을 나란히 보여준다.
class AnnualRecordScreen extends StatefulWidget {
  const AnnualRecordScreen({
    super.key,
    required this.question,
    required this.entries,
  });

  final String question;
  final List<AnnualRecordEntry> entries;

  @override
  State<AnnualRecordScreen> createState() => _AnnualRecordScreenState();
}

class _AnnualRecordScreenState extends State<AnnualRecordScreen> {
  final GlobalKey _captureKey = GlobalKey();
  Map<String, int> _moodByDateKey = const <String, int>{};
  bool _isSaving = false;
  AnnualComparison? _comparison;

  @override
  void initState() {
    super.initState();
    _loadMoods();
  }

  Future<void> _loadComparison() async {
    final AnnualComparison? comparison = await AnnualComparisonService().load(
      question: normalizedQuestionText(widget.question),
      entries: widget.entries
          .map((AnnualRecordEntry entry) {
            final int? mood = _moodOf(entry);
            return (
              year: entry.year,
              answer: entry.answer,
              moodScore: mood == null ? null : 5 - mood,
            );
          })
          .toList(growable: false),
    );
    if (!mounted || comparison == null) {
      return;
    }
    setState(() {
      _comparison = comparison;
    });
  }

  String? _wordOf(AnnualRecordEntry entry) =>
      _comparison?.wordByYear[entry.year];

  Future<void> _loadMoods() async {
    final Map<String, int> moods = await DailyCheckinStore.instance
        .loadMoodIndexes();
    if (!mounted) {
      return;
    }
    setState(() {
      _moodByDateKey = moods;
    });
    await _loadComparison();
  }

  int? _moodOf(AnnualRecordEntry entry) =>
      _moodByDateKey[journalDateKey(entry.date)];

  String get _caption {
    final int first = widget.entries.first.year;
    final int last = widget.entries.last.year;
    return first == last ? "$first년에 쓴 글" : "$first년부터 $last년까지";
  }

  String get _headline {
    final String headline = _comparison?.headline ?? "";
    if (headline.isNotEmpty) {
      return headline;
    }
    const List<String> counts = <String>["한", "두", "세", "네", "다섯", "여섯"];
    final int length = widget.entries.length;
    final String count = length <= counts.length
        ? counts[length - 1]
        : "$length";
    return "같은 질문에\n$count 번 답했어요";
  }

  Future<void> _saveImage(BuildContext buttonContext) async {
    if (_isSaving) {
      return;
    }
    setState(() {
      _isSaving = true;
    });
    final bool saved = await shareBoundaryAsImage(
      boundaryKey: _captureKey,
      buttonContext: buttonContext,
      fileName: "daily_question_annual.png",
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _isSaving = false;
    });
    if (!saved) {
      showImageSaveError(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Scaffold(
      backgroundColor: brand.bg,
      body: widget.entries.isEmpty
          ? const SizedBox.shrink()
          : SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.s40,
              ),
              child: Column(
                children: <Widget>[
                  RecordPanel(
                    title: "연간 기록",
                    onBack: () => Navigator.of(context).maybePop(),
                    child: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.s8),
                      child: RecordPanelHeadline(
                        caption: _caption,
                        headline: _headline,
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    key: _captureKey,
                    child: ColoredBox(
                      color: brand.bg,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
                        child: _buildBody(),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Builder(
                      builder: (BuildContext buttonContext) => SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: OutlinedButton(
                          onPressed: _isSaving
                              ? null
                              : () => _saveImage(buttonContext),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppNeutralColors.white,
                            side: const BorderSide(color: Color(0xFFE6E8EA)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            "이미지로 저장하기",
                            style: AppTypography.bodyMediumSemiBold.copyWith(
                              color: AppNeutralColors.grey900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildBody() {
    final List<AnnualRecordEntry> entries = widget.entries;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          normalizedQuestionText(widget.question),
          style: AppTypography.headingXSmall.copyWith(
            color: AppNeutralColors.grey900,
            height: 1.5,
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        if (entries.length <= 2) ...<Widget>[
          for (int i = 0; i < entries.length; i++) ...<Widget>[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.s12),
                child: Icon(
                  Icons.keyboard_arrow_down,
                  size: 24,
                  color: AppNeutralColors.grey600,
                ),
              ),
            _YearCard(
              entry: entries[i],
              moodIndex: _moodOf(entries[i]),
              latestYear: DateTime.now().year,
              question: normalizedQuestionText(widget.question),
              highlightedWord: _wordOf(entries[i]),
            ),
          ],
          ..._buildComparison(),
        ] else ...<Widget>[
          if (entries.any(
            (AnnualRecordEntry e) => _moodOf(e) != null || _wordOf(e) != null,
          ))
            _MoodOverview(
              entries: entries,
              moodOf: _moodOf,
              wordOf: _wordOf,
              summary: _comparison?.summary ?? "",
            ),
          if (_comparison?.isHeavy ?? false) ..._buildComparison(),
          const SizedBox(height: AppSpacing.s32),
          Text(
            "그때의 나, 지금의 나",
            style: AppTypography.headingSmall.copyWith(
              color: AppNeutralColors.grey900,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          for (int i = 0; i < entries.length; i++)
            _TimelineRow(
              entry: entries[i],
              isLast: i == entries.length - 1,
              highlightedWord: _wordOf(entries[i]),
            ),
        ],
      ],
    );
  }

  /// 달라진 점과 그대로인 점. 마음이 무거운 해에는 비교하지 않고 말을 건넨다.
  List<Widget> _buildComparison() {
    final AnnualComparison? comparison = _comparison;
    if (comparison == null) {
      return const <Widget>[];
    }
    final List<(String emoji, String label, String text)> rows =
        <(String, String, String)>[
          if (comparison.isHeavy) ...<(String, String, String)>[
            ("🌧️", "올해의 나에게", comparison.toNow),
            ("💌", "지난날의 내가 남긴 말", comparison.fromPast),
          ] else ...<(String, String, String)>[
            ("🌱", "달라진 점", comparison.changed),
            ("🌳", "그대로인 점", comparison.same),
          ],
        ].where(((String, String, String) row) => row.$3.isNotEmpty).toList();
    if (rows.isEmpty) {
      return const <Widget>[];
    }
    final AnnualRecordEntry latest = widget.entries.last;
    return <Widget>[
      const SizedBox(height: AppSpacing.s32),
      ReportSectionTitle(
        title: comparison.isHeavy ? "글을 읽고 드리는 말" : "두 글을 나란히 읽어봤어요",
      ),
      const SizedBox(height: AppSpacing.s12),
      ReportCard(
        child: Column(
          children: <Widget>[
            for (int i = 0; i < rows.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: AppSpacing.s16),
              _ComparisonRow(
                emoji: rows[i].$1,
                label: rows[i].$2,
                text: rows[i].$3,
              ),
            ],
            if (comparison.manualTitle.isNotEmpty && !_isSaving) ...<Widget>[
              const SizedBox(height: AppSpacing.s16),
              ManualFeedbackButtons(
                id: "annual|${journalDateKey(latest.date)}",
                topic: comparison.manualTopic,
                title: comparison.manualTitle,
                dateKey: journalDateKey(latest.date),
                reportLabel: "${latest.year}년 연간 기록",
              ),
            ],
          ],
        ),
      ),
    ];
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({
    required this.emoji,
    required this.label,
    required this.text,
  });

  final String emoji;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: brand.panel, shape: BoxShape.circle),
          child: AppEmojiText(emoji, style: const TextStyle(fontSize: 18)),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: AppTypography.bodySmallSemiBold.copyWith(
                  color: brand.c600,
                ),
              ),
              const SizedBox(height: AppSpacing.s2),
              Text(
                text,
                style: AppTypography.bodyMediumMedium.copyWith(
                  color: AppNeutralColors.grey900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _YearCard extends StatelessWidget {
  const _YearCard({
    required this.entry,
    required this.moodIndex,
    required this.latestYear,
    required this.question,
    this.highlightedWord,
  });

  final AnnualRecordEntry entry;
  final int? moodIndex;
  final int latestYear;
  final String question;
  final String? highlightedWord;

  String get _title => switch (latestYear - entry.year) {
    <= 0 => "올해의 나",
    1 => "작년의 나",
    final int gap => "$gap년 전의 나",
  };

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    final bool isThisYear = entry.year >= latestYear;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s24),
      decoration: BoxDecoration(
        color: isThisYear ? brand.panel : AppNeutralColors.white,
        borderRadius: AppRadius.br16,
        border: isThisYear ? Border.all(color: brand.c500) : null,
        boxShadow: isThisYear ? null : appSoftCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _title,
                      style: AppTypography.heading2XSmall.copyWith(
                        color: isThisYear
                            ? brand.c600
                            : AppNeutralColors.grey900,
                        height: 1.5,
                      ),
                    ),
                    Text(
                      _fullDate(entry.date),
                      style: AppTypography.captionSmall.copyWith(
                        color: AppNeutralColors.grey600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (moodIndex != null) MoodSticker(moodIndex: moodIndex!),
            ],
          ),
          // 질문 문장을 다듬은 해에는 그 해의 질문도 함께 보여준다.
          if (entry.question.isNotEmpty &&
              entry.question != question) ...<Widget>[
            const SizedBox(height: AppSpacing.s8),
            Text(
              entry.question,
              style: AppTypography.bodySmallSemiBold.copyWith(
                color: brand.c600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          _AnswerText(text: entry.answer, highlightedWord: highlightedWord),
        ],
      ),
    );
  }
}

class _MoodOverview extends StatelessWidget {
  const _MoodOverview({
    required this.entries,
    required this.moodOf,
    required this.wordOf,
    required this.summary,
  });

  final List<AnnualRecordEntry> entries;
  final int? Function(AnnualRecordEntry entry) moodOf;
  final String? Function(AnnualRecordEntry entry) wordOf;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s24),
      decoration: const BoxDecoration(
        color: AppNeutralColors.white,
        borderRadius: AppRadius.br16,
        boxShadow: appSoftCardShadow,
      ),
      child: Column(
        children: <Widget>[
          _buildYears(brand),
          if (summary.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(
                summary,
                textAlign: TextAlign.center,
                style: AppTypography.heading2XSmall.copyWith(
                  color: AppNeutralColors.grey900,
                  height: 1.5,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildYears(BrandScale brand) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      child: Row(
        children: <Widget>[
          for (final AnnualRecordEntry entry in entries)
            SizedBox(
              width: 80,
              child: Column(
                children: <Widget>[
                  SizedBox(
                    height: 40,
                    child: Center(
                      child: moodOf(entry) == null
                          ? Container(
                              width: 32,
                              height: 32,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE6E8EA),
                                shape: BoxShape.circle,
                              ),
                            )
                          : MoodSticker(moodIndex: moodOf(entry)!, size: 40),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s6),
                  if (wordOf(entry) != null)
                    Text(
                      wordOf(entry)!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.heading2XSmall.copyWith(
                        color: entry == entries.last
                            ? brand.c600
                            : AppNeutralColors.grey900,
                      ),
                    ),
                  Text(
                    "${entry.year}",
                    style: AppTypography.bodySmallSemiBold.copyWith(
                      color: entry == entries.last
                          ? brand.c600
                          : AppNeutralColors.grey600,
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

class _TimelineRow extends StatefulWidget {
  const _TimelineRow({
    required this.entry,
    required this.isLast,
    this.highlightedWord,
  });

  final AnnualRecordEntry entry;
  final bool isLast;
  final String? highlightedWord;

  @override
  State<_TimelineRow> createState() => _TimelineRowState();
}

class _TimelineRowState extends State<_TimelineRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Stack(
      children: <Widget>[
        if (!widget.isLast)
          const Positioned(
            left: 5,
            top: 11,
            bottom: 0,
            child: SizedBox(
              width: 2,
              child: ColoredBox(color: Color(0xFFE6E8EA)),
            ),
          ),
        Positioned(
          left: 0,
          top: 5,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: widget.isLast ? brand.c500 : AppNeutralColors.white,
              shape: BoxShape.circle,
              border: Border.all(color: brand.c500, width: 2),
            ),
          ),
        ),
        GestureDetector(
          onTap: () => setState(() {
            _expanded = !_expanded;
          }),
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              left: 26,
              bottom: widget.isLast ? 0 : AppSpacing.s24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _fullDate(widget.entry.date),
                  style: AppTypography.bodySmallSemiBold.copyWith(
                    color: widget.isLast
                        ? brand.c600
                        : AppNeutralColors.grey600,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                _AnswerText(
                  text: widget.entry.answer,
                  maxLines: _expanded ? null : 4,
                  highlightedWord: widget.highlightedWord,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 힘든 마음을 적은 글은 안내를 먼저 보여주고, 볼지 직접 고르게 한다.
class _AnswerText extends StatefulWidget {
  const _AnswerText({required this.text, this.maxLines, this.highlightedWord});

  final String text;
  final int? maxLines;

  /// 테마 색으로 강조할 낱말. 글에 있을 때만 쓴다.
  final String? highlightedWord;

  @override
  State<_AnswerText> createState() => _AnswerTextState();
}

class _AnswerTextState extends State<_AnswerText> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    if (!_revealed &&
        PublicRecordModeration.containsHighRiskExpression(widget.text)) {
      return CareNoticeCover(
        onShow: () => setState(() {
          _revealed = true;
        }),
      );
    }
    final String word = widget.highlightedWord ?? "";
    final int start = word.isEmpty ? -1 : widget.text.indexOf(word);
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          if (start < 0)
            TextSpan(text: widget.text)
          else ...<InlineSpan>[
            TextSpan(text: widget.text.substring(0, start)),
            TextSpan(
              text: word,
              style: TextStyle(
                color: context.appBrandScale.c600,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextSpan(text: widget.text.substring(start + word.length)),
          ],
        ],
      ),
      maxLines: widget.maxLines,
      overflow: widget.maxLines == null ? null : TextOverflow.ellipsis,
      style: AppTypography.bodyMediumMedium.copyWith(
        color: AppNeutralColors.grey900,
        height: 1.6,
      ),
    );
  }
}

String _fullDate(DateTime date) => "${date.year}년 ${date.month}월 ${date.day}일";
