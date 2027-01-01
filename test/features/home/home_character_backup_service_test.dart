import "package:dailyquestion/features/home/home_character_assets.dart";
import "package:dailyquestion/features/home/home_character_backup_service.dart";
import "package:dailyquestion/features/home/home_character_selection_store.dart";
import "package:dailyquestion/features/home/home_theme_progression.dart";
import "package:flutter_test/flutter_test.dart";
import "package:shared_preferences/shared_preferences.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const HomeCharacterSelection dino = HomeCharacterSelection(
    characterType: HomeCharacterType.dino,
    cycleStartRecordCount: 60,
  );
  const HomeCharacterSelection fish = HomeCharacterSelection(
    characterType: HomeCharacterType.fish,
    cycleStartRecordCount: 0,
  );

  HomeCharacterBackupAction resolve({
    HomeCharacterSelection? local,
    HomeCharacterSelection? remote,
    bool synced = false,
  }) {
    return resolveHomeCharacterBackupAction(
      local: local,
      remote: remote,
      hasSyncedThisAccount: synced,
    );
  }

  test("새 기기에서는 계정의 캐릭터를 가져온다", () {
    expect(resolve(remote: dino), HomeCharacterBackupAction.restore);
    expect(
      resolve(local: fish, remote: dino),
      HomeCharacterBackupAction.restore,
    );
  });

  test("이미 맞춘 기기에서 새로 고르면 계정에 올린다", () {
    expect(
      resolve(local: dino, remote: fish, synced: true),
      HomeCharacterBackupAction.upload,
    );
  });

  test("계정에 캐릭터가 없으면 올리고, 같으면 아무것도 하지 않는다", () {
    expect(resolve(local: dino), HomeCharacterBackupAction.upload);
    expect(resolve(local: dino, remote: dino), HomeCharacterBackupAction.none);
    expect(resolve(), HomeCharacterBackupAction.none);
  });

  test("계정에 저장한 값을 그대로 다시 읽고, 잘못된 값은 무시한다", () {
    expect(
      homeCharacterSelectionFromRemote(homeCharacterSelectionToRemoteMap(dino)),
      dino,
    );
    expect(homeCharacterSelectionFromRemote(null), isNull);
    expect(
      homeCharacterSelectionFromRemote(<String, Object>{
        "type": "unicorn",
        "cycleStartRecordCount": 0,
      }),
      isNull,
    );
  });

  test("복원한 캐릭터는 누적 글 수는 유지하고 성장은 이어진다", () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final HomeCharacterSelectionStore store =
        HomeCharacterSelectionStore.instance;
    store.debugReset();
    await store.initialize();
    await store.restore(dino);

    store.debugReset();
    await store.initialize();
    expect(store.resolve(102).characterType, HomeCharacterType.dino);
    expect(store.resolve(102).growthRecordCountFor(102), 42);
  });
}
