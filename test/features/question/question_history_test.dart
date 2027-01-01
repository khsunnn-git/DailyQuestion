import "package:dailyquestion/features/question/quarterly_questions.dart";
import "package:dailyquestion/features/question/question_history.dart";
import "package:dailyquestion/features/question/today_question_store.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  TodayQuestionRecord record(DateTime date, String answer, String? question) {
    return TodayQuestionRecord(
      createdAt: DateTime.utc(date.year, date.month, date.day, 3),
      answer: answer,
      author: "나의 기록",
      questionText: question,
    );
  }

  test("pairs only answers to the same question", () {
    final List<TodayQuestionRecord> result = sameQuestionRecordsByYear(
      records: <TodayQuestionRecord>[
        record(DateTime(2027, 3, 1), "올해 글", "좋아하는 봄 간식은?"),
        record(DateTime(2026, 3, 1), "다른 질문의 글", "기억에 남는 여행은?"),
        record(DateTime(2026, 3, 8), "작년 글", "좋아하는\n봄 간식은?"),
        record(DateTime(2025, 3, 1), "질문이 없는 예전 글", null),
      ],
      question: "좋아하는 봄 간식은?",
      baseDate: DateTime(2027, 3, 1),
    );
    expect(
      result.map((TodayQuestionRecord r) => r.answer),
      <String>["질문이 없는 예전 글", "작년 글", "올해 글"],
    );
  });

  test("compares quarterly questions within the same quarter only", () {
    const String question = "요즘 잘하고 있다고 느끼는 건?";
    final List<TodayQuestionRecord> result = sameQuestionRecordsByYear(
      records: <TodayQuestionRecord>[
        record(DateTime(2027, 1, 12), "1월 글", question),
        record(DateTime(2027, 4, 4), "4월 글", question),
        record(DateTime(2028, 4, 4), "내년 4월 글", question),
      ],
      question: question,
      baseDate: DateTime(2028, 4, 4),
    );
    expect(
      result.map((TodayQuestionRecord r) => r.answer),
      <String>["4월 글", "내년 4월 글"],
    );
  });

  test("finds the latest earlier answer to a quarterly question", () {
    const String question = "요즘 잘하고 있다고\n느끼는 건?";
    final List<TodayQuestionRecord> records = <TodayQuestionRecord>[
      record(DateTime(2027, 1, 12), "1월 글", question),
      record(DateTime(2027, 4, 4), "4월 글", question),
      record(DateTime(2027, 7, 5), "다른 글", "좋아하는 여름 간식은?"),
    ];
    expect(
      previousQuarterlyAnswer(
        records: records,
        question: question,
        date: DateTime(2027, 7, 6),
      )?.answer,
      "4월 글",
    );
    expect(
      previousQuarterlyAnswer(
        records: records,
        question: "좋아하는 여름 간식은?",
        date: DateTime(2027, 8, 1),
      ),
      isNull,
    );
  });

  test("knows when the question comes back", () {
    expect(
      nextSameQuestionDate(
        question: "요즘 나에게 필요한 건?",
        today: DateTime(2027, 11, 20),
      ),
      DateTime(2028, 2, 19),
    );
    expect(
      nextSameQuestionDate(
        question: "새해의 소망이 있다면?",
        today: DateTime(2027),
      ),
      DateTime(2028),
    );
  });
}
