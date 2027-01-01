import "../question/record_streak.dart";

enum WeekStarState {
  /// 글을 쓴 날.
  recorded,

  /// 비어 있는 지난 날. 누르면 그날 질문에 답할 수 있다.
  missed,

  /// 오늘 아직 쓰지 않았거나 앞으로 올 날, 앱을 시작하기 전의 날.
  idle,
}

class WeekStarSummary {
  const WeekStarSummary({
    required this.days,
    required this.states,
    this.hintDay,
    this.hintStreak = 0,
  });

  /// 월요일부터 일요일까지.
  final List<DateTime> days;
  final List<WeekStarState> states;

  /// 안내 문구에 쓰는 가장 최근 빈 날. 없으면 null.
  final DateTime? hintDay;

  /// [hintDay]를 채웠을 때의 연속 일수.
  final int hintStreak;

  String? get hintText {
    final DateTime? day = hintDay;
    if (day == null || hintStreak < 1) {
      return null;
    }
    return "${weekdayShortLabels[day.weekday - 1]}요일 질문에 답하면 "
        "연속 $hintStreak일로 이어져요.";
  }
}

const List<String> weekdayShortLabels = <String>[
  "월",
  "화",
  "수",
  "목",
  "금",
  "토",
  "일",
];

WeekStarSummary buildWeekStarSummary({
  required Iterable<DateTime> recordedDays,
  required DateTime today,
  DateTime? startDate,
}) {
  final Set<DateTime> recorded = recordedDays.map(_dayOnly).toSet();
  final DateTime todayOnly = _dayOnly(today);
  DateTime start = startDate == null ? todayOnly : _dayOnly(startDate);
  for (final DateTime day in recorded) {
    if (day.isBefore(start)) {
      start = day;
    }
  }

  final List<DateTime> days = List<DateTime>.generate(
    7,
    (int index) => DateTime(
      todayOnly.year,
      todayOnly.month,
      todayOnly.day - (todayOnly.weekday - 1) + index,
    ),
    growable: false,
  );
  final List<WeekStarState> states = days
      .map((DateTime day) {
        if (recorded.contains(day)) {
          return WeekStarState.recorded;
        }
        return day.isBefore(todayOnly) && !day.isBefore(start)
            ? WeekStarState.missed
            : WeekStarState.idle;
      })
      .toList(growable: false);

  final int lastMissed = states.lastIndexOf(WeekStarState.missed);
  if (lastMissed < 0) {
    return WeekStarSummary(days: days, states: states);
  }
  final DateTime hintDay = days[lastMissed];
  return WeekStarSummary(
    days: days,
    states: states,
    hintDay: hintDay,
    hintStreak: consecutiveRecordDaysUntil(
      recordedDays: <DateTime>{...recorded, hintDay},
      today: todayOnly,
    ),
  );
}

DateTime _dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);
