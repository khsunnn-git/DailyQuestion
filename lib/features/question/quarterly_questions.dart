/// 한 해에 네 번, 같은 문장으로 다시 묻는 질문과 그 날짜.
///
/// daily_questions의 문장을 고치면 여기도 함께 고쳐야 한다.
const Map<String, List<(int month, int day)>> quarterlyQuestionDates =
    <String, List<(int month, int day)>>{
      "요즘 잘하고 있다고 느끼는 건?": <(int, int)>[(1, 12), (4, 4), (7, 6), (10, 5)],
      "지금 내 마음은 어떤가요?": <(int, int)>[(1, 26), (4, 14), (7, 10), (10, 10)],
      "요즘 나에게 필요한 건?": <(int, int)>[(2, 19), (5, 21), (8, 19), (11, 20)],
      "요즘 혼자 오래 생각하는 일이 있나요?": <(int, int)>[
        (2, 28),
        (6, 3),
        (8, 30),
        (11, 30),
      ],
      "최근 고민이 조금 풀린 일이 있나요?": <(int, int)>[
        (3, 25),
        (6, 23),
        (9, 22),
        (12, 21),
      ],
    };

/// 줄바꿈과 겹친 공백을 정리한 질문 문장. 같은 질문인지 비교할 때 쓴다.
String normalizedQuestionText(String? raw) {
  return (raw ?? "").replaceAll(RegExp(r"\s+"), " ").trim();
}

bool isQuarterlyQuestion(String? question) {
  return quarterlyQuestionDates.containsKey(normalizedQuestionText(question));
}

/// [question]이 [today] 다음으로 다시 나오는 날.
DateTime nextSameQuestionDate({
  required String? question,
  required DateTime today,
}) {
  final DateTime day = DateTime(today.year, today.month, today.day);
  final List<(int, int)>? dates =
      quarterlyQuestionDates[normalizedQuestionText(question)];
  if (dates == null) {
    return DateTime(day.year + 1, day.month, day.day);
  }
  for (final int year in <int>[day.year, day.year + 1]) {
    for (final (int month, int date) in dates) {
      final DateTime candidate = DateTime(year, month, date);
      if (candidate.isAfter(day)) {
        return candidate;
      }
    }
  }
  return DateTime(day.year + 1, day.month, day.day);
}
