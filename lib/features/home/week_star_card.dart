import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../../core/kst_date_time.dart";
import "../../design_system/components/app_dashed_border.dart";
import "../../design_system/design_system.dart";
import "../../design_system/tokens/app_panel_colors.dart";
import "../question/today_question_answer_screen.dart";
import "../question/today_question_store.dart";
import "my_records_visibility.dart";
import "week_star_summary.dart";

const Color _starColor = Color(0xFFFFCC3D);

/// 지난 날의 질문에 답하는 화면을 연다.
Future<void> openPastQuestionAnswer(
  BuildContext context, {
  required DateTime date,
  String? questionText,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => TodayQuestionAnswerScreen(
        initialDate: date,
        headerTitle: "지난 질문",
        questionText: questionText,
      ),
    ),
  );
}

/// 이번 주 월요일부터 일요일까지의 기록. 홈과 나의 기록에서 함께 쓴다.
class WeekStarCard extends StatefulWidget {
  const WeekStarCard({super.key});

  @override
  State<WeekStarCard> createState() => _WeekStarCardState();
}

class _WeekStarCardState extends State<WeekStarCard> {
  DateTime? _storedStartDate;

  @override
  void initState() {
    super.initState();
    _loadStartDate();
  }

  Future<void> _loadStartDate() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int? millis = prefs.getInt("my_records_install_date");
    if (!mounted || millis == null) {
      return;
    }
    setState(() {
      _storedStartDate = DateTime.fromMillisecondsSinceEpoch(millis);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<TodayQuestionRecord>>(
      valueListenable: TodayQuestionStore.instance,
      builder: (BuildContext context, List<TodayQuestionRecord> records, _) {
        final WeekStarSummary summary = buildWeekStarSummary(
          recordedDays: records.map(myRecordsDisplayDate),
          today: nowInKst(),
          startDate: _storedStartDate,
        );
        final String? hint = summary.hintText;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          decoration: const BoxDecoration(
            color: AppNeutralColors.white,
            borderRadius: AppRadius.br16,
            boxShadow: appSoftCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List<Widget>.generate(7, (int index) {
                  final WeekStarState state = summary.states[index];
                  return _WeekDay(
                    label: weekdayShortLabels[index],
                    state: state,
                    onTap: state == WeekStarState.missed
                        ? () => openPastQuestionAnswer(
                            context,
                            date: summary.days[index],
                          )
                        : null,
                  );
                }),
              ),
              if (hint != null) ...<Widget>[
                const SizedBox(height: AppSpacing.s12),
                Text(
                  hint,
                  style: AppTypography.captionMedium.copyWith(
                    color: AppNeutralColors.grey600,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _WeekDay extends StatelessWidget {
  const _WeekDay({required this.label, required this.state, this.onTap});

  final String label;
  final WeekStarState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: switch (state) {
        WeekStarState.recorded => "$label요일, 글을 썼어요",
        WeekStarState.missed => "$label요일, 비어 있어요. 눌러서 답하기",
        WeekStarState.idle => "$label요일",
      },
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: <Widget>[
            Text(
              label,
              style: AppTypography.bodySmallMedium.copyWith(
                color: AppNeutralColors.grey900,
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            RecordStar(state: state),
          ],
        ),
      ),
    );
  }
}

/// 하루의 기록 상태를 나타내는 32px 동그라미.
class RecordStar extends StatelessWidget {
  const RecordStar({super.key, required this.state});

  final WeekStarState state;

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case WeekStarState.recorded:
        return Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _starColor,
            shape: BoxShape.circle,
            border: Border.all(color: AppSemanticColors.success600),
          ),
          child: const Icon(
            Icons.star_rounded,
            size: 20,
            color: AppNeutralColors.white,
          ),
        );
      case WeekStarState.missed:
        return AppDashedBorder(
          color: _starColor,
          radius: 16,
          child: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppSemanticColors.success50,
              shape: BoxShape.circle,
            ),
            child: Text(
              "?",
              style: AppTypography.bodySmallSemiBold.copyWith(
                color: _starColor,
              ),
            ),
          ),
        );
      case WeekStarState.idle:
        return Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFFE6E8EA),
            shape: BoxShape.circle,
          ),
        );
    }
  }
}
