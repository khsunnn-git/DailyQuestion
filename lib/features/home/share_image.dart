import "dart:io";
import "dart:typed_data";
import "dart:ui" as ui;

import "package:flutter/material.dart";
import "package:flutter/rendering.dart";
import "package:path_provider/path_provider.dart";
import "package:share_plus/share_plus.dart";

/// [boundaryKey]의 화면을 이미지로 만들어 저장·공유 창을 연다.
/// 이미지를 만들지 못하면 false.
Future<bool> shareBoundaryAsImage({
  required GlobalKey boundaryKey,
  required BuildContext buttonContext,
  required String fileName,
}) async {
  final RenderObject? boundary = boundaryKey.currentContext?.findRenderObject();
  final RenderObject? button = buttonContext.findRenderObject();
  if (boundary is! RenderRepaintBoundary) {
    return false;
  }
  // 아이패드에서는 공유 창을 띄울 위치가 필요하다.
  final Rect? origin = button is RenderBox
      ? button.localToGlobal(Offset.zero) & button.size
      : null;
  try {
    // 저장하는 동안 버튼을 감춘 화면이 그려질 때까지 기다린다.
    await WidgetsBinding.instance.endOfFrame;
    final ui.Image image = await boundary.toImage(pixelRatio: 2);
    final ByteData? data = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    image.dispose();
    if (data == null) {
      return false;
    }
    final Directory directory = await getTemporaryDirectory();
    final File file = File("${directory.path}/$fileName");
    await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
    await Share.shareXFiles(<XFile>[
      XFile(file.path, mimeType: "image/png"),
    ], sharePositionOrigin: origin);
    return true;
  } catch (_) {
    return false;
  }
}

void showImageSaveError(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text("이미지를 만들지 못했어요. 잠시 후 다시 시도해주세요.")),
    );
}
