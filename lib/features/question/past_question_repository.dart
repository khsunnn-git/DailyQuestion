import "package:cloud_firestore/cloud_firestore.dart";

/// 지난 날의 질문을 불러온다. 한 번 불러온 질문은 앱을 끌 때까지 기억한다.
abstract final class PastQuestionRepository {
  static final Map<int, Future<String?>> _cache = <int, Future<String?>>{};

  static Future<String?> questionFor(DateTime date) {
    final int dayOfYear =
        DateTime.utc(
          date.year,
          date.month,
          date.day,
        ).difference(DateTime.utc(date.year)).inDays +
        1;
    return _cache.putIfAbsent(dayOfYear, () async {
      final String? question = await _fetch(dayOfYear);
      if (question == null) {
        // 연결이 돌아오면 다시 불러올 수 있게 실패는 기억하지 않는다.
        _cache.remove(dayOfYear);
      }
      return question;
    });
  }

  static Future<String?> _fetch(int dayOfYear) async {
    try {
      final CollectionReference<Map<String, dynamic>> ref = FirebaseFirestore
          .instance
          .collection("daily_questions");
      for (final String id in <String>{
        "$dayOfYear",
        dayOfYear.toString().padLeft(3, "0"),
      }) {
        final DocumentSnapshot<Map<String, dynamic>> snapshot = await ref
            .doc(id)
            .get();
        final String? base = _baseOf(snapshot.data());
        if (base != null) {
          return base;
        }
      }
      final QuerySnapshot<Map<String, dynamic>> query = await ref
          .where("dayOfYear", isEqualTo: dayOfYear)
          .limit(1)
          .get();
      return query.docs.isEmpty ? null : _baseOf(query.docs.first.data());
    } catch (_) {
      return null;
    }
  }

  static String? _baseOf(Map<String, dynamic>? data) {
    final String base = (data?["base"] as String?)?.trim() ?? "";
    return base.isEmpty ? null : base;
  }
}
