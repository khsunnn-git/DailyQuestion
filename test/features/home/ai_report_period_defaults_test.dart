import "package:flutter_test/flutter_test.dart";

import "package:dailyquestion/features/home/ai_report_period_defaults.dart";

void main() {
  test("month is not closed until it ends", () {
    expect(
      isAiReportMonthClosed(
        year: 2026,
        month: 3,
        now: DateTime(2026, 3, 31, 23, 59),
      ),
      isFalse,
    );
    expect(
      shouldDefaultAiReportToMonthly(
        year: 2026,
        month: 3,
        now: DateTime(2026, 3, 31, 23, 59),
      ),
      isFalse,
    );
  });

  test("month stays weekly until 8am on the next day", () {
    expect(
      isAiReportMonthClosed(
        year: 2026,
        month: 3,
        now: DateTime(2026, 4, 1, 7, 59),
      ),
      isFalse,
    );
    expect(
      shouldDefaultAiReportToMonthly(
        year: 2026,
        month: 3,
        now: DateTime(2026, 4, 1, 7, 59),
      ),
      isFalse,
    );
  });

  test("month defaults to monthly from 8am on the next day", () {
    expect(
      isAiReportMonthClosed(year: 2026, month: 3, now: DateTime(2026, 4, 1, 8)),
      isTrue,
    );
    expect(
      shouldDefaultAiReportToMonthly(
        year: 2026,
        month: 3,
        now: DateTime(2026, 4, 1, 8),
      ),
      isTrue,
    );
  });
}
