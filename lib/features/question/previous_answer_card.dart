import "package:flutter/material.dart";

import "../../design_system/design_system.dart";
import "../../design_system/tokens/app_panel_colors.dart";
import "../moderation/care_notice.dart";
import "../moderation/public_record_moderation.dart";

/// 분기 질문에 답할 때 원하면 꺼내 보는 지난번 내 답. 처음에는 접혀 있다.
class PreviousAnswerCard extends StatefulWidget {
  const PreviousAnswerCard({
    super.key,
    required this.answer,
    required this.date,
    required this.currentYear,
  });

  final String answer;
  final DateTime date;
  final int currentYear;

  @override
  State<PreviousAnswerCard> createState() => _PreviousAnswerCardState();
}

class _PreviousAnswerCardState extends State<PreviousAnswerCard> {
  bool _expanded = false;
  bool _revealed = false;

  void _toggle() {
    setState(() {
      _expanded = !_expanded;
    });
  }

  String get _dateLabel {
    final String monthDay = "${widget.date.month}월 ${widget.date.day}일";
    return widget.date.year == widget.currentYear
        ? monthDay
        : "${widget.date.year}년 $monthDay";
  }

  @override
  Widget build(BuildContext context) {
    if (!_expanded) {
      return _ToggleButton(
        label: "지난번 내 답 보기",
        icon: Icons.keyboard_arrow_down,
        onTap: _toggle,
      );
    }
    final BrandScale brand = context.appBrandScale;
    final bool covered =
        !_revealed &&
        PublicRecordModeration.containsHighRiskExpression(widget.answer);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      decoration: const BoxDecoration(
        color: AppNeutralColors.white,
        borderRadius: AppRadius.br16,
        boxShadow: appSoftCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  "지난번 내 답",
                  style: AppTypography.bodySmallSemiBold.copyWith(
                    color: brand.c600,
                  ),
                ),
              ),
              Text(
                _dateLabel,
                style: AppTypography.bodySmallMedium.copyWith(
                  color: AppNeutralColors.grey600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (covered)
            CareNoticeCover(
              onShow: () => setState(() {
                _revealed = true;
              }),
            )
          else
            Text(
              widget.answer,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodyMediumMedium.copyWith(
                color: AppNeutralColors.grey900,
                height: 1.6,
              ),
            ),
          _ToggleButton(
            label: "접기",
            icon: Icons.keyboard_arrow_up,
            onTap: _toggle,
          ),
        ],
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = context.appBrandScale.c600;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              label,
              style: AppTypography.bodySmallSemiBold.copyWith(color: color),
            ),
            Icon(icon, size: 20, color: color),
          ],
        ),
      ),
    );
  }
}
