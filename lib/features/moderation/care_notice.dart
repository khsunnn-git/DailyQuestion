import "package:flutter/material.dart";
import "package:url_launcher/url_launcher.dart";

import "../../design_system/design_system.dart";

/// 힘든 마음이 담긴 글에 보여주는 정해진 안내. AI가 만든 문구를 쓰지 않는다.
const String careNoticeTitle = "많이 힘든 날이었나요?";
const String careNoticeBody =
    "혼자 견디기 어려울 때는 자살예방상담전화 109에서\n24시간 이야기를 나눌 수 있어요.";

Future<void> _callCounselor() async {
  try {
    await launchUrl(Uri(scheme: "tel", path: "109"));
  } catch (_) {
    // 전화를 걸 수 없는 기기에서는 번호 안내만 보여준다.
  }
}

/// 글을 저장한 뒤 한 번 보여주는 안내.
Future<void> showCareNoticeDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: AppPopupTokens.dimmed,
    builder: (BuildContext dialogContext) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: AppPopup(
            title: careNoticeTitle,
            body: careNoticeBody,
            actions: <Widget>[
              _CareButton(
                label: "닫기",
                backgroundColor: AppNeutralColors.grey50,
                foregroundColor: AppNeutralColors.grey600,
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
              _CareButton(
                label: "109 전화하기",
                backgroundColor: dialogContext.appBrandScale.c600,
                foregroundColor: AppNeutralColors.white,
                onPressed: _callCounselor,
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// 예전 글을 꺼낼 때 글보다 먼저 보여주는 안내. 볼지 말지 직접 고른다.
class CareNoticeCover extends StatelessWidget {
  const CareNoticeCover({super.key, required this.onShow});

  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          "힘든 마음을 적었던 글이에요.",
          style: AppTypography.bodyMediumSemiBold.copyWith(
            color: AppNeutralColors.grey900,
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          careNoticeBody,
          style: AppTypography.bodySmallMedium.copyWith(
            color: AppNeutralColors.grey600,
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        Wrap(
          spacing: AppSpacing.s8,
          children: <Widget>[
            TextButton(
              onPressed: _callCounselor,
              child: Text(
                "109 전화하기",
                style: AppTypography.bodySmallSemiBold.copyWith(
                  color: brand.c600,
                ),
              ),
            ),
            TextButton(
              onPressed: onShow,
              child: Text(
                "글 보기",
                style: AppTypography.bodySmallSemiBold.copyWith(
                  color: AppNeutralColors.grey600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CareButton extends StatelessWidget {
  const _CareButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onPressed,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SizedBox(
        height: 56,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: backgroundColor,
            foregroundColor: foregroundColor,
            elevation: 0,
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.s8),
            ),
          ),
          child: Text(
            label,
            style: AppTypography.buttonMedium.copyWith(color: foregroundColor),
          ),
        ),
      ),
    );
  }
}
