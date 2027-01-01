/// 오늘까지 이어진 연속 기록 일수.
///
/// 글을 쓴 시각이 아니라 질문 날짜로 세기 때문에, 빈 날의 질문에
/// 나중에 답하면 앞뒤 기록이 다시 이어진다.
/// 오늘 아직 쓰지 않았어도 어제까지 이어졌으면 유지하고,
/// 어제도 비어 있으면 0이다.
int consecutiveRecordDaysUntil({
  required Iterable<DateTime> recordedDays,
  required DateTime today,
}) {
  final Set<DateTime> days = recordedDays.map(_dayOnly).toSet();
  final DateTime todayOnly = _dayOnly(today);
  final DateTime yesterday = _previousDay(todayOnly);

  DateTime cursor;
  if (days.contains(todayOnly)) {
    cursor = todayOnly;
  } else if (days.contains(yesterday)) {
    cursor = yesterday;
  } else {
    return 0;
  }

  int streak = 0;
  while (days.contains(cursor)) {
    streak += 1;
    cursor = _previousDay(cursor);
  }
  return streak;
}

DateTime _dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime _previousDay(DateTime date) =>
    DateTime(date.year, date.month, date.day - 1);
