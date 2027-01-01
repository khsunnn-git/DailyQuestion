import "dart:convert";

import "package:flutter/foundation.dart";
import "package:shared_preferences/shared_preferences.dart";

/// '나 사용 설명서'의 주제. 이 순서로 보여준다.
const List<String> selfManualTopics = <String>[
  "내가 가진 힘",
  "좋아하는 것",
  "소중한 것",
  "힘이 되는 방법",
  "함께하고 싶은 사람",
];

const Map<String, String> selfManualTopicEmojis = <String, String>{
  "내가 가진 힘": "✨",
  "좋아하는 것": "😊",
  "소중한 것": "🌿",
  "힘이 되는 방법": "🔋",
  "함께하고 싶은 사람": "🤝",
};

enum SelfManualStatus {
  /// '맞아요'. 설명서에 보인다.
  saved,

  /// '조금 달라요'. 다음 리포트에서 같은 내용을 뺀다.
  rejected,

  /// 설명서에서 지웠다. 다른 기기에서 되살아나지 않도록 남겨 둔다.
  deleted,
}

class SelfManualEntry {
  const SelfManualEntry({
    required this.id,
    required this.topic,
    required this.title,
    required this.status,
    required this.updatedAt,
    this.dateKey = "",
    this.reportLabel = "",
  });

  /// 근거 글의 날짜와 주제로 만든다. 같은 발견을 두 번 저장하지 않는다.
  final String id;
  final String topic;
  final String title;
  final SelfManualStatus status;
  final DateTime updatedAt;

  /// 근거가 된 글의 날짜(yyyyMMdd).
  final String dateKey;

  /// "12월 4주 리포트"처럼 발견한 리포트의 이름.
  final String reportLabel;

  SelfManualEntry copyWith({
    String? title,
    SelfManualStatus? status,
    required DateTime updatedAt,
  }) {
    return SelfManualEntry(
      id: id,
      topic: topic,
      title: title ?? this.title,
      status: status ?? this.status,
      updatedAt: updatedAt,
      dateKey: dateKey,
      reportLabel: reportLabel,
    );
  }

  Map<String, Object> toJson() {
    return <String, Object>{
      "id": id,
      "topic": topic,
      "title": title,
      "status": status.name,
      "updatedAt": updatedAt.millisecondsSinceEpoch,
      "dateKey": dateKey,
      "reportLabel": reportLabel,
    };
  }

  static SelfManualEntry? fromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final Object? id = raw["id"];
    final Object? topic = raw["topic"];
    final Object? title = raw["title"];
    final Object? updatedAt = raw["updatedAt"];
    final SelfManualStatus? status = SelfManualStatus.values
        .asNameMap()["${raw["status"]}"];
    if (id is! String ||
        topic is! String ||
        title is! String ||
        updatedAt is! num ||
        status == null) {
      return null;
    }
    return SelfManualEntry(
      id: id,
      topic: topic,
      title: title,
      status: status,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAt.toInt()),
      dateKey: raw["dateKey"] is String ? raw["dateKey"] as String : "",
      reportLabel: raw["reportLabel"] is String
          ? raw["reportLabel"] as String
          : "",
    );
  }
}

/// 두 기기의 설명서를 합친다. 같은 항목은 나중에 고친 쪽을 쓴다.
List<SelfManualEntry> mergeSelfManualEntries(
  Iterable<SelfManualEntry> left,
  Iterable<SelfManualEntry> right,
) {
  final Map<String, SelfManualEntry> byId = <String, SelfManualEntry>{};
  for (final SelfManualEntry entry in <SelfManualEntry>[...left, ...right]) {
    final SelfManualEntry? existing = byId[entry.id];
    if (existing == null || entry.updatedAt.isAfter(existing.updatedAt)) {
      byId[entry.id] = entry;
    }
  }
  return byId.values.toList()..sort(
    (SelfManualEntry a, SelfManualEntry b) =>
        b.updatedAt.compareTo(a.updatedAt),
  );
}

/// 리포트에서 '맞아요 / 조금 달라요'를 누른 발견. 최근에 고친 순서로 담는다.
class SelfManualStore extends ValueNotifier<List<SelfManualEntry>> {
  SelfManualStore._() : super(const <SelfManualEntry>[]);

  static final SelfManualStore instance = SelfManualStore._();
  static const String prefsKey = "self_manual_entries_v1";

  Future<void>? _initializing;

  Future<void> initialize() => _initializing ??= _load();

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    value = decode(prefs.getString(prefsKey));
  }

  static List<SelfManualEntry> decode(String? raw) {
    if (raw == null || raw.isEmpty) {
      return const <SelfManualEntry>[];
    }
    try {
      final Object? decoded = jsonDecode(raw);
      return decoded is List
          ? mergeSelfManualEntries(
              decoded
                  .map(SelfManualEntry.fromJson)
                  .whereType<SelfManualEntry>(),
              const <SelfManualEntry>[],
            )
          : const <SelfManualEntry>[];
    } catch (_) {
      return const <SelfManualEntry>[];
    }
  }

  static String encode(List<SelfManualEntry> entries) {
    return jsonEncode(
      entries
          .map((SelfManualEntry entry) => entry.toJson())
          .toList(growable: false),
    );
  }

  List<SelfManualEntry> get saved => value
      .where((SelfManualEntry entry) => entry.status == SelfManualStatus.saved)
      .toList(growable: false);

  List<String> get rejectedTitles => value
      .where(
        (SelfManualEntry entry) => entry.status == SelfManualStatus.rejected,
      )
      .map((SelfManualEntry entry) => entry.title)
      .toList(growable: false);

  SelfManualStatus? statusOf(String id) {
    for (final SelfManualEntry entry in value) {
      if (entry.id == id) {
        return entry.status;
      }
    }
    return null;
  }

  /// [entry]를 저장한다. 기기 시계가 달라도 방금 누른 쪽이 항상 이긴다.
  Future<void> put(SelfManualEntry entry) {
    SelfManualEntry next = entry;
    for (final SelfManualEntry existing in value) {
      if (existing.id == entry.id &&
          !entry.updatedAt.isAfter(existing.updatedAt)) {
        next = entry.copyWith(
          updatedAt: existing.updatedAt.add(const Duration(milliseconds: 1)),
        );
      }
    }
    return replaceAll(mergeSelfManualEntries(value, <SelfManualEntry>[next]));
  }

  Future<void> rename(String id, String title) => _update(
    id,
    (SelfManualEntry entry) =>
        entry.copyWith(title: title, updatedAt: DateTime.now()),
  );

  Future<void> delete(String id) => _update(
    id,
    (SelfManualEntry entry) => entry.copyWith(
      status: SelfManualStatus.deleted,
      updatedAt: DateTime.now(),
    ),
  );

  Future<void> _update(
    String id,
    SelfManualEntry Function(SelfManualEntry entry) change,
  ) async {
    for (final SelfManualEntry entry in value) {
      if (entry.id == id) {
        await put(change(entry));
        return;
      }
    }
  }

  Future<void> replaceAll(List<SelfManualEntry> entries) async {
    value = entries;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, encode(entries));
  }

  Future<void> clear() async {
    value = const <SelfManualEntry>[];
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(prefsKey);
  }
}
