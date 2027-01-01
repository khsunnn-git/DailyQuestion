import "package:flutter/material.dart";

import "../../design_system/components/app_dashed_border.dart";
import "../../design_system/design_system.dart";
import "../../design_system/tokens/app_panel_colors.dart";
import "../question/past_question_repository.dart";
import "../question/quarterly_questions.dart";
import "../question/today_question_store.dart";
import "checkin_stickers.dart";
import "my_record_detail_screen.dart";
import "record_journal_model.dart";
import "week_star_card.dart";
import "week_star_summary.dart";

String _dayLabel(DateTime date) {
  return "${date.day}일 ${weekdayShortLabels[date.weekday - 1]}요일";
}

/// 하루에 쓴 글 한 장.
class JournalRecordCard extends StatelessWidget {
  const JournalRecordCard({
    super.key,
    required this.date,
    required this.record,
    this.moodIndex,
  });

  final DateTime date;
  final TodayQuestionRecord record;
  final int? moodIndex;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    final String question = normalizedQuestionText(record.questionText);
    final List<String> tags = bucketTagsOf(record);
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: AppRadius.br16,
        boxShadow: appSoftCardShadow,
      ),
      child: Material(
        color: AppNeutralColors.white,
        borderRadius: AppRadius.br16,
        child: InkWell(
          borderRadius: AppRadius.br16,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => MyRecordDetailScreen(record: record),
            ),
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  height: 32,
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          _dayLabel(date),
                          style: AppTypography.heading2XSmall.copyWith(
                            color: AppNeutralColors.grey900,
                          ),
                        ),
                      ),
                      if (moodIndex != null) MoodSticker(moodIndex: moodIndex!),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                if (question.isNotEmpty) ...<Widget>[
                  Text(
                    question,
                    style: AppTypography.bodySmallSemiBold.copyWith(
                      color: brand.c600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s6),
                ],
                Text(
                  record.answer,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMediumMedium.copyWith(
                    color: AppNeutralColors.grey900,
                    height: 1.6,
                  ),
                ),
                if (tags.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.s12),
                  Wrap(
                    spacing: AppSpacing.s6,
                    runSpacing: AppSpacing.s6,
                    children: <Widget>[
                      for (final String tag in tags)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s12,
                            vertical: AppSpacing.s6,
                          ),
                          decoration: const BoxDecoration(
                            color: AppNeutralColors.grey50,
                            borderRadius: AppRadius.br20,
                          ),
                          child: Text(
                            "# $tag",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmallSemiBold.copyWith(
                              color: AppNeutralColors.grey600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 비어 있는 날. 그날의 질문을 보여주고 바로 답할 수 있게 한다.
class JournalBlankCard extends StatelessWidget {
  const JournalBlankCard({super.key, required this.item});

  final JournalBlankItem item;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return FutureBuilder<String?>(
      future: PastQuestionRepository.questionFor(item.to),
      builder: (BuildContext context, AsyncSnapshot<String?> snapshot) {
        final String? question = snapshot.data;
        return AppDashedBorder(
          color: const Color(0xFFB8BDC2),
          radius: AppRadius.r16,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s24,
              vertical: AppSpacing.s20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.isRange
                      ? "${item.from.day}일부터 ${item.to.day}일까지 비어 있어요"
                      : "${_dayLabel(item.to)}, 비어 있어요",
                  style: AppTypography.bodySmallSemiBold.copyWith(
                    color: AppNeutralColors.grey600,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  question == null
                      ? "그날의 질문에 답해볼까요?"
                      : normalizedQuestionText(question),
                  style: AppTypography.heading2XSmall.copyWith(
                    color: AppNeutralColors.grey900,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: TextButton(
                    onPressed: () => openPastQuestionAnswer(
                      context,
                      date: item.to,
                      questionText: question,
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: brand.panel,
                      foregroundColor: brand.c600,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      "지금 답하기",
                      style: AppTypography.bodySmallSemiBold.copyWith(
                        color: brand.c600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
