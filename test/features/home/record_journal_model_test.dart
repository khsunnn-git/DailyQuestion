import "package:dailyquestion/features/home/record_journal_model.dart";
import "package:dailyquestion/features/question/today_question_store.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  TodayQuestionRecord record(
    int month,
    int day, {
    int year = 2026,
    String answer = "짧은 글",
    List<String> tags = const <String>[],
  }) {
    return TodayQuestionRecord(
      createdAt: DateTime.utc(year, month, day, 3),
      answer: answer,
      author: "나의 기록",
      bucketTags: tags,
    );
  }

  test("groups by month, newest first, with blank days", () {
    final List<JournalMonth> months = buildJournalMonths(
      records: <TodayQuestionRecord>[
        record(12, 31),
        record(12, 29, answer: "이 달에 제일 길게 쓴 글이에요"),
        record(11, 30),
      ],
      today: DateTime(2027),
    );
    expect(
      months.map((JournalMonth m) => "${m.year}-${m.month}"),
      <String>["2026-12", "2026-11"],
    );
    final JournalMonth december = months.first;
    expect(december.recordedDayCount, 2);
    expect(december.longestDay, 29);
    expect(december.items[0], isA<JournalRecordItem>());
    final JournalBlankItem single = december.items[1] as JournalBlankItem;
    expect(single.isRange, isFalse);
    expect(single.to, DateTime(2026, 12, 30));
    final JournalBlankItem range = december.items[3] as JournalBlankItem;
    expect(range.from, DateTime(2026, 12));
    expect(range.to, DateTime(2026, 12, 28));
  });

  test("does not show today or days before the start as blank", () {
    final List<JournalMonth> months = buildJournalMonths(
      records: <TodayQuestionRecord>[record(1, 4, year: 2027)],
      today: DateTime(2027, 1, 5),
    );
    expect(months.single.items, hasLength(1));
    expect(months.single.longestDay, isNull);
  });

  test("filters by good mood and bucket list", () {
    final List<TodayQuestionRecord> records = <TodayQuestionRecord>[
      record(12, 30, tags: <String>["속초 가기"]),
      record(12, 29),
      record(12, 28),
    ];
    List<JournalItem> itemsFor(JournalFilter filter) => buildJournalMonths(
      records: records,
      today: DateTime(2026, 12, 31),
      filter: filter,
      moodByDateKey: <String, int>{"20261229": 1, "20261228": 2},
    ).expand((JournalMonth m) => m.items).toList();

    expect(itemsFor(JournalFilter.bucket), hasLength(1));
    final JournalItem good = itemsFor(JournalFilter.goodMood).single;
    expect((good as JournalRecordItem).date, DateTime(2026, 12, 29));
  });
}
