/// 한 달은 주, 한 해는 계절로 나눈 칸 이름. 서버(report_v2.js)와 같은 규칙을 쓴다.
String reportBucketKey({required String period, required String dateKey}) {
  if (dateKey.length != 8) {
    return "";
  }
  if (period == "monthly") {
    final int day = int.tryParse(dateKey.substring(6)) ?? 1;
    return "${((day + 6) ~/ 7).clamp(1, 4)}주";
  }
  return switch (int.tryParse(dateKey.substring(4, 6)) ?? 1) {
    >= 3 && <= 5 => "봄",
    >= 6 && <= 8 => "여름",
    >= 9 && <= 11 => "가을",
    _ => "겨울",
  };
}

/// 칸마다 가장 많이 고른 기분(0~4). 같은 수면 더 좋은 기분을 쓴다.
Map<String, int> mostChosenMoodByBucket({
  required String period,
  required List<Map<String, Object?>> days,
}) {
  final Map<String, List<int>> counts = <String, List<int>>{};
  for (final Map<String, Object?> day in days) {
    final Object? dateKey = day["date_key"];
    final Object? score = day["mood_score"];
    if (dateKey is! String || score is! num || score < 1 || score > 5) {
      continue;
    }
    final String key = reportBucketKey(period: period, dateKey: dateKey);
    (counts[key] ??= List<int>.filled(5, 0))[5 - score.round()] += 1;
  }
  return counts.map((String key, List<int> values) {
    int best = 0;
    for (int index = 1; index < values.length; index++) {
      if (values[index] > values[best]) {
        best = index;
      }
    }
    return MapEntry<String, int>(key, best);
  });
}
