import "dart:io";
import "dart:typed_data";
import "dart:ui" as ui;

import "package:flutter/material.dart";
import "package:flutter/rendering.dart";
import "package:path_provider/path_provider.dart";
import "package:share_plus/share_plus.dart";

import "../../design_system/design_system.dart";
import "../../design_system/tokens/app_panel_colors.dart";
import "../moderation/care_notice.dart";
import "../moderation/public_record_moderation.dart";
import "../question/quarterly_questions.dart";
import "../question/question_history.dart";
import "../question/today_question_store.dart";
import "checkin_stickers.dart";
import "daily_checkin_store.dart";
import "my_records_visibility.dart";
import "record_journal_model.dart";
import "record_panel.dart";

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

  @override
  void initState() {
    super.initState();
    _loadMoods();
  }

  Future<void> _loadMoods() async {
    final Map<String, int> moods = await DailyCheckinStore.instance
        .loadMoodIndexes();
    if (!mounted) {
      return;
    }
    setState(() {
      _moodByDateKey = moods;
    });
  }

  int? _moodOf(AnnualRecordEntry entry) =>
      _moodByDateKey[journalDateKey(entry.date)];

  String get _caption {
    final int first = widget.entries.first.year;
    final int last = widget.entries.last.year;
    return first == last ? "$first년에 쓴 글" : "$first년부터 $last년까지";
  }

  String get _headline {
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
    final RenderObject? boundary = _captureKey.currentContext
        ?.findRenderObject();
    final RenderObject? button = buttonContext.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      return;
    }
    setState(() {
      _isSaving = true;
    });
    try {
      final ui.Image image = await boundary.toImage(pixelRatio: 2);
      final ByteData? data = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      image.dispose();
      if (data == null) {
        throw StateError("empty image");
      }
      final Directory directory = await getTemporaryDirectory();
      final File file = File("${directory.path}/daily_question_annual.png");
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
      await Share.shareXFiles(
        <XFile>[XFile(file.path, mimeType: "image/png")],
        sharePositionOrigin: button is RenderBox
            ? button.localToGlobal(Offset.zero) & button.size
            : null,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("이미지를 만들지 못했어요. 잠시 후 다시 시도해주세요.")),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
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
                bottom:
                    MediaQuery.paddingOf(context).bottom + AppSpacing.s40,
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
        if (entries.length <= 2)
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
            ),
          ]
        else ...<Widget>[
          if (entries.any((AnnualRecordEntry e) => _moodOf(e) != null))
            _MoodOverview(entries: entries, moodOf: _moodOf),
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
            ),
        ],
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
  });

  final AnnualRecordEntry entry;
  final int? moodIndex;
  final int latestYear;
  final String question;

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
          _AnswerText(text: entry.answer),
        ],
      ),
    );
  }
}

class _MoodOverview extends StatelessWidget {
  const _MoodOverview({required this.entries, required this.moodOf});

  final List<AnnualRecordEntry> entries;
  final int? Function(AnnualRecordEntry entry) moodOf;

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
      child: SingleChildScrollView(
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
      ),
    );
  }
}

class _TimelineRow extends StatefulWidget {
  const _TimelineRow({required this.entry, required this.isLast});

  final AnnualRecordEntry entry;
  final bool isLast;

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
  const _AnswerText({required this.text, this.maxLines});

  final String text;
  final int? maxLines;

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
    return Text(
      widget.text,
      maxLines: widget.maxLines,
      overflow: widget.maxLines == null ? null : TextOverflow.ellipsis,
      style: AppTypography.bodyMediumMedium.copyWith(
        color: AppNeutralColors.grey900,
        height: 1.6,
      ),
    );
  }
}

String _fullDate(DateTime date) =>
    "${date.year}년 ${date.month}월 ${date.day}일";
