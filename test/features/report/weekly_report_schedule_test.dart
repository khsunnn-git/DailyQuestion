import "package:dailyquestion/features/report/weekly_report_schedule.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  group("currentWeeklyReportWindow", () {
    test("keeps previous slot before Sunday 8am KST", () {
      final WeeklyReportWindow window = currentWeeklyReportWindow(
        now: DateTime.utc(2026, 3, 14, 22, 59),
      );

      expect(window.slotAnchor, DateTime(2026, 3, 8, 8));
      expect(window.startDate, DateTime(2026, 3, 1));
      expect(window.endDate, DateTime(2026, 3, 7));
      expect(window.summaryTitle, "03.01 - 03.07 요약");
    });

    test("switches to new slot from Sunday 8am KST", () {
      final WeeklyReportWindow window = currentWeeklyReportWindow(
        now: DateTime.utc(2026, 3, 14, 23, 1),
      );

      expect(window.slotAnchor, DateTime(2026, 3, 15, 8));
      expect(window.startDate, DateTime(2026, 3, 8));
      expect(window.endDate, DateTime(2026, 3, 14));
      expect(window.summaryTitle, "03.08 - 03.14 요약");
    });
  });

  test("resolves a weekly window from an arbitrary recorded date", () {
    final WeeklyReportWindow window = weeklyReportWindowForDate(
      DateTime(2026, 4, 22),
    );

    expect(window.slotAnchor, DateTime(2026, 4, 26, 8));
    expect(window.startDate, DateTime(2026, 4, 19));
    expect(window.endDate, DateTime(2026, 4, 25));
  });

  test("limits monthly weekly windows to five slots", () {
    final List<WeeklyReportWindow> windows = weeklyReportWindowsForMonth(
      year: 2021,
      month: 5,
    );

    expect(windows.length, 5);
    expect(windows.first.startDate, DateTime(2021, 4, 25));
    expect(windows.last.startDate, DateTime(2021, 5, 23));
    expect(windows.last.endDate, DateTime(2021, 5, 29));
  });

  group("Monday weeks from 2027-02-01", () {
    test("covers Monday to Sunday and is made on Monday 8am", () {
      final WeeklyReportWindow window = weeklyReportWindowForDate(
        DateTime(2027, 2, 14),
      );
      expect(window.startDate, DateTime(2027, 2, 8));
      expect(window.endDate, DateTime(2027, 2, 14));
      expect(window.slotAnchor, DateTime(2027, 2, 15, 8));
    });

    test("leaves no day out when the rule changes", () {
      for (int offset = 0; offset < 60; offset++) {
        final DateTime day = DateTime(2027, 1, 1 + offset);
        final WeeklyReportWindow window = weeklyReportWindowForDate(day);
        expect(window.startDate.isAfter(day), isFalse, reason: "$day");
        expect(window.endDate.isBefore(day), isFalse, reason: "$day");
      }
      final WeeklyReportWindow last = weeklyReportWindowForDate(
        DateTime(2027, 1, 31),
      );
      expect(last.startDate, DateTime(2027, 1, 24));
      expect(last.slotAnchor, DateTime(2027, 2, 1, 8));
    });

    test("puts a week in the month of its Thursday", () {
      final List<WeeklyReportWindow> april = weeklyReportWindowsForMonth(
        year: 2027,
        month: 4,
      );
      expect(april.first.startDate, DateTime(2027, 3, 29));
      expect(april.last.startDate, DateTime(2027, 4, 26));
      expect(april, hasLength(5));
      final List<WeeklyReportWindow> february = weeklyReportWindowsForMonth(
        year: 2027,
        month: 2,
      );
      expect(february.first.startDate, DateTime(2027, 2, 1));
      expect(february, hasLength(4));
    });

    test("finds the latest finished week", () {
      expect(
        currentWeeklyReportWindow(
          now: DateTime.utc(2027, 2, 14, 22, 59),
        ).endDate,
        DateTime(2027, 2, 7),
      );
      expect(
        currentWeeklyReportWindow(now: DateTime.utc(2027, 2, 14, 23)).endDate,
        DateTime(2027, 2, 14),
      );
    });
  });

  test("finds when the next weekly report comes out", () {
    expect(nextWeeklyReportAt(DateTime(2027, 1, 20)), DateTime(2027, 1, 24, 8));
    expect(
      nextWeeklyReportAt(DateTime(2027, 1, 24, 7)),
      DateTime(2027, 1, 24, 8),
    );
    expect(
      nextWeeklyReportAt(DateTime(2027, 1, 24, 8)),
      DateTime(2027, 2, 1, 8),
    );
    expect(nextWeeklyReportAt(DateTime(2027, 2, 3)), DateTime(2027, 2, 8, 8));
  });
}
