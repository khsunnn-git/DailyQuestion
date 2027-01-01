import "../../core/kst_date_time.dart";
import "../question/today_question_store.dart";

/// 리포트가 어떤 답변으로 만들어졌는지 나타내는 짧은 값.
///
/// 지난 기간의 빈 날을 나중에 채우거나 답변을 고치면 값이 달라진다.
/// 저장해 둔 리포트의 값과 다를 때만 리포트를 다시 만든다.
String reportSourceSignature({
  required Iterable<TodayQuestionRecord> records,
  required DateTime startDate,
  required DateTime endDate,
}) {
  final String startKey = _dateKey(startDate);
  final String endKey = _dateKey(endDate);
  final Map<String, TodayQuestionRecord> latestByDate =
      <String, TodayQuestionRecord>{};
  for (final TodayQuestionRecord record in records) {
    final String key = kstDateKeyFromDateTime(record.createdAt);
    if (key.compareTo(startKey) < 0 || key.compareTo(endKey) > 0) {
      continue;
    }
    final TodayQuestionRecord? existing = latestByDate[key];
    if (existing == null || record.createdAt.isAfter(existing.createdAt)) {
      latestByDate[key] = record;
    }
  }
  return _signatureOf(
    latestByDate.map(
      (String key, TodayQuestionRecord record) =>
          MapEntry<String, String>(key, record.answer),
    ),
  );
}

/// 값을 저장하기 전에 만들어진 리포트는 보낸 내용(days)으로 계산한다.
String reportSourceSignatureFromDays(List<Map<String, Object?>> days) {
  final Map<String, String> answers = <String, String>{};
  for (final Map<String, Object?> day in days) {
    final Object? key = day["date_key"];
    final Object? answer = day["answer"];
    if (key is String && answer is String) {
      answers[key] = answer;
    }
  }
  return _signatureOf(answers);
}

String _signatureOf(Map<String, String> answers) {
  final List<String> keys =
      answers.keys
          .where((String key) => answers[key]!.trim().isNotEmpty)
          .toList()
        ..sort();
  int hash = 7;
  for (final String key in keys) {
    for (final int unit in "$key:${answers[key]!.trim()}\n".codeUnits) {
      hash = (hash * 31 + unit) % 4294967291;
    }
  }
  return "${keys.length}-$hash";
}

String _dateKey(DateTime date) {
  final String month = date.month.toString().padLeft(2, "0");
  final String day = date.day.toString().padLeft(2, "0");
  return "${date.year}$month$day";
}
