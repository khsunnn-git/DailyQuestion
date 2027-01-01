import "package:flutter_test/flutter_test.dart";

import "package:dailyquestion/features/question/record_streak.dart";

void main() {
  final DateTime today = DateTime(2027, 1, 1, 21);

  int streak(List<DateTime> days) =>
      consecutiveRecordDaysUntil(recordedDays: days, today: today);

  test("no records means no streak", () {
    expect(streak(<DateTime>[]), 0);
  });

  test("keeps yesterday's streak until today ends", () {
    expect(streak(<DateTime>[DateTime(2026, 12, 30), DateTime(2026, 12, 31)]), 2);
  });

  test("becomes 0 when yesterday and today are both empty", () {
    expect(streak(<DateTime>[DateTime(2026, 12, 29), DateTime(2026, 12, 30)]), 0);
  });

  test("stops at an empty day and continues again once it is filled", () {
    final List<DateTime> days = <DateTime>[
      DateTime(2026, 12, 28),
      DateTime(2026, 12, 29),
      DateTime(2026, 12, 31),
      DateTime(2027, 1, 1),
    ];
    expect(streak(days), 2);
    expect(streak(<DateTime>[...days, DateTime(2026, 12, 30)]), 5);
  });

  test("counts two answers on the same day once", () {
    expect(
      streak(<DateTime>[DateTime(2027, 1, 1, 9), DateTime(2027, 1, 1, 20)]),
      1,
    );
  });
}
