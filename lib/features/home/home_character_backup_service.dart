import "dart:async";

import "package:cloud_firestore/cloud_firestore.dart";
import "package:firebase_auth/firebase_auth.dart";
import "package:flutter/foundation.dart";
import "package:shared_preferences/shared_preferences.dart";

import "home_character_assets.dart";
import "home_character_selection_store.dart";
import "home_theme_progression.dart";

const String _usersCollectionId = "users";
const String _homeCharacterField = "homeCharacter";
const String _typeField = "type";
const String _cycleStartField = "cycleStartRecordCount";
const Duration _networkTimeout = Duration(seconds: 8);

enum HomeCharacterBackupAction { none, upload, restore }

/// 기기의 캐릭터와 계정에 저장된 캐릭터 중 어느 쪽을 쓸지 정한다.
///
/// - 이 기기를 계정에 처음 연결했으면(기기 변경) 계정에 있던 캐릭터를 가져온다.
/// - 그 뒤로는 이 기기에서 고른 캐릭터를 계정에 올린다.
HomeCharacterBackupAction resolveHomeCharacterBackupAction({
  required HomeCharacterSelection? local,
  required HomeCharacterSelection? remote,
  required bool hasSyncedThisAccount,
}) {
  if (local == remote) {
    return HomeCharacterBackupAction.none;
  }
  if (remote == null) {
    return HomeCharacterBackupAction.upload;
  }
  if (local == null || !hasSyncedThisAccount) {
    return HomeCharacterBackupAction.restore;
  }
  return HomeCharacterBackupAction.upload;
}

Map<String, Object> homeCharacterSelectionToRemoteMap(
  HomeCharacterSelection selection,
) {
  return <String, Object>{
    _typeField: selection.characterType.name,
    _cycleStartField: selection.cycleStartRecordCount,
  };
}

/// 계정에 저장된 값이 없거나 알 수 없는 캐릭터면 null.
HomeCharacterSelection? homeCharacterSelectionFromRemote(Object? raw) {
  if (raw is! Map) {
    return null;
  }
  final HomeCharacterType? type =
      HomeCharacterType.values.asNameMap()["${raw[_typeField]}"];
  final Object? cycleStart = raw[_cycleStartField];
  if (type == null || cycleStart is! num || cycleStart < 0) {
    return null;
  }
  return HomeCharacterSelection(
    characterType: type,
    cycleStartRecordCount: cycleStart.toInt(),
  );
}

bool _started = false;
bool _syncInProgress = false;
bool _syncQueued = false;

/// 캐릭터를 고를 때마다 계정에 저장하기 시작한다.
Future<void> startHomeCharacterBackupService() async {
  if (_started) {
    return;
  }
  _started = true;
  await HomeCharacterSelectionStore.instance.initialize();
  HomeCharacterSelectionStore.instance.addListener(() {
    // 데이터를 지워 값이 비었을 때 계정 값을 다시 불러오지 않도록 한다.
    if (HomeCharacterSelectionStore.instance.value != null) {
      unawaited(syncHomeCharacterBackup());
    }
  });
  unawaited(syncHomeCharacterBackup());
}

/// 연결된 계정과 캐릭터를 맞춘다. 실패해도 앱 사용은 막지 않고 다음에 다시 시도한다.
Future<void> syncHomeCharacterBackup() async {
  if (_syncInProgress) {
    _syncQueued = true;
    return;
  }
  _syncInProgress = true;
  try {
    do {
      _syncQueued = false;
      await _syncOnce();
    } while (_syncQueued);
  } catch (error, stackTrace) {
    if (kDebugMode) {
      debugPrint("[home_character_backup] sync failed: $error");
      debugPrintStack(stackTrace: stackTrace);
    }
  } finally {
    _syncInProgress = false;
  }
}

Future<void> _syncOnce() async {
  final User? user = FirebaseAuth.instance.currentUser;
  if (user == null || user.isAnonymous) {
    return;
  }
  final HomeCharacterSelectionStore store =
      HomeCharacterSelectionStore.instance;
  await store.initialize();

  final DocumentReference<Map<String, dynamic>> userDoc = FirebaseFirestore
      .instance
      .collection(_usersCollectionId)
      .doc(user.uid);
  final DocumentSnapshot<Map<String, dynamic>> snapshot = await userDoc
      .get(const GetOptions(source: Source.server))
      .timeout(_networkTimeout);

  // 불러오는 동안 로그아웃했거나 다른 계정으로 바뀌었으면 멈춘다.
  if (FirebaseAuth.instance.currentUser?.uid != user.uid ||
      store.isDebugPreview) {
    return;
  }

  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final HomeCharacterSelection? local = store.value;
  final HomeCharacterSelection? remote = homeCharacterSelectionFromRemote(
    snapshot.data()?[_homeCharacterField],
  );
  final HomeCharacterBackupAction action = resolveHomeCharacterBackupAction(
    local: local,
    remote: remote,
    hasSyncedThisAccount:
        prefs.getString(HomeCharacterSelectionStore.syncedAccountPrefsKey) ==
        user.uid,
  );
  switch (action) {
    case HomeCharacterBackupAction.none:
      if (local == null) {
        return;
      }
    case HomeCharacterBackupAction.upload:
      await userDoc
          .set(<String, Object>{
            _homeCharacterField: homeCharacterSelectionToRemoteMap(local!),
            "updatedAt": FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .timeout(_networkTimeout);
    case HomeCharacterBackupAction.restore:
      await store.restore(remote!);
  }
  await prefs.setString(
    HomeCharacterSelectionStore.syncedAccountPrefsKey,
    user.uid,
  );
}
