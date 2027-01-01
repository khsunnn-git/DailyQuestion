import "package:flutter/material.dart";

import "daily_checkin_store.dart";

/// 체크인 5단계의 이름과 스티커. 순서는 저장하는 값(0~4)과 같다.
abstract final class CheckinStickers {
  static const String _directory = "assets/images/stickers";

  static const Map<DailyCheckinMetric, String> titles =
      <DailyCheckinMetric, String>{
        DailyCheckinMetric.mood: "기분",
        DailyCheckinMetric.energy: "에너지",
        DailyCheckinMetric.stress: "스트레스",
      };

  static const Map<DailyCheckinMetric, List<String>> labels =
      <DailyCheckinMetric, List<String>>{
        DailyCheckinMetric.mood: <String>[
          "매우 좋아요",
          "좋아요",
          "보통이에요",
          "나빠요",
          "매우 나빠요",
        ],
        DailyCheckinMetric.energy: <String>[
          "에너지가 넘쳐요",
          "꽤 괜찮아요",
          "평소와 같아요",
          "조금 지쳤어요",
          "방전 직전이에요",
        ],
        DailyCheckinMetric.stress: <String>[
          "편안해요",
          "가벼운 편이에요",
          "보통이에요",
          "조금 있어요",
          "한계에요",
        ],
      };

  static const Map<DailyCheckinMetric, List<String>> _names =
      <DailyCheckinMetric, List<String>>{
        DailyCheckinMetric.mood: <String>[
          "love",
          "joy",
          "calm",
          "sad",
          "storm",
        ],
        DailyCheckinMetric.energy: <String>[
          "joy",
          "happy",
          "calm",
          "tired",
          "drained",
        ],
        DailyCheckinMetric.stress: <String>[
          "joy",
          "happy",
          "calm",
          "storm",
          "drained",
        ],
      };

  static String assetFor(DailyCheckinMetric metric, int index) {
    return "$_directory/${_names[metric]![index]}.webp";
  }
}

/// 그날 고른 기분 스티커.
class MoodSticker extends StatelessWidget {
  const MoodSticker({super.key, required this.moodIndex, this.size = 32});

  final int moodIndex;
  final double size;

  @override
  Widget build(BuildContext context) {
    final int index = moodIndex.clamp(0, 4);
    return Image.asset(
      CheckinStickers.assetFor(DailyCheckinMetric.mood, index),
      width: size,
      height: size,
      semanticLabel: CheckinStickers.labels[DailyCheckinMetric.mood]![index],
    );
  }
}
