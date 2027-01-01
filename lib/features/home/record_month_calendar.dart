import "package:flutter/material.dart";

import "../../design_system/design_system.dart";
import "../../design_system/tokens/app_panel_colors.dart";
import "../question/today_question_store.dart";
import "checkin_stickers.dart";
import "record_journal_model.dart";
import "week_star_card.dart";
import "week_star_summary.dart";

/// 한 달 달력. 기분을 고른 날은 스티커, 글만 쓴 날은 별로 보여준다.
class RecordMonthCalendar extends StatelessWidget {
  const RecordMonthCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.startDate,
    required this.recordByDate,
    required this.moodByDateKey,
    required this.selectedDate,
    required this.onSelect,
  });

  final DateTime month;
  final DateTime today;
  final DateTime startDate;
  final Map<DateTime, TodayQuestionRecord> recordByDate;
  final Map<String, int> moodByDateKey;
  final DateTime? selectedDate;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final int leadingBlanks = DateTime(month.year, month.month).weekday - 1;
    final int dayCount = DateTime(month.year, month.month + 1, 0).day;
    final int weekCount = ((leadingBlanks + dayCount) / 7).ceil();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 18),
      decoration: const BoxDecoration(
        color: AppNeutralColors.white,
        borderRadius: AppRadius.br16,
        boxShadow: appSoftCardShadow,
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              for (final String label in weekdayShortLabels)
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTypography.captionSmall.copyWith(
                      color: AppNeutralColors.grey600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
          for (int week = 0; week < weekCount; week++) ...<Widget>[
            const SizedBox(height: AppSpacing.s6),
            Row(
              children: List<Widget>.generate(7, (int index) {
                final int day = week * 7 + index - leadingBlanks + 1;
                return Expanded(
                  child: day < 1 || day > dayCount
                      ? const SizedBox(height: 60)
                      : _buildDay(
                          context,
                          DateTime(month.year, month.month, day),
                        ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDay(BuildContext context, DateTime date) {
    final BrandScale brand = context.appBrandScale;
    final bool selectable = !date.isAfter(today) && !date.isBefore(startDate);
    final bool selected = date == selectedDate;
    final int? mood = moodByDateKey[journalDateKey(date)];
    final bool hasRecord = recordByDate.containsKey(date);
    final Widget marker;
    if (!selectable) {
      marker = const SizedBox(width: 32, height: 32);
    } else if (hasRecord && mood != null) {
      marker = MoodSticker(moodIndex: mood);
    } else {
      marker = RecordStar(
        state: hasRecord ? WeekStarState.recorded : WeekStarState.idle,
      );
    }
    return Semantics(
      button: selectable,
      selected: selected,
      label: "${date.day}일${hasRecord ? ", 글을 썼어요" : ""}",
      excludeSemantics: true,
      child: GestureDetector(
        onTap: selectable ? () => onSelect(date) : null,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
          decoration: selected
              ? BoxDecoration(
                  color: brand.panel,
                  borderRadius: BorderRadius.circular(12),
                )
              : null,
          child: Column(
            children: <Widget>[
              marker,
              const SizedBox(height: AppSpacing.s2),
              Text(
                "${date.day}",
                style: AppTypography.captionSmall.copyWith(
                  color: selected
                      ? brand.c600
                      : selectable
                      ? AppNeutralColors.grey900
                      : AppNeutralColors.grey300,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
