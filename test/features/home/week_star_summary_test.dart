import "package:dailyquestion/features/home/week_star_summary.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  // 2027년 1월 1일은 금요일이다.
  final DateTime friday = DateTime(2027);
  DateTime dec(int day) => DateTime(2026, 12, day);

  test("marks recorded, missed and idle days from Monday to Sunday", () {
    final WeekStarSummary summary = buildWeekStarSummary(
      recordedDays: <DateTime>[dec(28), dec(29), dec(31)],
      today: friday,
    );
    expect(summary.states, <WeekStarState>[
      WeekStarState.recorded,
      WeekStarState.recorded,
      WeekStarState.missed,
      WeekStarState.recorded,
      WeekStarState.idle,
      WeekStarState.idle,
      WeekStarState.idle,
    ]);
    expect(summary.hintText, "수요일 질문에 답하면 연속 4일로 이어져요.");
  });

  test("does not mark days before the app was started", () {
    final WeekStarSummary summary = buildWeekStarSummary(
      recordedDays: <DateTime>[dec(31)],
      today: friday,
      startDate: dec(31),
    );
    expect(summary.states.contains(WeekStarState.missed), isFalse);
    expect(summary.hintText, isNull);
  });

  test("guides only the most recent blank day", () {
    final WeekStarSummary summary = buildWeekStarSummary(
      recordedDays: <DateTime>[dec(28), dec(30)],
      today: friday,
    );
    expect(summary.hintDay, dec(31));
    expect(summary.hintStreak, 2);
  });
}
