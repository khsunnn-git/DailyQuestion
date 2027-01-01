/// 새 리포트(버전 2)의 내용. 서버가 글과 맞춰 본 값만 담겨 온다.
class ReportDetail {
  const ReportDetail({
    this.headline = "",
    this.insight = "",
    this.findings = const <ReportFinding>[],
    this.pairNotes = const <String, String>{},
    this.groups = const <ReportGroup>[],
    this.periodWords = const <String, String>{},
    this.periodSentence = "",
    this.changes = const <ReportChange>[],
    this.bucketPicks = const <ReportBucketPick>[],
    this.bucketReason = "",
  });

  /// "집에서 쉬는 시간을 좋아하는 사람이에요". 없으면 빈 문자열.
  final String headline;
  final String insight;
  final List<ReportFinding> findings;

  /// 비교 묶음 id별 한 줄 문장.
  final Map<String, String> pairNotes;
  final List<ReportGroup> groups;

  /// 칸 이름("1주", "봄")별로 글에 나온 낱말.
  final Map<String, String> periodWords;
  final String periodSentence;
  final List<ReportChange> changes;
  final List<ReportBucketPick> bucketPicks;
  final String bucketReason;

  static ReportDetail? fromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    return ReportDetail(
      headline: _text(raw["headline"]),
      insight: _text(raw["insight"]),
      findings: _maps(raw["findings"])
          .map(
            (Map<Object?, Object?> item) => ReportFinding(
              topic: _text(item["topic"]),
              title: _text(item["title"]),
              dateKey: _text(item["date_key"]),
              words: item["words"] is List
                  ? (item["words"]! as List<Object?>)
                        .whereType<String>()
                        .toList(growable: false)
                  : const <String>[],
            ),
          )
          .where((ReportFinding item) => item.title.isNotEmpty)
          .toList(growable: false),
      pairNotes: <String, String>{
        for (final Map<Object?, Object?> item in _maps(raw["pair_notes"]))
          _text(item["id"]): _text(item["note"]),
      },
      groups: _maps(raw["groups"])
          .map(
            (Map<Object?, Object?> item) => ReportGroup(
              label: _text(item["label"]),
              text: _text(item["text"]),
            ),
          )
          .toList(growable: false),
      periodWords: <String, String>{
        for (final Map<Object?, Object?> item in _maps(raw["period_words"]))
          _text(item["key"]): _text(item["word"]),
      },
      periodSentence: _text(raw["period_sentence"]),
      changes: _maps(raw["changes"])
          .map(
            (Map<Object?, Object?> item) => ReportChange(
              kind: _text(item["kind"]),
              title: _text(item["title"]),
              beforeDateKey: _text(item["before_date"]),
              afterDateKey: _text(item["after_date"]),
            ),
          )
          .toList(growable: false),
      bucketPicks: _maps(raw["bucket_picks"])
          .map(
            (Map<Object?, Object?> item) => ReportBucketPick(
              title: _text(item["title"]),
              topic: _text(item["topic"]),
            ),
          )
          .toList(growable: false),
      bucketReason: _text(raw["bucket_reason"]),
    );
  }

  Map<String, Object?> toJson() {
    List<Map<String, String>> pairs(
      Map<String, String> source,
      String key,
      String value,
    ) {
      return source.entries
          .map(
            (MapEntry<String, String> entry) => <String, String>{
              key: entry.key,
              value: entry.value,
            },
          )
          .toList(growable: false);
    }

    return <String, Object?>{
      "headline": headline,
      "insight": insight,
      "findings": findings
          .map(
            (ReportFinding item) => <String, Object?>{
              "topic": item.topic,
              "title": item.title,
              "date_key": item.dateKey,
              "words": item.words,
            },
          )
          .toList(growable: false),
      "pair_notes": pairs(pairNotes, "id", "note"),
      "groups": groups
          .map(
            (ReportGroup item) => <String, String>{
              "label": item.label,
              "text": item.text,
            },
          )
          .toList(growable: false),
      "period_words": pairs(periodWords, "key", "word"),
      "period_sentence": periodSentence,
      "changes": changes
          .map(
            (ReportChange item) => <String, String>{
              "kind": item.kind,
              "title": item.title,
              "before_date": item.beforeDateKey,
              "after_date": item.afterDateKey,
            },
          )
          .toList(growable: false),
      "bucket_picks": bucketPicks
          .map(
            (ReportBucketPick item) => <String, String>{
              "title": item.title,
              "topic": item.topic,
            },
          )
          .toList(growable: false),
      "bucket_reason": bucketReason,
    };
  }

  static String _text(Object? value) => value is String ? value.trim() : "";

  static List<Map<Object?, Object?>> _maps(Object? value) {
    return value is List
        ? value.whereType<Map<Object?, Object?>>().toList(growable: false)
        : const <Map<Object?, Object?>>[];
  }
}

class ReportFinding {
  const ReportFinding({
    required this.topic,
    required this.title,
    required this.dateKey,
    this.words = const <String>[],
  });

  final String topic;
  final String title;

  /// 근거가 된 글의 날짜(yyyyMMdd). 글은 앱에 저장된 그대로 보여준다.
  final String dateKey;
  final List<String> words;
}

class ReportGroup {
  const ReportGroup({required this.label, required this.text});

  final String label;
  final String text;
}

class ReportChange {
  const ReportChange({
    required this.kind,
    required this.title,
    required this.beforeDateKey,
    required this.afterDateKey,
  });

  final String kind;
  final String title;
  final String beforeDateKey;
  final String afterDateKey;
}

class ReportBucketPick {
  const ReportBucketPick({required this.title, required this.topic});

  final String title;
  final String topic;
}
