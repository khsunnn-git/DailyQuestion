import "../question/today_question_store.dart";
import "my_records_visibility.dart";

enum JournalFilter {
  all("전체"),
  goodMood("기분 좋은 날"),
  bucket("버킷리스트");

  const JournalFilter(this.label);

  final String label;
}

sealed class JournalItem {
  const JournalItem();
}

class JournalRecordItem extends JournalItem {
  const JournalRecordItem({required this.date, required this.record});

  final DateTime date;
  final TodayQuestionRecord record;
}

/// 비어 있는 날. 연속 3일 이상이면 [from]부터 [to]까지 한 장으로 묶는다.
class JournalBlankItem extends JournalItem {
  const JournalBlankItem({required this.from, required this.to});

  final DateTime from;
  final DateTime to;

  bool get isRange => from != to;
}

class JournalMonth {
  const JournalMonth({
    required this.year,
    required this.month,
    required this.recordedDayCount,
    required this.longestDay,
    required this.items,
  });

  final int year;
  final int month;
  final int recordedDayCount;

  /// 제일 길게 쓴 날. 쓴 날이 하루뿐이면 null.
  final int? longestDay;
  final List<JournalItem> items;
}

String journalDateKey(DateTime date) {
  final String month = date.month.toString().padLeft(2, "0");
  final String day = date.day.toString().padLeft(2, "0");
  return "${date.year}$month$day";
}

List<String> bucketTagsOf(TodayQuestionRecord record) {
  if (record.bucketTags.isNotEmpty) {
    return record.bucketTags;
  }
  final String tag = record.bucketTag?.trim() ?? "";
  return tag.isEmpty ? const <String>[] : <String>[tag];
}

/// 날짜별로 가장 최근에 저장한 글 하나.
Map<DateTime, TodayQuestionRecord> recordsByDate(
  Iterable<TodayQuestionRecord> records,
) {
  final Map<DateTime, TodayQuestionRecord> result =
      <DateTime, TodayQuestionRecord>{};
  for (final TodayQuestionRecord record in records) {
    final DateTime date = myRecordsDisplayDate(record);
    final TodayQuestionRecord? existing = result[date];
    if (existing == null || record.createdAt.isAfter(existing.createdAt)) {
      result[date] = record;
    }
  }
  return result;
}

/// 글과 빈 날을 최신순으로, 달마다 묶는다. 빈 날은 '전체'에서만 보여준다.
List<JournalMonth> buildJournalMonths({
  required Iterable<TodayQuestionRecord> records,
  required DateTime today,
  DateTime? startDate,
  JournalFilter filter = JournalFilter.all,
  Map<String, int> moodByDateKey = const <String, int>{},
}) {
  final Map<DateTime, TodayQuestionRecord> byDate = recordsByDate(records);
  final DateTime todayOnly = DateTime(today.year, today.month, today.day);
  DateTime start = startDate == null
      ? todayOnly
      : DateTime(startDate.year, startDate.month, startDate.day);
  for (final DateTime date in byDate.keys) {
    if (date.isBefore(start)) {
      start = date;
    }
  }

  final List<JournalMonth> months = <JournalMonth>[];
  DateTime monthStart = DateTime(todayOnly.year, todayOnly.month);
  final DateTime firstMonth = DateTime(start.year, start.month);
  while (!monthStart.isBefore(firstMonth)) {
    final JournalMonth month = _buildMonth(
      monthStart: monthStart,
      byDate: byDate,
      today: todayOnly,
      start: start,
      filter: filter,
      moodByDateKey: moodByDateKey,
    );
    if (month.items.isNotEmpty) {
      months.add(month);
    }
    monthStart = DateTime(monthStart.year, monthStart.month - 1);
  }
  return months;
}

JournalMonth _buildMonth({
  required DateTime monthStart,
  required Map<DateTime, TodayQuestionRecord> byDate,
  required DateTime today,
  required DateTime start,
  required JournalFilter filter,
  required Map<String, int> moodByDateKey,
}) {
  final List<JournalItem> items = <JournalItem>[];
  final List<DateTime> blanks = <DateTime>[];
  int recordedDayCount = 0;
  int longestLength = -1;
  int? longestDay;

  // 최신 날부터 내려가므로 blanks의 첫 값이 가장 최근이다.
  void flushBlanks() {
    if (blanks.length >= 3) {
      items.add(JournalBlankItem(from: blanks.last, to: blanks.first));
    } else {
      for (final DateTime day in blanks) {
        items.add(JournalBlankItem(from: day, to: day));
      }
    }
    blanks.clear();
  }

  final int lastDay = DateTime(monthStart.year, monthStart.month + 1, 0).day;
  for (int day = lastDay; day >= 1; day--) {
    final DateTime date = DateTime(monthStart.year, monthStart.month, day);
    final TodayQuestionRecord? record = byDate[date];
    if (record != null) {
      flushBlanks();
      recordedDayCount += 1;
      final int length = record.answer.trim().length;
      if (length > longestLength) {
        longestLength = length;
        longestDay = day;
      }
      if (_matches(filter, record, moodByDateKey[journalDateKey(date)])) {
        items.add(JournalRecordItem(date: date, record: record));
      }
      continue;
    }
    if (filter == JournalFilter.all &&
        date.isBefore(today) &&
        !date.isBefore(start)) {
      blanks.add(date);
    }
  }
  flushBlanks();

  return JournalMonth(
    year: monthStart.year,
    month: monthStart.month,
    recordedDayCount: recordedDayCount,
    longestDay: recordedDayCount > 1 ? longestDay : null,
    items: items,
  );
}

bool _matches(JournalFilter filter, TodayQuestionRecord record, int? mood) {
  return switch (filter) {
    JournalFilter.all => true,
    // 기분 5단계 중 위 2단계.
    JournalFilter.goodMood => mood != null && mood <= 1,
    JournalFilter.bucket => bucketTagsOf(record).isNotEmpty,
  };
}
