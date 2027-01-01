import "package:dailyquestion/features/question/today_question_store.dart";
import "package:dailyquestion/features/report/report_source_signature.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  TodayQuestionRecord record(int day, String answer) {
    return TodayQuestionRecord(
      createdAt: DateTime.utc(2027, 1, day, 3),
      answer: answer,
      author: "나의 기록",
    );
  }

  String signature(List<TodayQuestionRecord> records) {
    return reportSourceSignature(
      records: records,
      startDate: DateTime(2027, 1, 4),
      endDate: DateTime(2027, 1, 10),
    );
  }

  test("changes when a blank day in the period is filled later", () {
    final List<TodayQuestionRecord> before = <TodayQuestionRecord>[
      record(4, "산책"),
      record(6, "커피"),
    ];
    expect(
      signature(<TodayQuestionRecord>[...before, record(5, "낮잠")]),
      isNot(signature(before)),
    );
  });

  test("changes when an answer is edited or deleted", () {
    final String before = signature(<TodayQuestionRecord>[
      record(4, "산책"),
      record(6, "커피"),
    ]);
    expect(
      signature(<TodayQuestionRecord>[record(4, "산책"), record(6, "녹차")]),
      isNot(before),
    );
    expect(signature(<TodayQuestionRecord>[record(4, "산책")]), isNot(before));
  });

  test("stays the same for records outside the period or another order", () {
    final String before = signature(<TodayQuestionRecord>[
      record(4, "산책"),
      record(6, "커피"),
    ]);
    expect(
      signature(<TodayQuestionRecord>[
        record(6, "커피"),
        record(11, "다음 주 글"),
        record(4, "산책"),
        record(3, "지난주 글"),
      ]),
      before,
    );
  });

  test("matches reports saved before signatures were stored", () {
    final String before = signature(<TodayQuestionRecord>[
      record(4, "산책"),
      record(6, "커피"),
    ]);
    expect(
      reportSourceSignatureFromDays(<Map<String, Object?>>[
        <String, Object?>{"date_key": "20270104", "answer": "산책"},
        <String, Object?>{"date_key": "20270105", "answer": null},
        <String, Object?>{"date_key": "20270106", "answer": "커피"},
      ]),
      before,
    );
  });
}
