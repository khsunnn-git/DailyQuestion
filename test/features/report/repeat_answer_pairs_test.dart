import "package:dailyquestion/features/question/today_question_store.dart";
import "package:dailyquestion/features/report/repeat_answer_pairs.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  TodayQuestionRecord record(DateTime date, String question, String answer) {
    return TodayQuestionRecord(
      createdAt: DateTime.utc(date.year, date.month, date.day, 3),
      answer: answer,
      author: "나의 기록",
      questionText: question,
    );
  }

  const String doingWell = "요즘 잘하고 있다고 느끼는 건?";
  const String mind = "지금 내 마음은 어떤가요?";

  List<RepeatAnswerPair> pairs(
    String period,
    DateTime start,
    DateTime end,
    List<TodayQuestionRecord> records,
  ) {
    return buildRepeatAnswerPairs(
      records: records,
      period: period,
      startDate: start,
      endDate: end,
    );
  }

  test("quarterly compares the same question with the previous quarter", () {
    final List<RepeatAnswerPair> result = pairs(
      "quarterly",
      DateTime(2027, 4),
      DateTime(2027, 6, 30),
      <TodayQuestionRecord>[
        record(DateTime(2027, 1, 26), mind, "심심하다"),
        record(DateTime(2027, 1, 12), doingWell, "물 마시기"),
        record(DateTime(2027, 4, 14), mind, "들떠 있음"),
        record(DateTime(2027, 4, 4), doingWell, "한 정거장 걷기"),
      ],
    );
    expect(result, hasLength(2));
    expect(result.first.before.answer, "물 마시기");
    expect(result.first.allowNote, isTrue);
    expect(result.last.allowNote, isFalse);
  });

  test("weekly finds an earlier answer to a similar question", () {
    final List<RepeatAnswerPair> result = pairs(
      "weekly",
      DateTime(2027, 9, 20),
      DateTime(2027, 9, 26),
      <TodayQuestionRecord>[
        record(DateTime(2027, 1, 14), "가장 좋아하는 음식은 무엇인가요?", "떡볶이"),
        record(DateTime(2027, 9, 26), "평생 딱 하나의 음식만 먹을 수 있다면?", "김치찌개"),
      ],
    );
    expect(result.single.before.answer, "떡볶이");
    expect(result.single.groupLabel, "좋아하는 음식을");
  });

  test("never uses answers that need the care notice", () {
    final List<RepeatAnswerPair> result = pairs(
      "quarterly",
      DateTime(2027, 4),
      DateTime(2027, 6, 30),
      <TodayQuestionRecord>[
        record(DateTime(2027, 1, 12), doingWell, "죽고 싶다"),
        record(DateTime(2027, 4, 4), doingWell, "걷기"),
      ],
    );
    expect(result, isEmpty);
  });
}
