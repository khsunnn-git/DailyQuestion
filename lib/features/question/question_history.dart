import "../home/my_records_visibility.dart";
import "quarterly_questions.dart";
import "question_aliases.dart";
import "today_question_store.dart";

/// 같은 질문에 해마다 쓴 글을 오래된 해부터 한 개씩 모은다.
///
/// 날짜가 같아도 질문 문장이 다르면 다른 질문으로 본다. 질문 문장이 저장되지
/// 않은 예전 글만 날짜(월·일)로 찾는다. [baseDate]가 있는 해는 그날 쓴 글만 쓴다.
List<TodayQuestionRecord> sameQuestionRecordsByYear({
  required Iterable<TodayQuestionRecord> records,
  required String question,
  required DateTime baseDate,
}) {
  final String target = canonicalQuestionText(question);
  final bool quarterly = isQuarterlyQuestion(target);
  final Map<int, TodayQuestionRecord> byYear = <int, TodayQuestionRecord>{};
  final Map<int, int> distanceByYear = <int, int>{};

  for (final TodayQuestionRecord record in records) {
    final DateTime date = myRecordsDisplayDate(record);
    if (date.year > baseDate.year || record.answer.trim().isEmpty) {
      continue;
    }
    final bool sameDay =
        date.month == baseDate.month && date.day == baseDate.day;
    if (date.year == baseDate.year && !sameDay) {
      continue;
    }
    final String recorded = canonicalQuestionText(record.questionText);
    final bool sameQuestion = recorded.isEmpty ? sameDay : recorded == target;
    if (!sameQuestion && !(date.year == baseDate.year && sameDay)) {
      continue;
    }
    // 해가 바뀌어도 비교할 수 있도록 같은 해의 날짜로 옮겨 차이를 잰다.
    final int distance = DateTime.utc(baseDate.year, date.month, date.day)
        .difference(DateTime.utc(baseDate.year, baseDate.month, baseDate.day))
        .inDays
        .abs();
    if (quarterly && distance > 45) {
      continue;
    }
    final int? current = distanceByYear[date.year];
    if (current == null || distance < current) {
      byYear[date.year] = record;
      distanceByYear[date.year] = distance;
    }
  }

  final List<int> years = byYear.keys.toList()..sort();
  return years.map((int year) => byYear[year]!).toList(growable: false);
}

/// 분기 질문에 답할 때 꺼내 볼 수 있는 가장 최근 답.
TodayQuestionRecord? previousQuarterlyAnswer({
  required Iterable<TodayQuestionRecord> records,
  required String question,
  required DateTime date,
}) {
  final String target = canonicalQuestionText(question);
  if (!isQuarterlyQuestion(target)) {
    return null;
  }
  final DateTime day = DateTime(date.year, date.month, date.day);
  TodayQuestionRecord? latest;
  DateTime? latestDate;
  for (final TodayQuestionRecord record in records) {
    final DateTime recordDate = myRecordsDisplayDate(record);
    if (!recordDate.isBefore(day) ||
        record.answer.trim().isEmpty ||
        canonicalQuestionText(record.questionText) != target) {
      continue;
    }
    if (latestDate == null || recordDate.isAfter(latestDate)) {
      latest = record;
      latestDate = recordDate;
    }
  }
  return latest;
}
