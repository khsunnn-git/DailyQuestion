/// 월간 리포트는 그 달이 끝난 다음 날(1일) 오전 8시에 만든다.
/// 마지막 날 밤에 쓴 글까지 들어간다.
bool isAiReportMonthClosed({
  required int year,
  required int month,
  required DateTime now,
}) {
  final DateTime kstClock = DateTime(
    now.year,
    now.month,
    now.day,
    now.hour,
    now.minute,
    now.second,
    now.millisecond,
    now.microsecond,
  );
  final DateTime generationDateTime = DateTime(year, month + 1, 1, 8);
  return !kstClock.isBefore(generationDateTime);
}

bool shouldDefaultAiReportToMonthly({
  required int year,
  required int month,
  required DateTime now,
}) {
  return isAiReportMonthClosed(year: year, month: month, now: now);
}
