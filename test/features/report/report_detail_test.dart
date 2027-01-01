import "package:dailyquestion/features/report/report_detail.dart";
import "package:dailyquestion/features/report/report_mood_buckets.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("저장했다가 다시 읽어도 리포트 내용이 같다", () {
    final Map<String, Object?> source = <String, Object?>{
      "headline": "집에서 쉬는 시간을 좋아하는 사람이에요",
      "insight": "이번 주에는 집 이야기가 두 번 나왔어요.",
      "findings": <Object?>[
        <String, Object?>{
          "topic": "쉬는 방법",
          "title": "집에서 쉴 때 마음이 풀려요",
          "date_key": "20261222",
          "words": <String>["이불", "영화"],
        },
      ],
      "pair_notes": <Object?>[
        <String, String>{"id": "20260901-20261222", "note": "쉬는 곳이 바뀌었어요"},
      ],
      "groups": <Object?>[
        <String, String>{"label": "자주 나온 사람", "text": "엄마, 친구"},
      ],
      "period_words": <Object?>[
        <String, String>{"key": "1주", "word": "출근"},
      ],
      "period_sentence": "월말로 갈수록 편해졌어요",
      "changes": <Object?>[
        <String, String>{
          "kind": "달라진 점",
          "title": "혼자 쉬는 날이 늘었어요",
          "before_date": "20260201",
          "after_date": "20261222",
        },
      ],
      "bucket_picks": <Object?>[
        <String, String>{"title": "혼자 여행 가기", "topic": "쉬는 방법"},
      ],
      "bucket_reason": "쉬는 이야기를 자주 쓰셨어요",
    };
    expect(ReportDetail.fromJson(source)!.toJson(), source);
  });

  test("예전 형식의 리포트에는 새 내용이 없다", () {
    expect(ReportDetail.fromJson(null), isNull);
  });

  test("한 달은 네 주로, 한 해는 계절로 나눈다", () {
    expect(reportBucketKey(period: "monthly", dateKey: "20261207"), "1주");
    expect(reportBucketKey(period: "monthly", dateKey: "20261231"), "4주");
    expect(reportBucketKey(period: "yearly", dateKey: "20260301"), "봄");
    expect(reportBucketKey(period: "yearly", dateKey: "20261201"), "겨울");
  });

  test("가장 많이 고른 기분을 쓰고, 같으면 더 좋은 기분을 쓴다", () {
    Map<String, Object?> day(String key, int? score) => <String, Object?>{
      "date_key": key,
      "mood_score": score,
    };
    expect(
      mostChosenMoodByBucket(
        period: "monthly",
        days: <Map<String, Object?>>[
          day("20261201", 2),
          day("20261202", 2),
          day("20261203", 5),
          day("20261208", 4),
          day("20261209", 3),
          day("20261215", null),
        ],
      ),
      <String, int>{"1주": 3, "2주": 1},
    );
  });
}
