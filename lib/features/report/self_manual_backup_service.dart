import "dart:async";

import "package:cloud_firestore/cloud_firestore.dart";
import "package:firebase_auth/firebase_auth.dart";
import "package:flutter/foundation.dart";

import "self_manual_store.dart";

const String _usersCollectionId = "users";
const String _manualField = "selfManual";
const Duration _networkTimeout = Duration(seconds: 8);

bool _started = false;
bool _syncInProgress = false;
bool _syncQueued = false;

/// '나 사용 설명서'를 연결된 계정에 저장해 기기를 바꿔도 이어지게 한다.
Future<void> startSelfManualBackupService() async {
  if (_started) {
    return;
  }
  _started = true;
  await SelfManualStore.instance.initialize();
  SelfManualStore.instance.addListener(() {
    // 데이터를 지워 비었을 때 계정 값을 다시 불러오지 않는다.
    if (SelfManualStore.instance.value.isNotEmpty) {
      unawaited(syncSelfManualBackup());
    }
  });
  unawaited(syncSelfManualBackup());
}

/// 기기와 계정의 설명서를 합친다. 실패하면 다음에 다시 시도한다.
Future<void> syncSelfManualBackup() async {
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
  } catch (error) {
    if (kDebugMode) {
      debugPrint("[self_manual_backup] sync failed: $error");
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
  final SelfManualStore store = SelfManualStore.instance;
  await store.initialize();
  final DocumentReference<Map<String, dynamic>> userDoc = _userDoc(user.uid);
  final DocumentSnapshot<Map<String, dynamic>> snapshot = await userDoc
      .get(const GetOptions(source: Source.server))
      .timeout(_networkTimeout);
  if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
    return;
  }
  final Object? raw = snapshot.data()?[_manualField];
  final String remote = raw is String ? raw : "";
  final List<SelfManualEntry> merged = mergeSelfManualEntries(
    store.value,
    SelfManualStore.decode(remote),
  );
  final String encoded = SelfManualStore.encode(merged);
  if (encoded != SelfManualStore.encode(store.value)) {
    await store.replaceAll(merged);
  }
  if (merged.isNotEmpty && encoded != remote) {
    await userDoc
        .set(<String, Object>{
          _manualField: encoded,
          "updatedAt": FieldValue.serverTimestamp(),
        }, SetOptions(merge: true))
        .timeout(_networkTimeout);
  }
}

/// 모든 데이터 삭제를 눌렀을 때 계정에 저장한 설명서도 지운다.
Future<void> deleteRemoteSelfManualBackup({required String? uid}) async {
  final User? user = FirebaseAuth.instance.currentUser;
  // 계정을 연결하지 않았으면 서버에 저장한 설명서가 없다.
  if (uid == null || uid.isEmpty || user == null || user.isAnonymous) {
    return;
  }
  await _userDoc(uid)
      .set(<String, Object>{
        _manualField: FieldValue.delete(),
      }, SetOptions(merge: true))
      .timeout(_networkTimeout);
}

DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
    FirebaseFirestore.instance.collection(_usersCollectionId).doc(uid);
