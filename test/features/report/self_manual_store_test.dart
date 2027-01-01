import "package:dailyquestion/features/report/self_manual_store.dart";
import "package:flutter_test/flutter_test.dart";
import "package:shared_preferences/shared_preferences.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  SelfManualEntry entry(
    String id,
    int day, {
    SelfManualStatus status = SelfManualStatus.saved,
  }) {
    return SelfManualEntry(
      id: id,
      topic: "좋아하는 것",
      title: "전기장판과 귤",
      status: status,
      updatedAt: DateTime(2027, 2, day),
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SelfManualStore.instance.clear();
  });

  test("merge keeps the most recent change of each entry", () {
    final List<SelfManualEntry> merged = mergeSelfManualEntries(
      <SelfManualEntry>[entry("a", 1), entry("b", 2)],
      <SelfManualEntry>[entry("a", 3, status: SelfManualStatus.deleted)],
    );
    expect(merged.map((SelfManualEntry e) => e.id), <String>["a", "b"]);
    expect(merged.first.status, SelfManualStatus.deleted);
  });

  test("encodes and decodes entries", () {
    final List<SelfManualEntry> decoded = SelfManualStore.decode(
      SelfManualStore.encode(<SelfManualEntry>[entry("a", 1)]),
    );
    expect(decoded.single.title, "전기장판과 귤");
    expect(decoded.single.updatedAt, DateTime(2027, 2));
    expect(SelfManualStore.decode("잘못된 값"), isEmpty);
  });

  test("shows only saved entries and remembers rejected ones", () async {
    final SelfManualStore store = SelfManualStore.instance;
    await store.put(entry("a", 1));
    await store.put(entry("b", 2, status: SelfManualStatus.rejected));
    expect(store.saved.map((SelfManualEntry e) => e.id), <String>["a"]);
    expect(store.rejectedTitles, hasLength(1));
    await store.delete("a");
    expect(store.saved, isEmpty);
  });
}
