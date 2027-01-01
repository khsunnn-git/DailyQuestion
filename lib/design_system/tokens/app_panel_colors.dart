import "package:flutter/material.dart";

import "app_colors.dart";

/// 화면 위쪽 패널과 강조 카드에 쓰는 테마별 연한 배경. (피그마 변수: 연한 배경)
extension BrandPanelColor on BrandScale {
  Color get panel {
    if (c500 == AppBrandThemes.green.c500) {
      return const Color(0xFFE8F5EA);
    }
    if (c500 == AppBrandThemes.brown.c500) {
      return const Color(0xFFF1E6DA);
    }
    if (c500 == AppBrandThemes.purple.c500) {
      return const Color(0xFFEEE1F3);
    }
    return const Color(0xFFE9F6FF);
  }
}

/// 피그마 최종 화면의 카드 그림자.
const List<BoxShadow> appSoftCardShadow = <BoxShadow>[
  BoxShadow(color: Color(0x0D000000), offset: Offset(0, 2), blurRadius: 10),
];

/// 피그마 최종 화면의 위쪽 패널 그림자.
const List<BoxShadow> appPanelShadow = <BoxShadow>[
  BoxShadow(color: Color(0x0F000000), offset: Offset(0, 6), blurRadius: 20),
];
