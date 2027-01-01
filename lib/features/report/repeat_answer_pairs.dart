import "../home/my_records_visibility.dart";
import "../moderation/public_record_moderation.dart";
import "../question/question_aliases.dart";
import "../question/quarterly_questions.dart";
import "../question/similar_questions.dart";
import "../question/today_question_store.dart";

/// 시기를 두고 쓴 두 대답.
class RepeatAnswerPair {
  const RepeatAnswerPair({
    required this.before,
    required this.after,
    required this.manualTopic,
    required this.allowNote,
    this.groupLabel,
  });

  final TodayQuestionRecord before;
  final TodayQuestionRecord after;

  /// '맞아요'를 눌렀을 때 저장할 주제.
  final String manualTopic;

  /// 지금 마음과 고민은 문장과 버튼 없이 대답만 보여준다.
  final bool allowNote;

  /// 비슷한 질문 묶음의 이름. 같은 질문이면 null.
  final String? groupLabel;

  DateTime get beforeDate => myRecordsDisplayDate(before);
  DateTime get afterDate => myRecordsDisplayDate(after);
  String get id => "${_dateKey(beforeDate)}-${_dateKey(afterDate)}";
}

/// 보여주는 순서와 저장할 주제. 마음과 고민은 주제가 없다.
const List<(String question, String? topic)> _quarterlyPriority =
    <(String, String?)>[
      ("요즘 잘하고 있다고 느끼는 건?", "내가 가진 힘"),
      ("최근 고민이 조금 풀린 일이 있나요?", "힘이 되는 방법"),
      ("요즘 나에게 필요한 건?", "소중한 것"),
      ("지금 내 마음은 어떤가요?", null),
      ("요즘 혼자 오래 생각하는 일이 있나요?", null),
    ];

/// 리포트 기간에 맞는 비교 묶음.
///
/// - 주간: 이번 주 질문과 비슷한 질문에 예전에 쓴 대답 1개.
/// - 분기: 지난 분기와 이번 분기에 모두 답한 분기 질문 최대 2개.
/// - 연간: 그 해에 다시 답한 질문 1개.
/// - 월간: 쓰지 않는다.
List<RepeatAnswerPair> buildRepeatAnswerPairs({
  required Iterable<TodayQuestionRecord> records,
  required String period,
  required DateTime startDate,
  required DateTime endDate,
}) {
  final List<TodayQuestionRecord> usable =
      records
          .where(
            (TodayQuestionRecord record) =>
                record.answer.trim().isNotEmpty &&
                !PublicRecordModeration.containsHighRiskExpression(
                  record.answer,
                ),
          )
          .toList()
        ..sort(
          (TodayQuestionRecord a, TodayQuestionRecord b) =>
              myRecordsDisplayDate(a).compareTo(myRecordsDisplayDate(b)),
        );

  switch (period) {
    case "weekly":
      return _similarPairs(
        usable,
        earliest: null,
        startDate: startDate,
        endDate: endDate,
        minimumGapDays: 14,
      );
    case "quarterly":
      final DateTime previousStart = DateTime(
        startDate.year,
        startDate.month - 3,
      );
      final List<RepeatAnswerPair> pairs = _quarterlyPairs(
        usable,
        beforeFrom: previousStart,
        beforeTo: DateTime(startDate.year, startDate.month, 0),
        afterFrom: startDate,
        afterTo: endDate,
      ).take(2).toList(growable: false);
      return pairs.isNotEmpty
          ? pairs
          : _similarPairs(
              usable,
              earliest: previousStart,
              startDate: startDate,
              endDate: endDate,
              minimumGapDays: 30,
            );
    case "yearly":
      final DateTime middle = DateTime(startDate.year, 7);
      final List<RepeatAnswerPair> pairs = _quarterlyPairs(
        usable,
        beforeFrom: startDate,
        beforeTo: DateTime(startDate.year, 6, 30),
        afterFrom: middle,
        afterTo: endDate,
        earliestBefore: true,
      ).take(1).toList(growable: false);
      return pairs.isNotEmpty
          ? pairs
          : _similarPairs(
              usable,
              earliest: startDate,
              startDate: middle,
              endDate: endDate,
              minimumGapDays: 60,
            );
  }
  return const <RepeatAnswerPair>[];
}

Iterable<RepeatAnswerPair> _quarterlyPairs(
  List<TodayQuestionRecord> records, {
  required DateTime beforeFrom,
  required DateTime beforeTo,
  required DateTime afterFrom,
  required DateTime afterTo,
  bool earliestBefore = false,
}) sync* {
  for (final (String question, String? topic) in _quarterlyPriority) {
    final List<TodayQuestionRecord> same = records
        .where(
          (TodayQuestionRecord record) =>
              canonicalQuestionText(record.questionText) == question,
        )
        .toList(growable: false);
    final List<TodayQuestionRecord> before = _inRange(
      same,
      beforeFrom,
      beforeTo,
    );
    final List<TodayQuestionRecord> after = _inRange(same, afterFrom, afterTo);
    if (before.isEmpty || after.isEmpty) {
      continue;
    }
    yield RepeatAnswerPair(
      before: earliestBefore ? before.first : before.last,
      after: after.last,
      manualTopic: topic ?? "",
      allowNote: topic != null,
    );
  }
}

List<RepeatAnswerPair> _similarPairs(
  List<TodayQuestionRecord> records, {
  required DateTime? earliest,
  required DateTime startDate,
  required DateTime endDate,
  required int minimumGapDays,
}) {
  for (final TodayQuestionRecord after in _inRange(
    records,
    startDate,
    endDate,
  ).reversed) {
    final SimilarQuestionGroup? group = similarQuestionGroupOf(
      after.questionText,
    );
    if (group == null || isQuarterlyQuestion(after.questionText)) {
      continue;
    }
    final DateTime afterDate = myRecordsDisplayDate(after);
    final DateTime latestBefore = DateTime(
      afterDate.year,
      afterDate.month,
      afterDate.day - minimumGapDays,
    );
    for (final TodayQuestionRecord before in records.reversed) {
      final DateTime date = myRecordsDisplayDate(before);
      if (date.isAfter(latestBefore) ||
          (earliest != null && date.isBefore(earliest)) ||
          similarQuestionGroupOf(before.questionText) != group) {
        continue;
      }
      return <RepeatAnswerPair>[
        RepeatAnswerPair(
          before: before,
          after: after,
          manualTopic: group.manualTopic,
          allowNote: true,
          groupLabel: group.label,
        ),
      ];
    }
  }
  return const <RepeatAnswerPair>[];
}

List<TodayQuestionRecord> _inRange(
  List<TodayQuestionRecord> records,
  DateTime from,
  DateTime to,
) {
  return records
      .where((TodayQuestionRecord record) {
        final DateTime date = myRecordsDisplayDate(record);
        return !date.isBefore(from) && !date.isAfter(to);
      })
      .toList(growable: false);
}

String _dateKey(DateTime date) {
  return "${date.year}"
      "${date.month.toString().padLeft(2, "0")}"
      "${date.day.toString().padLeft(2, "0")}";
}
