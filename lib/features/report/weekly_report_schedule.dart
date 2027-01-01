import "../../core/kst_date_time.dart";

class WeeklyReportWindow {
  const WeeklyReportWindow({
    required this.slotAnchor,
    required this.referenceDate,
    required this.startDate,
    required this.endDate,
  });

  final DateTime slotAnchor;
  final DateTime referenceDate;
  final DateTime startDate;
  final DateTime endDate;

  DateTime get currentProgressStartDate =>
      DateTime(slotAnchor.year, slotAnchor.month, slotAnchor.day);

  DateTime get nextGenerationDateTime =>
      weeklyReportWindowForDate(currentProgressStartDate).slotAnchor;

  String get slotKey => kstDateKeyFromDateTime(slotAnchor);

  String get summaryTitle {
    final String startMonth = startDate.month.toString().padLeft(2, "0");
    final String startDay = startDate.day.toString().padLeft(2, "0");
    final String endMonth = endDate.month.toString().padLeft(2, "0");
    final String endDay = endDate.day.toString().padLeft(2, "0");
    return "$startMonth.$startDay - $endMonth.$endDay 요약";
  }
}

/// 리포트를 월요일 오전 8시에, 월요일부터 일요일까지의 글로 만들기 시작하는 날.
///
/// 이날 전에는 일요일 오전 8시에, 일요일부터 토요일까지의 글로 만들었다.
/// 이미 만든 지난 리포트를 다시 만들지 않도록 예전 기준을 그대로 남겨 둔다.
final DateTime weeklyReportMondayStart = DateTime(2027, 2, 1);

/// 다음 주간 리포트가 나오는 때. 알림을 맞출 때 쓴다.
DateTime nextWeeklyReportAt(DateTime now) {
  DateTime nextOn(int weekday) {
    final DateTime slot = DateTime(
      now.year,
      now.month,
      now.day + (weekday - now.weekday) % 7,
      8,
    );
    final DateTime clock = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
      now.second,
    );
    return slot.isAfter(clock)
        ? slot
        : DateTime(slot.year, slot.month, slot.day + 7, 8);
  }

  final DateTime sunday = nextOn(DateTime.sunday);
  // 바뀌기 전날인 일요일에는 리포트가 나오지 않는다.
  final DateTime lastSunday = DateTime(
    weeklyReportMondayStart.year,
    weeklyReportMondayStart.month,
    weeklyReportMondayStart.day - 1,
  );
  if (sunday.isBefore(lastSunday)) {
    return sunday;
  }
  final DateTime monday = nextOn(DateTime.monday);
  return monday.isBefore(weeklyReportMondayStart)
      ? weeklyReportMondayStart.add(const Duration(hours: 8))
      : monday;
}

bool _usesMondayWeek(DateTime date) => !date.isBefore(weeklyReportMondayStart);

WeeklyReportWindow weeklyReportWindowForSlotAnchor(DateTime slotAnchor) {
  final DateTime anchorDay = DateTime(
    slotAnchor.year,
    slotAnchor.month,
    slotAnchor.day,
  );
  final DateTime normalizedSlotAnchor = DateTime(
    slotAnchor.year,
    slotAnchor.month,
    slotAnchor.day,
    slotAnchor.hour == 0 ? 8 : slotAnchor.hour,
    slotAnchor.minute,
    slotAnchor.second,
    slotAnchor.millisecond,
    slotAnchor.microsecond,
  );
  // 기준이 바뀌는 첫 주에는 사이에 낀 일요일 하루를 더해 8일로 만든다.
  final int length = anchorDay == weeklyReportMondayStart ? 8 : 7;
  final DateTime endDate = _addDays(anchorDay, -1);
  return WeeklyReportWindow(
    slotAnchor: normalizedSlotAnchor,
    referenceDate: endDate,
    startDate: _addDays(anchorDay, -length),
    endDate: endDate,
  );
}

/// [date]에 쓴 글이 들어가는 주.
WeeklyReportWindow weeklyReportWindowForDate(DateTime date) {
  final DateTime day = DateTime(date.year, date.month, date.day);
  if (_usesMondayWeek(day)) {
    return weeklyReportWindowForSlotAnchor(_addDays(day, 8 - day.weekday));
  }
  final DateTime anchor = _addDays(
    day,
    DateTime.daysPerWeek - day.weekday % DateTime.daysPerWeek,
  );
  // 바뀌기 직전 일요일에 만들던 리포트는 월요일로 하루 미룬다.
  return weeklyReportWindowForSlotAnchor(
    _addDays(anchor, 1).isBefore(weeklyReportMondayStart)
        ? anchor
        : weeklyReportMondayStart,
  );
}

/// 한 달에 보여줄 주간 리포트. 월요일 기준에서는 목요일이 있는 달에 넣는다.
List<WeeklyReportWindow> weeklyReportWindowsForMonth({
  required int year,
  required int month,
}) {
  final List<WeeklyReportWindow> windows = <WeeklyReportWindow>[];
  final DateTime monthStart = DateTime(year, month, 1);
  final DateTime monthEnd = DateTime(year, month + 1, 0);

  if (_usesMondayWeek(monthStart)) {
    DateTime monday = _addDays(monthStart, 1 - monthStart.weekday);
    while (!monday.isAfter(monthEnd)) {
      if (_addDays(monday, 3).month == month && _usesMondayWeek(monday)) {
        windows.add(weeklyReportWindowForSlotAnchor(_addDays(monday, 7)));
      }
      monday = _addDays(monday, 7);
    }
    return windows;
  }

  DateTime weekStart = _addDays(
    monthStart,
    -(monthStart.weekday % DateTime.daysPerWeek),
  );
  while (!weekStart.isAfter(monthEnd) && windows.length < 5) {
    windows.add(weeklyReportWindowForDate(weekStart));
    weekStart = _addDays(weekStart, 7);
  }
  return windows;
}

/// 지금까지 만들어진 리포트 중 가장 최근 주.
WeeklyReportWindow currentWeeklyReportWindow({DateTime? now}) {
  final DateTime kstNow = _asKstClock(now ?? DateTime.now());
  DateTime day = DateTime(kstNow.year, kstNow.month, kstNow.day);
  WeeklyReportWindow window = weeklyReportWindowForDate(day);
  while (kstNow.isBefore(window.slotAnchor)) {
    day = _addDays(window.startDate, -1);
    window = weeklyReportWindowForDate(day);
  }
  return window;
}

DateTime _addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

DateTime _asKstClock(DateTime dateTime) {
  final DateTime kst = toKst(dateTime);
  return DateTime(
    kst.year,
    kst.month,
    kst.day,
    kst.hour,
    kst.minute,
    kst.second,
    kst.millisecond,
    kst.microsecond,
  );
}
