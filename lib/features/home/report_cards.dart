import "dart:async";

import "package:flutter/material.dart";

import "../../design_system/design_system.dart";
import "../../design_system/tokens/app_panel_colors.dart";
import "../question/quarterly_questions.dart";
import "../question/today_question_store.dart";
import "../report/self_manual_store.dart";
import "my_record_detail_screen.dart";

/// 리포트와 설명서에서 함께 쓰는 흰 카드.
class ReportCard extends StatelessWidget {
  const ReportCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.s24),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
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
          onTap: onTap,
          child: SizedBox(
            width: double.infinity,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

class ReportSectionTitle extends StatelessWidget {
  const ReportSectionTitle({super.key, required this.title, this.caption});

  final String title;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: AppTypography.headingSmall.copyWith(
            color: AppNeutralColors.grey900,
            height: 1.5,
          ),
        ),
        if (caption != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s2),
            child: Text(
              caption!,
              style: AppTypography.bodySmallMedium.copyWith(
                color: AppNeutralColors.grey600,
              ),
            ),
          ),
      ],
    );
  }
}

void openRecordDetail(BuildContext context, TodayQuestionRecord record) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MyRecordDetailScreen(record: record),
    ),
  );
}

/// 그날의 질문과 내가 쓴 대답. 누르면 원래 글로 간다.
class AnswerQuoteBox extends StatelessWidget {
  const AnswerQuoteBox({super.key, required this.record, this.caption});

  final TodayQuestionRecord record;

  /// 질문 대신 보여줄 설명.
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final String question =
        caption ?? normalizedQuestionText(record.questionText);
    return Material(
      color: AppNeutralColors.grey50,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => openRecordDetail(context, record),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (question.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                  child: Text(
                    question,
                    style: AppTypography.captionSmall.copyWith(
                      color: AppNeutralColors.grey600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              Text(
                "“${record.answer.trim()}”",
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmallMedium.copyWith(
                  color: AppNeutralColors.grey900,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 달 이름표와 그때 쓴 대답 한 줄.
class DatedAnswerRow extends StatelessWidget {
  const DatedAnswerRow({
    super.key,
    required this.label,
    required this.record,
    required this.highlighted,
  });

  final String label;
  final TodayQuestionRecord record;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return InkWell(
      borderRadius: AppRadius.br8,
      onTap: () => openRecordDetail(context, record),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            constraints: const BoxConstraints(minWidth: 52),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: AppSpacing.s6,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: highlighted ? brand.panel : AppNeutralColors.grey50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              label,
              style: AppTypography.bodySmallSemiBold.copyWith(
                color: highlighted ? brand.c600 : AppNeutralColors.grey600,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                "“${record.answer.trim()}”",
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmallMedium.copyWith(
                  color: AppNeutralColors.grey900,
                  height: 1.6,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 맞아요 / 조금 달라요. 누른 뒤에도 다시 바꿀 수 있다.
class ManualFeedbackButtons extends StatelessWidget {
  const ManualFeedbackButtons({
    super.key,
    required this.id,
    required this.topic,
    required this.title,
    required this.dateKey,
    required this.reportLabel,
  });

  final String id;
  final String topic;
  final String title;
  final String dateKey;
  final String reportLabel;

  void _save(BuildContext context, SelfManualStatus status) {
    unawaited(
      SelfManualStore.instance.put(
        SelfManualEntry(
          id: id,
          topic: topic,
          title: title,
          status: status,
          updatedAt: DateTime.now(),
          dateKey: dateKey,
          reportLabel: reportLabel,
        ),
      ),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Center(
            child: AppToastMessage(
              text: status == SelfManualStatus.saved
                  ? "설명서에 적어뒀어요"
                  : "다음 리포트에서는 뺄게요",
            ),
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.transparent,
          elevation: 0,
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.fromLTRB(50, 0, 50, 98),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<SelfManualEntry>>(
      valueListenable: SelfManualStore.instance,
      builder: (BuildContext context, _, _) {
        final SelfManualStatus? status = SelfManualStore.instance.statusOf(id);
        return Row(
          children: <Widget>[
            Expanded(
              child: _FeedbackButton(
                label: "맞아요",
                selected: status == SelfManualStatus.saved,
                onTap: () => _save(context, SelfManualStatus.saved),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: _FeedbackButton(
                label: "조금 달라요",
                selected: status == SelfManualStatus.rejected,
                onTap: () => _save(context, SelfManualStatus.rejected),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FeedbackButton extends StatelessWidget {
  const _FeedbackButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return SizedBox(
      height: 45,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: selected ? brand.panel : AppNeutralColors.white,
          padding: EdgeInsets.zero,
          side: BorderSide(
            color: selected ? brand.c500 : const Color(0xFFE6E8EA),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: AppTypography.bodySmallSemiBold.copyWith(
            color: selected ? brand.c600 : AppNeutralColors.grey900,
          ),
        ),
      ),
    );
  }
}
