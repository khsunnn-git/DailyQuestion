import "package:flutter/material.dart";

import "../../design_system/design_system.dart";
import "../../design_system/tokens/app_panel_colors.dart";
import "../question/today_question_store.dart";
import "home_blink_character.dart";
import "home_character_assets.dart";
import "home_character_selection_store.dart";
import "home_dog_character.dart";
import "home_fish_growth.dart";

/// 나의 기록·리포트·연간 기록의 위쪽 연한 배경 패널.
class RecordPanel extends StatelessWidget {
  const RecordPanel({
    super.key,
    required this.title,
    required this.child,
    this.onBack,
  });

  final String title;
  final Widget child;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(
        top: AppHeaderTokens.topInset,
        bottom: AppSpacing.s32,
      ),
      decoration: BoxDecoration(
        color: brand.panel,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
        boxShadow: appPanelShadow,
      ),
      child: Column(
        children: <Widget>[
          SizedBox(
            height: AppHeaderTokens.height,
            child: Padding(
              padding: AppHeaderTokens.padding,
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: AppHeaderTokens.iconSize,
                    height: AppHeaderTokens.iconSize,
                    child: onBack == null
                        ? null
                        : IconButton(
                            onPressed: onBack,
                            tooltip: "뒤로",
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: AppHeaderTokens.iconSize,
                              height: AppHeaderTokens.iconSize,
                            ),
                            icon: const Icon(
                              Icons.arrow_back,
                              size: AppHeaderTokens.iconSize,
                              color: AppNeutralColors.grey900,
                            ),
                          ),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppHeaderTokens.titleStyle.copyWith(
                        color: AppHeaderTokens.titleColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppHeaderTokens.iconSize),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// 왼쪽에 짧은 설명과 큰 제목, 오른쪽에 지금 키우는 캐릭터.
class RecordPanelHeadline extends StatelessWidget {
  const RecordPanelHeadline({
    super.key,
    required this.caption,
    required this.headline,
    this.highlight,
  });

  final String caption;

  /// 테마 색으로 강조하는 앞부분. (닉네임)
  final String? highlight;
  final String headline;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                caption,
                style: AppTypography.bodySmallMedium.copyWith(
                  color: AppNeutralColors.grey600,
                ),
              ),
              const SizedBox(height: AppSpacing.s6),
              Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    if (highlight != null)
                      TextSpan(
                        text: highlight,
                        style: TextStyle(color: brand.c600),
                      ),
                    TextSpan(text: headline),
                  ],
                ),
                style: AppTypography.headingLarge.copyWith(
                  color: AppNeutralColors.grey900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.s8),
        const RecordPanelCharacter(size: 116),
      ],
    );
  }
}

/// 지금 키우는 캐릭터를 현재 성장 단계 그대로 보여준다.
class RecordPanelCharacter extends StatelessWidget {
  const RecordPanelCharacter({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<TodayQuestionRecord>>(
      valueListenable: TodayQuestionStore.instance,
      builder: (BuildContext context, List<TodayQuestionRecord> records, _) {
        final HomeCharacterType type = currentHomeCharacterType();
        final HomeFishGrowthLevel level = homeFishGrowthLevelForRecordCount(
          currentHomeGrowthRecordCount(records.length),
        );
        if (type == HomeCharacterType.dog) {
          return HomeDogCharacter(
            growthLevel: level,
            size: size,
            fallbackFontSize: 48,
          );
        }
        if (type.hasBlinkFrames) {
          return HomeBlinkCharacter(
            characterType: type,
            growthLevel: level,
            size: size,
            fallbackFontSize: 48,
          );
        }
        return Image.asset(
          HomeCharacterAssets.assetFor(type, level),
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (_, error, stackTrace) => SizedBox(
            width: size,
            height: size,
            child: Center(
              child: AppEmojiText(
                type.fallbackEmoji,
                style: const TextStyle(fontSize: 48),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 기록 / 리포트 탭.
class RecordSegmentedTabs extends StatelessWidget {
  const RecordSegmentedTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Container(
      height: 46,
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: const BoxDecoration(
        color: Color(0x0F000000),
        borderRadius: AppRadius.br24,
      ),
      child: Row(
        children: List<Widget>.generate(labels.length, (int index) {
          final bool selected = index == selectedIndex;
          return Expanded(
            child: Semantics(
              button: true,
              selected: selected,
              child: GestureDetector(
                onTap: () => onChanged(index),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  alignment: Alignment.center,
                  decoration: selected
                      ? const BoxDecoration(
                          color: AppNeutralColors.white,
                          borderRadius: AppRadius.br20,
                          boxShadow: appSoftCardShadow,
                        )
                      : null,
                  child: Text(
                    labels[index],
                    style: selected
                        ? AppTypography.heading2XSmall.copyWith(
                            color: brand.c600,
                          )
                        : AppTypography.captionLarge.copyWith(
                            color: AppNeutralColors.grey600,
                          ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
