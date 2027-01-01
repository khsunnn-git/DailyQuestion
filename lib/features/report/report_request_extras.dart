import "package:isar_community/isar.dart";

import "../../data/local_db/entities/bucket_item_entity.dart";
import "../../data/local_db/local_database.dart";
import "../bucket/bucket_recommendation_screen.dart";
import "../question/today_question_store.dart";
import "repeat_answer_pairs.dart";
import "report_models.dart";
import "self_manual_store.dart";

/// 새 리포트(버전 2)를 요청할 때 글과 함께 보내는 값.
Future<Map<String, Object?>> buildReportRequestExtras(
  ReportAnalyzePayload payload,
) async {
  final Map<String, Object?> extras = <String, Object?>{"report_version": 2};
  final DateTime? startDate = DateTime.tryParse(payload.startDate);
  final DateTime? endDate = DateTime.tryParse(payload.endDate);
  if (startDate != null && endDate != null) {
    extras["pairs"] =
        buildRepeatAnswerPairs(
              records: TodayQuestionStore.instance.value,
              period: payload.period,
              startDate: startDate,
              endDate: endDate,
            )
            .map(
              (RepeatAnswerPair pair) => <String, Object?>{
                "id": pair.id,
                "question": pair.after.questionText ?? "",
                "before": pair.before.answer,
                "after": pair.after.answer,
                "allow_note": pair.allowNote,
              },
            )
            .toList(growable: false);
  }
  try {
    await SelfManualStore.instance.initialize();
    extras["excluded_findings"] = SelfManualStore.instance.rejectedTitles;
  } catch (_) {
    // 못 읽으면 제외 목록 없이 만든다.
  }
  extras["bucket_catalog"] = await _availableBucketTitles();
  return extras;
}

/// 이미 담았거나 완료한 항목을 뺀 추천 목록.
Future<List<String>> _availableBucketTitles() async {
  Set<String> owned = const <String>{};
  try {
    final Isar isar = await LocalDatabase.instance.isar;
    final List<BucketItemEntity> items = await isar.bucketItemEntitys
        .where()
        .findAll();
    owned = items.map((BucketItemEntity item) => item.title.trim()).toSet();
  } catch (_) {
    // 못 읽으면 전체 목록에서 고른다.
  }
  return bucketRecommendations.values
      .expand((List<String> titles) => titles)
      .where((String title) => !owned.contains(title.trim()))
      .toList(growable: false);
}
