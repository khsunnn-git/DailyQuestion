import "dart:async";

import "package:flutter/material.dart";

import "../../core/kst_date_time.dart";
import "../../design_system/design_system.dart";
import "checkin_stickers.dart";
import "daily_checkin_store.dart";

/// 오늘의 기분·에너지·스트레스를 스티커로 고르는 카드.
///
/// 누르면 바로 저장하고, 고른 스티커를 다시 누르면 선택을 지운다.
class DailyCheckinCard extends StatefulWidget {
  const DailyCheckinCard({super.key});

  @override
  State<DailyCheckinCard> createState() => _DailyCheckinCardState();
}

class _DailyCheckinCardState extends State<DailyCheckinCard>
    with WidgetsBindingObserver {
  Timer? _dateTimer;
  String _dateKey = kstDateKeyNow();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(DailyCheckinStore.instance.initialize());
    _scheduleDateTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dateTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_reloadIfDateChanged());
      _scheduleDateTimer();
    }
  }

  void _scheduleDateTimer() {
    _dateTimer?.cancel();
    _dateTimer = Timer(durationUntilNextKstDateChange(), () {
      unawaited(_reloadIfDateChanged());
      if (mounted) {
        _scheduleDateTimer();
      }
    });
  }

  Future<void> _reloadIfDateChanged() async {
    final String key = kstDateKeyNow();
    if (key == _dateKey) {
      return;
    }
    _dateKey = key;
    await DailyCheckinStore.instance.reloadToday();
  }

  void _handleTap(DailyCheckinMetric metric, int index) {
    final DailyCheckinStore store = DailyCheckinStore.instance;
    if (store.selectedIndexOf(metric) == index) {
      unawaited(store.clearSelection(metric));
      return;
    }
    unawaited(store.saveSelection(metric: metric, selectedIndex: index));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DailyCheckinRecord?>(
      valueListenable: DailyCheckinStore.instance,
      builder: (BuildContext context, DailyCheckinRecord? record, _) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: const BoxDecoration(
            color: AppNeutralColors.white,
            borderRadius: AppRadius.br16,
            boxShadow: AppElevation.level1,
          ),
          child: Column(
            children: <Widget>[
              for (final DailyCheckinMetric metric
                  in DailyCheckinMetric.values) ...<Widget>[
                if (metric != DailyCheckinMetric.values.first)
                  const SizedBox(height: AppSpacing.s12),
                _CheckinRow(
                  metric: metric,
                  selectedIndex: DailyCheckinStore.instance.selectedIndexOf(
                    metric,
                  ),
                  onTap: (int index) => _handleTap(metric, index),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CheckinRow extends StatelessWidget {
  const _CheckinRow({
    required this.metric,
    required this.selectedIndex,
    required this.onTap,
  });

  final DailyCheckinMetric metric;
  final int? selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    final List<String> labels = CheckinStickers.labels[metric]!;
    final int? selected = selectedIndex;
    return Row(
      children: <Widget>[
        SizedBox(
          width: 78,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                CheckinStickers.titles[metric]!,
                style: AppTypography.bodySmallSemiBold.copyWith(
                  color: AppNeutralColors.grey900,
                ),
              ),
              const SizedBox(height: AppSpacing.s2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  selected == null ? "골라주세요" : labels[selected],
                  style: AppTypography.captionSmall.copyWith(
                    color: selected == null
                        ? AppNeutralColors.grey600
                        : brand.c600,
                  ),
                ),
              ),
            ],
          ),
        ),
        for (int index = 0; index < labels.length; index++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.s4),
              child: Semantics(
                button: true,
                selected: selected == index,
                label: "${CheckinStickers.titles[metric]} ${labels[index]}",
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => onTap(index),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: selected == index
                        ? BoxDecoration(
                            color: brand.c100,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: brand.c500),
                          )
                        : null,
                    child: Opacity(
                      opacity: selected == null || selected == index ? 1 : 0.45,
                      child: Image.asset(
                        CheckinStickers.assetFor(metric, index),
                        width: 38,
                        height: 38,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
