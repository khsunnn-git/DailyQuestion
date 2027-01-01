import "dart:convert";

import "package:shared_preferences/shared_preferences.dart";

import "../moderation/public_record_moderation.dart";
import "report_api_client.dart";

/// 같은 질문에 해마다 쓴 글을 비교한 문장.
class AnnualComparison {
  const AnnualComparison({
    this.isHeavy = false,
    this.headline = "",
    this.changed = "",
    this.same = "",
    this.manualTopic = "",
    this.manualTitle = "",
    this.wordByYear = const <int, String>{},
    this.summary = "",
    this.toNow = "",
    this.fromPast = "",
  });

  /// 마음이 무거운 해. 비교하지 않고 말을 건넨다.
  final bool isHeavy;
  final String headline;
  final String changed;
  final String same;
  final String manualTopic;
  final String manualTitle;
  final Map<int, String> wordByYear;
  final String summary;
  final String toNow;
  final String fromPast;

  factory AnnualComparison.fromJson(Map<String, dynamic> json) {
    String text(String key) => (json[key] as String?)?.trim() ?? "";
    final Object? words = json["words"];
    return AnnualComparison(
      isHeavy: json["tone"] == "heavy",
      headline: text("headline"),
      changed: text("changed"),
      same: text("same"),
      manualTopic: text("manual_topic"),
      manualTitle: text("manual_title"),
      wordByYear: <int, String>{
        if (words is List)
          for (final Object? item in words)
            if (item is Map && item["year"] is int && item["word"] is String)
              item["year"] as int: item["word"] as String,
      },
      summary: text("summary"),
      toNow: text("to_now"),
      fromPast: text("from_past"),
    );
  }
}

typedef AnnualComparisonEntry = ({int year, String answer, int? moodScore});

/// 비교 문장을 불러온다. 글과 기분이 그대로면 저장해 둔 문장을 쓴다.
class AnnualComparisonService {
  AnnualComparisonService({ReportApiClient? apiClient})
    : _apiClient = apiClient ?? ReportApiClient();

  static const String _cachePrefix = "annual_comparison_v1_";

  final ReportApiClient _apiClient;

  /// 만들 수 없으면 null. 이때 화면은 글만 보여준다.
  Future<AnnualComparison?> load({
    required String question,
    required List<AnnualComparisonEntry> entries,
  }) async {
    // 위험 표현이 있는 글은 비교하지 않는다.
    if (entries.length < 2 ||
        entries.any(
          (AnnualComparisonEntry entry) =>
              PublicRecordModeration.containsHighRiskExpression(entry.answer),
        )) {
      return null;
    }
    final Map<String, Object?> body = <String, Object?>{
      "question": question,
      "entries": entries
          .map(
            (AnnualComparisonEntry entry) => <String, Object?>{
              "year": entry.year,
              "answer": entry.answer,
              "mood_score": entry.moodScore,
            },
          )
          .toList(growable: false),
    };
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String cacheKey = "$_cachePrefix${_hash(jsonEncode(body))}";
      final String? cached = prefs.getString(cacheKey);
      if (cached != null) {
        return AnnualComparison.fromJson(
          jsonDecode(cached) as Map<String, dynamic>,
        );
      }
      final Map<String, dynamic> json = await _apiClient.compareAnnual(body);
      await prefs.setString(cacheKey, jsonEncode(json));
      return AnnualComparison.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  static int _hash(String text) {
    int hash = 7;
    for (final int unit in text.codeUnits) {
      hash = (hash * 31 + unit) % 4294967291;
    }
    return hash;
  }
}
