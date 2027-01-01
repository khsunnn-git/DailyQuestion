import "dart:async";

import "package:flutter/material.dart";
import "package:isar_community/isar.dart";

import "../../core/kst_date_time.dart";
import "../../data/local_db/entities/bucket_item_entity.dart";
import "../../data/local_db/local_database.dart";
import "../../design_system/design_system.dart";
import "../../design_system/tokens/app_panel_colors.dart";
import "../bucket/bucket_recommendation_screen.dart";
import "../moderation/public_record_moderation.dart";
import "../question/today_question_store.dart";
import "../report/repeat_answer_pairs.dart";
import "../report/report_detail.dart";
import "../report/report_models.dart";
import "../report/report_mood_buckets.dart";
import "../report/self_manual_store.dart";
import "checkin_stickers.dart";
import "my_records_visibility.dart";
import "record_journal_model.dart";
import "report_cards.dart";
import "self_manual_screen.dart";

/// 새 리포트의 본문. 기간 선택 아래에 들어간다.
class ReportDetailView extends StatelessWidget {
  const ReportDetailView({
    super.key,
    required this.detail,
    required this.payload,
    required this.period,
    required this.startDate,
    required this.endDate,
    required this.reportLabel,
    required this.nickname,
  });

  final ReportDetail detail;
  final ReportAnalyzePayload payload;

  /// weekly / monthly / quarterly / yearly
  final String period;
  final DateTime startDate;
  final DateTime endDate;

  /// "12월 4주 리포트". 설명서에 저장할 때 함께 적는다.
  final String reportLabel;
  final String nickname;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<TodayQuestionRecord>>(
      valueListenable: TodayQuestionStore.instance,
      builder: (BuildContext context, List<TodayQuestionRecord> records, _) {
        final Map<String, TodayQuestionRecord> byKey =
            <String, TodayQuestionRecord>{
              for (final MapEntry<DateTime, TodayQuestionRecord> entry
                  in recordsByDate(records).entries)
                // 위험 표현이 있는 글은 리포트에 옮기지 않는다.
                if (!PublicRecordModeration.containsHighRiskExpression(
                  entry.value.answer,
                ))
                  journalDateKey(entry.key): entry.value,
            };
        final List<Widget> sections = <Widget>[
          if (detail.insight.isNotEmpty) _InsightCard(text: detail.insight),
          ..._pairSection(records),
          ..._groupSection(byKey),
          ..._moodSection(),
          ..._findingSection(byKey),
          ..._changeSection(byKey),
          _ManualLinkCard(nickname: nickname),
          if (detail.bucketPicks.isNotEmpty)
            _BucketPickCard(
              reason: detail.bucketReason,
              picks: detail.bucketPicks,
            ),
          if (period == "yearly" && detail.headline.isNotEmpty)
            _YearPosterButton(
              year: startDate.year,
              nickname: nickname,
              detail: detail,
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < sections.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: AppSpacing.s32),
              sections[i],
            ],
          ],
        );
      },
    );
  }

  List<Widget> _findingSection(Map<String, TodayQuestionRecord> byKey) {
    // 글을 지웠으면 그 글에서 나온 발견도 보여주지 않는다.
    final List<ReportFinding> findings = detail.findings
        .where((ReportFinding item) => byKey.containsKey(item.dateKey))
        .toList(growable: false);
    if (findings.isEmpty) {
      return const <Widget>[];
    }
    final String title = switch (period) {
      "weekly" => "이번 주에 발견한 나",
      "monthly" => "이번 달에 발견한 나",
      "quarterly" => "이번 분기에 새로 알게 된 것",
      _ => "올해 발견한 나",
    };
    return <Widget>[
      _Section(
        title: title,
        caption: "맞는지 눌러주시면 다음 리포트에 반영할게요.",
        children: <Widget>[
          for (final ReportFinding item in findings)
            _FindingCard(
              finding: item,
              record: byKey[item.dateKey]!,
              reportLabel: reportLabel,
            ),
        ],
      ),
    ];
  }

  List<Widget> _pairSection(List<TodayQuestionRecord> records) {
    final List<RepeatAnswerPair> pairs = buildRepeatAnswerPairs(
      records: records,
      period: period,
      startDate: startDate,
      endDate: endDate,
    );
    if (pairs.isEmpty) {
      return const <Widget>[];
    }
    final RepeatAnswerPair first = pairs.first;
    final String? group = first.groupLabel;
    final String title;
    final String caption;
    if (group != null) {
      title = "비슷한 질문, 다른 대답";
      caption = "$group ${first.beforeDate.month}월에도 물어봤어요.";
    } else if (period == "quarterly") {
      title = "석 달 만에 다시 쓴 대답";
      caption = "지난 분기와 같은 질문에 쓴 대답이에요.";
    } else {
      title = "다시 물어본 질문";
      caption =
          "같은 질문을 ${first.beforeDate.month}월과 "
          "${first.afterDate.month}월에 물어봤어요.";
    }
    return <Widget>[
      _Section(
        title: title,
        caption: caption,
        children: <Widget>[
          for (final RepeatAnswerPair pair in pairs)
            _PairCard(
              pair: pair,
              note: pair.allowNote ? detail.pairNotes[pair.id] ?? "" : "",
              reportLabel: reportLabel,
            ),
        ],
      ),
    ];
  }

  List<Widget> _groupSection(Map<String, TodayQuestionRecord> byKey) {
    if (period != "monthly" || detail.groups.isEmpty) {
      return const <Widget>[];
    }
    TodayQuestionRecord? longest;
    for (final TodayQuestionRecord record in byKey.values) {
      final DateTime date = myRecordsDisplayDate(record);
      if (date.isBefore(startDate) || date.isAfter(endDate)) {
        continue;
      }
      if (longest == null || record.answer.length > longest.answer.length) {
        longest = record;
      }
    }
    return <Widget>[
      _Section(
        title: "${startDate.month}월 대답 모아보기",
        caption: "다른 질문에 쓴 대답을 비슷한 것끼리 묶었어요.",
        children: <Widget>[_GroupCard(groups: detail.groups, longest: longest)],
      ),
    ];
  }

  List<Widget> _moodSection() {
    if (period != "monthly" && period != "yearly") {
      return const <Widget>[];
    }
    final Map<String, int> moods = mostChosenMoodByBucket(
      period: period,
      days: payload.days,
    );
    if (moods.length < 2) {
      return const <Widget>[];
    }
    final List<String> keys = period == "monthly"
        ? const <String>["1주", "2주", "3주", "4주"]
        : const <String>["봄", "여름", "가을", "겨울"];
    return <Widget>[
      _Section(
        title: period == "monthly" ? "한 달의 기분" : "한 해의 기분",
        caption: period == "monthly"
            ? "주마다 많이 고른 기분과 그때 쓴 말이에요."
            : "계절마다 많이 고른 기분과 그때 쓴 말이에요.",
        children: <Widget>[
          _MoodCard(
            keys: keys,
            moods: moods,
            words: detail.periodWords,
            sentence: detail.periodSentence,
          ),
        ],
      ),
    ];
  }

  List<Widget> _changeSection(Map<String, TodayQuestionRecord> byKey) {
    final List<ReportChange> changes = detail.changes
        .where(
          (ReportChange item) =>
              byKey.containsKey(item.beforeDateKey) &&
              byKey.containsKey(item.afterDateKey),
        )
        .toList(growable: false);
    if (period != "yearly" || changes.isEmpty) {
      return const <Widget>[];
    }
    return <Widget>[
      _Section(
        title: "올해의 변화",
        caption: "먼저 쓴 대답과 나중에 쓴 대답을 이어 봤어요.",
        children: <Widget>[
          for (final ReportChange item in changes)
            _ChangeCard(
              change: item,
              before: byKey[item.beforeDateKey]!,
              after: byKey[item.afterDateKey]!,
            ),
        ],
      ),
    ];
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.caption,
    required this.children,
  });

  final String title;
  final String caption;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ReportSectionTitle(title: title, caption: caption),
        for (final Widget child in children) ...<Widget>[
          const SizedBox(height: AppSpacing.s12),
          child,
        ],
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 50,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.appBrandScale.panel,
                  shape: BoxShape.circle,
                ),
                child: Image.asset(
                  "assets/images/record/profile_insight.webp",
                  width: 34,
                  height: 34,
                ),
              ),
              const SizedBox(width: AppSpacing.s20),
              Expanded(
                child: Text(
                  "인사이트",
                  style: AppTypography.headingXSmall.copyWith(
                    color: AppNeutralColors.grey900,
                  ),
                ),
              ),
              const AppAiBadge(),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
          Text(
            text,
            style: AppTypography.bodyMediumMedium.copyWith(
              color: AppNeutralColors.grey900,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _LabeledTitle extends StatelessWidget {
  const _LabeledTitle({required this.label, required this.title});

  final String label;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: AppTypography.bodySmallSemiBold.copyWith(
            color: context.appBrandScale.c600,
          ),
        ),
        const SizedBox(height: AppSpacing.s2),
        Text(
          title,
          style: AppTypography.headingXSmall.copyWith(
            color: AppNeutralColors.grey900,
          ),
        ),
      ],
    );
  }
}

class _FindingCard extends StatelessWidget {
  const _FindingCard({
    required this.finding,
    required this.record,
    required this.reportLabel,
  });

  final ReportFinding finding;
  final TodayQuestionRecord record;
  final String reportLabel;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _LabeledTitle(label: finding.topic, title: finding.title),
          const SizedBox(height: AppSpacing.s16),
          AnswerQuoteBox(record: record),
          if (finding.words.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.s12),
            Wrap(
              spacing: AppSpacing.s6,
              runSpacing: AppSpacing.s6,
              children: <Widget>[
                for (final String word in finding.words)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s12,
                      vertical: AppSpacing.s6,
                    ),
                    decoration: BoxDecoration(
                      color: brand.panel,
                      borderRadius: AppRadius.pill,
                    ),
                    child: Text(
                      word,
                      style: AppTypography.bodySmallSemiBold.copyWith(
                        color: brand.c600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.s16),
          ManualFeedbackButtons(
            id: "${finding.dateKey}|${finding.topic}",
            topic: finding.topic,
            title: finding.title,
            dateKey: finding.dateKey,
            reportLabel: reportLabel,
          ),
        ],
      ),
    );
  }
}

class _PairCard extends StatelessWidget {
  const _PairCard({
    required this.pair,
    required this.note,
    required this.reportLabel,
  });

  final RepeatAnswerPair pair;
  final String note;
  final String reportLabel;

  String _label(DateTime date) => pair.beforeDate.year == pair.afterDate.year
      ? "${date.month}월"
      : "${date.year % 100}년 ${date.month}월";

  @override
  Widget build(BuildContext context) {
    return ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (pair.groupLabel == null) ...<Widget>[
            Text(
              (pair.after.questionText ?? "").replaceAll("\n", " "),
              style: AppTypography.bodySmallSemiBold.copyWith(
                color: context.appBrandScale.c600,
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          DatedAnswerRow(
            label: _label(pair.beforeDate),
            record: pair.before,
            highlighted: false,
          ),
          const SizedBox(height: AppSpacing.s12),
          DatedAnswerRow(
            label: _label(pair.afterDate),
            record: pair.after,
            highlighted: true,
          ),
          if (note.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.s16),
            Text(
              note,
              style: AppTypography.heading2XSmall.copyWith(
                color: AppNeutralColors.grey900,
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            ManualFeedbackButtons(
              id: "pair|${pair.id}",
              topic: pair.manualTopic,
              title: note,
              dateKey: journalDateKey(pair.afterDate),
              reportLabel: reportLabel,
            ),
          ],
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.groups, required this.longest});

  final List<ReportGroup> groups;
  final TodayQuestionRecord? longest;

  @override
  Widget build(BuildContext context) {
    final TodayQuestionRecord? record = longest;
    return ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (int i = 0; i < groups.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: AppSpacing.s16),
            Text(
              groups[i].label,
              style: AppTypography.bodySmallSemiBold.copyWith(
                color: context.appBrandScale.c600,
              ),
            ),
            Text(
              groups[i].text,
              style: AppTypography.bodyMediumSemiBold.copyWith(
                color: AppNeutralColors.grey900,
              ),
            ),
          ],
          if (record != null) ...<Widget>[
            const SizedBox(height: AppSpacing.s16),
            AnswerQuoteBox(
              record: record,
              caption:
                  "제일 길게 쓴 날, "
                  "${myRecordsDisplayDate(record).month}월 "
                  "${myRecordsDisplayDate(record).day}일",
            ),
          ],
        ],
      ),
    );
  }
}

class _MoodCard extends StatelessWidget {
  const _MoodCard({
    required this.keys,
    required this.moods,
    required this.words,
    required this.sentence,
  });

  final List<String> keys;
  final Map<String, int> moods;
  final Map<String, String> words;
  final String sentence;

  @override
  Widget build(BuildContext context) {
    return ReportCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s24,
      ),
      child: Column(
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final String key in keys)
                Expanded(
                  child: Column(
                    children: <Widget>[
                      SizedBox(
                        height: 40,
                        child: moods[key] == null
                            ? const Center(
                                child: SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: Color(0xFFE6E8EA),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              )
                            : MoodSticker(moodIndex: moods[key]!, size: 40),
                      ),
                      const SizedBox(height: AppSpacing.s6),
                      if (words.isNotEmpty)
                        Text(
                          words[key] ?? "",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.heading2XSmall.copyWith(
                            color: AppNeutralColors.grey900,
                          ),
                        ),
                      Text(
                        key,
                        style: AppTypography.captionSmall.copyWith(
                          color: AppNeutralColors.grey600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (sentence.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.s16),
            Text(
              sentence,
              textAlign: TextAlign.center,
              style: AppTypography.heading2XSmall.copyWith(
                color: AppNeutralColors.grey900,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChangeCard extends StatelessWidget {
  const _ChangeCard({
    required this.change,
    required this.before,
    required this.after,
  });

  final ReportChange change;
  final TodayQuestionRecord before;
  final TodayQuestionRecord after;

  @override
  Widget build(BuildContext context) {
    return ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _LabeledTitle(label: change.kind, title: change.title),
          const SizedBox(height: AppSpacing.s16),
          DatedAnswerRow(
            label: "${myRecordsDisplayDate(before).month}월",
            record: before,
            highlighted: false,
          ),
          const SizedBox(height: AppSpacing.s12),
          DatedAnswerRow(
            label: "${myRecordsDisplayDate(after).month}월",
            record: after,
            highlighted: true,
          ),
        ],
      ),
    );
  }
}

class _ManualLinkCard extends StatelessWidget {
  const _ManualLinkCard({required this.nickname});

  final String nickname;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return ValueListenableBuilder<List<SelfManualEntry>>(
      valueListenable: SelfManualStore.instance,
      builder: (BuildContext context, _, _) {
        final int count = SelfManualStore.instance.saved.length;
        return ReportCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 20, 16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SelfManualScreen(nickname: nickname),
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: brand.panel,
                  shape: BoxShape.circle,
                ),
                child: const AppEmojiText("📖", style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      "나 사용 설명서",
                      style: AppTypography.bodySmallSemiBold.copyWith(
                        color: brand.c600,
                      ),
                    ),
                    Text(
                      count == 0
                          ? "‘맞아요’를 누르면 여기에 모여요"
                          : "지금까지 $count가지를 발견했어요",
                      style: AppTypography.bodyMediumSemiBold.copyWith(
                        color: AppNeutralColors.grey900,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_right,
                size: 20,
                color: AppNeutralColors.grey600,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 추천 항목을 버킷리스트에 담는다. 같은 제목이 이미 있으면 false.
Future<bool> addRecommendedBucketItem(BucketRecommendationItem item) async {
  final Isar isar = await LocalDatabase.instance.isar;
  final List<BucketItemEntity> existing = await isar.bucketItemEntitys
      .where()
      .findAll();
  if (existing.any(
    (BucketItemEntity entity) => entity.title.trim() == item.title.trim(),
  )) {
    return false;
  }
  final DateTime now = nowInKst();
  final BucketItemEntity entity = BucketItemEntity()
    ..title = item.title
    ..category = item.category
    ..categoryColorValue = item.color.toARGB32()
    ..createdAt = now
    ..isCompleted = false
    ..updatedAt = now;
  await isar.writeTxn(() async {
    await isar.bucketItemEntitys.put(entity);
  });
  return true;
}

class _BucketPickCard extends StatefulWidget {
  const _BucketPickCard({required this.reason, required this.picks});

  final String reason;
  final List<ReportBucketPick> picks;

  @override
  State<_BucketPickCard> createState() => _BucketPickCardState();
}

class _BucketPickCardState extends State<_BucketPickCard> {
  Set<String> _ownedTitles = const <String>{};
  StreamSubscription<void>? _subscription;

  @override
  void initState() {
    super.initState();
    unawaited(_watchBucket());
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _watchBucket() async {
    final Isar isar = await LocalDatabase.instance.isar;
    if (!mounted) {
      return;
    }
    _subscription = isar.bucketItemEntitys
        .watchLazy(fireImmediately: true)
        .listen((_) => unawaited(_loadOwnedTitles(isar)));
  }

  Future<void> _loadOwnedTitles(Isar isar) async {
    final List<BucketItemEntity> items = await isar.bucketItemEntitys
        .where()
        .findAll();
    if (!mounted) {
      return;
    }
    setState(() {
      _ownedTitles = items
          .map((BucketItemEntity item) => item.title.trim())
          .toSet();
    });
  }

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s24),
      decoration: BoxDecoration(
        color: brand.panel,
        borderRadius: AppRadius.br16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            "버킷리스트 추천",
            style: AppTypography.bodySmallSemiBold.copyWith(color: brand.c600),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            widget.reason.isEmpty ? "쓰신 글을 보고 골라봤어요" : widget.reason,
            style: AppTypography.headingXSmall.copyWith(
              color: AppNeutralColors.grey900,
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          for (final ReportBucketPick pick in widget.picks)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s8),
              child: _buildPick(context, pick),
            ),
          const SizedBox(height: AppSpacing.s4),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const BucketRecommendationScreen(
                    onAddRecommendation: addRecommendedBucketItem,
                  ),
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: brand.c600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                "추천 버킷리스트 더 보기",
                style: AppTypography.bodyMediumSemiBold.copyWith(
                  color: AppNeutralColors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPick(BuildContext context, ReportBucketPick pick) {
    final BrandScale brand = context.appBrandScale;
    final bool owned = _ownedTitles.contains(pick.title.trim());
    final BucketRecommendationItem? item = bucketRecommendationByTitle(
      pick.title,
    );
    return Container(
      padding: const EdgeInsets.only(
        left: AppSpacing.s12,
        right: AppSpacing.s4,
      ),
      decoration: const BoxDecoration(
        color: AppNeutralColors.white,
        borderRadius: AppRadius.br24,
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s8,
              vertical: AppSpacing.s4,
            ),
            decoration: BoxDecoration(
              color: brand.panel,
              borderRadius: AppRadius.pill,
            ),
            child: Text(
              pick.topic,
              style: AppTypography.captionSmall.copyWith(color: brand.c600),
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: AppEmojiText(
              pick.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmallSemiBold.copyWith(
                color: AppNeutralColors.grey900,
              ),
            ),
          ),
          IconButton(
            tooltip: owned ? "담았어요" : "버킷리스트에 담기",
            onPressed: owned || item == null
                ? null
                : () => unawaited(addRecommendedBucketItem(item)),
            icon: Icon(
              owned ? Icons.check : Icons.add,
              size: 20,
              color: brand.c600,
            ),
          ),
        ],
      ),
    );
  }
}

class _YearPosterButton extends StatelessWidget {
  const _YearPosterButton({
    required this.year,
    required this.nickname,
    required this.detail,
  });

  final int year;
  final String nickname;
  final ReportDetail detail;

  @override
  Widget build(BuildContext context) {
    final String subject = nickname.isEmpty ? "나는" : "$nickname님은";
    return SizedBox(
      height: 54,
      child: OutlinedButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ReportPosterScreen(
              title: "$year년의 나\n$subject ${detail.headline}",
              fileName: "daily_question_$year.png",
              sections: <ReportPosterSection>[
                if (detail.findings.isNotEmpty)
                  ReportPosterSection(
                    label: "올해 발견한 나",
                    lines: detail.findings
                        .map((ReportFinding item) => item.title)
                        .toList(growable: false),
                  ),
                if (detail.changes.isNotEmpty)
                  ReportPosterSection(
                    label: "올해의 변화",
                    lines: detail.changes
                        .map((ReportChange item) => item.title)
                        .toList(growable: false),
                  ),
              ],
            ),
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: AppNeutralColors.white,
          side: const BorderSide(color: Color(0xFFE6E8EA)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          "올해의 나 이미지로 저장하기",
          style: AppTypography.bodyMediumSemiBold.copyWith(
            color: AppNeutralColors.grey900,
          ),
        ),
      ),
    );
  }
}
