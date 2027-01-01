import "dart:async";

import "package:flutter/material.dart";

import "../../core/kst_date_time.dart";
import "../../design_system/design_system.dart";
import "../../design_system/tokens/app_panel_colors.dart";
import "../question/today_question_prompt_store.dart";
import "../question/today_question_store.dart";
import "annual_record_screen.dart";
import "daily_checkin_store.dart";
import "home_screen.dart";
import "record_journal_cards.dart";
import "record_journal_model.dart";
import "record_month_calendar.dart";
import "record_panel.dart";
import "week_star_card.dart";

/// 나의 기록 > 기록 탭.
class RecordJournalTab extends StatefulWidget {
  const RecordJournalTab({
    super.key,
    required this.tabs,
    required this.startDate,
    required this.onPickMonth,
    required this.bottomPadding,
  });

  /// 패널 위쪽에 놓는 기록 / 리포트 탭.
  final Widget tabs;
  final DateTime? startDate;
  final Future<DateTime?> Function(DateTime initialMonth) onPickMonth;
  final double bottomPadding;

  @override
  State<RecordJournalTab> createState() => _RecordJournalTabState();
}

class _RecordJournalTabState extends State<RecordJournalTab> {
  static const int _pageSize = 20;

  final ScrollController _scrollController = ScrollController();
  Map<String, int> _moodByDateKey = const <String, int>{};
  JournalFilter _filter = JournalFilter.all;
  int _visibleCount = _pageSize;
  int _totalCount = 0;
  bool _expanded = false;
  DateTime? _month;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreIfNeeded);
    DailyCheckinStore.instance.addListener(_loadMoods);
    TodayQuestionStore.instance.addListener(_loadMoods);
    unawaited(TodayQuestionPromptStore.instance.initialize());
    _loadMoods();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    DailyCheckinStore.instance.removeListener(_loadMoods);
    TodayQuestionStore.instance.removeListener(_loadMoods);
    super.dispose();
  }

  Future<void> _loadMoods() async {
    final Map<String, int> moods = await DailyCheckinStore.instance
        .loadMoodIndexes();
    if (!mounted) {
      return;
    }
    setState(() {
      _moodByDateKey = moods;
    });
  }

  void _loadMoreIfNeeded() {
    if (_expanded ||
        _visibleCount >= _totalCount ||
        _scrollController.position.extentAfter > 400) {
      return;
    }
    setState(() {
      _visibleCount += _pageSize;
    });
  }

  void _selectFilter(JournalFilter filter) {
    setState(() {
      _filter = filter;
      _visibleCount = _pageSize;
    });
  }

  void _moveMonth(DateTime month) {
    setState(() {
      _month = DateTime(month.year, month.month);
      _selectedDate = null;
    });
  }

  DateTime _startDateFor(
    Map<DateTime, TodayQuestionRecord> byDate,
    DateTime today,
  ) {
    DateTime start = widget.startDate ?? today;
    for (final DateTime date in byDate.keys) {
      if (date.isBefore(start)) {
        start = date;
      }
    }
    return DateTime(start.year, start.month, start.day);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<TodayQuestionRecord>>(
      valueListenable: TodayQuestionStore.instance,
      builder: (BuildContext context, List<TodayQuestionRecord> records, _) {
        final DateTime now = nowInKst();
        final DateTime today = DateTime(now.year, now.month, now.day);
        final Map<DateTime, TodayQuestionRecord> byDate = recordsByDate(
          records,
        );
        final DateTime startDate = _startDateFor(byDate, today);
        final DateTime month = _month ?? DateTime(today.year, today.month);
        final DateTime? selectedDate =
            _selectedDate ?? _defaultDateFor(month, byDate, startDate, today);

        return SingleChildScrollView(
          controller: _scrollController,
          padding: EdgeInsets.only(bottom: widget.bottomPadding),
          child: Column(
            children: <Widget>[
              RecordPanel(
                title: "나의 기록",
                child: Column(
                  children: <Widget>[
                    widget.tabs,
                    const SizedBox(height: AppSpacing.s20),
                    if (_expanded)
                      _buildCalendar(
                        month: month,
                        today: today,
                        startDate: startDate,
                        byDate: byDate,
                        selectedDate: selectedDate,
                      )
                    else
                      const WeekStarCard(),
                    const SizedBox(height: AppSpacing.s16),
                    _ExpandButton(
                      expanded: _expanded,
                      onTap: () => setState(() {
                        _expanded = !_expanded;
                        _month = null;
                        _selectedDate = null;
                      }),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
                child: _expanded
                    ? _buildSelectedDay(selectedDate, byDate, today)
                    : _buildJournal(records, today, startDate),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 처음에는 그 달에서 가장 최근에 글을 쓴 날을 고른다.
  DateTime? _defaultDateFor(
    DateTime month,
    Map<DateTime, TodayQuestionRecord> byDate,
    DateTime startDate,
    DateTime today,
  ) {
    final DateTime lastDay = DateTime(month.year, month.month + 1, 0);
    final DateTime last = lastDay.isAfter(today) ? today : lastDay;
    for (int day = last.day; day >= 1; day--) {
      final DateTime date = DateTime(month.year, month.month, day);
      if (byDate.containsKey(date)) {
        return date;
      }
    }
    return last.isBefore(startDate) ? null : last;
  }

  Widget _buildCalendar({
    required DateTime month,
    required DateTime today,
    required DateTime startDate,
    required Map<DateTime, TodayQuestionRecord> byDate,
    required DateTime? selectedDate,
  }) {
    final BrandScale brand = context.appBrandScale;
    final int recordedDays = byDate.keys
        .where(
          (DateTime date) =>
              date.year == month.year && date.month == month.month,
        )
        .length;
    final DateTime minMonth = DateTime(startDate.year, startDate.month);
    final DateTime maxMonth = DateTime(today.year, today.month);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            InkWell(
              borderRadius: AppRadius.br8,
              onTap: () async {
                final DateTime? picked = await widget.onPickMonth(month);
                if (mounted && picked != null) {
                  _moveMonth(picked);
                }
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    "${month.year}.${month.month.toString().padLeft(2, "0")}",
                    style: AppTypography.headingSmall.copyWith(
                      color: AppNeutralColors.grey900,
                      fontWeight: FontWeight.w700,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 24,
                    color: AppNeutralColors.grey900,
                  ),
                ],
              ),
            ),
            const Spacer(),
            Text(
              "$recordedDays일 썼어요",
              style: AppTypography.bodySmallSemiBold.copyWith(
                color: brand.c600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        GestureDetector(
          onHorizontalDragEnd: (DragEndDetails details) {
            final double velocity = details.primaryVelocity ?? 0;
            if (velocity.abs() < 200) {
              return;
            }
            final DateTime next = DateTime(
              month.year,
              month.month + (velocity < 0 ? 1 : -1),
            );
            if (!next.isBefore(minMonth) && !next.isAfter(maxMonth)) {
              _moveMonth(next);
            }
          },
          child: RecordMonthCalendar(
            month: month,
            today: today,
            startDate: startDate,
            recordByDate: byDate,
            moodByDateKey: _moodByDateKey,
            selectedDate: selectedDate,
            onSelect: (DateTime date) => setState(() {
              _month = month;
              _selectedDate = date;
            }),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        Text(
          "기분을 고른 날은 스티커, 글만 쓴 날은 별로 보여요.",
          style: AppTypography.captionSmall.copyWith(
            color: AppNeutralColors.grey600,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedDay(
    DateTime? date,
    Map<DateTime, TodayQuestionRecord> byDate,
    DateTime today,
  ) {
    if (date == null) {
      return const SizedBox.shrink();
    }
    final TodayQuestionRecord? record = byDate[date];
    if (record != null) {
      return JournalRecordCard(
        date: date,
        record: record,
        moodIndex: _moodByDateKey[journalDateKey(date)],
      );
    }
    if (date == today) {
      return const _WriteTodayCard(message: "오늘 글이 아직 비어 있어요");
    }
    return JournalBlankCard(item: JournalBlankItem(from: date, to: date));
  }

  Widget _buildJournal(
    List<TodayQuestionRecord> records,
    DateTime today,
    DateTime startDate,
  ) {
    if (records.isEmpty) {
      return const _WriteTodayCard(message: "첫 글을 써볼까요?");
    }
    final List<JournalMonth> months = buildJournalMonths(
      records: records,
      today: today,
      startDate: startDate,
      filter: _filter,
      moodByDateKey: _moodByDateKey,
    );
    _totalCount = months.fold<int>(
      0,
      (int sum, JournalMonth month) => sum + month.items.length,
    );

    final List<Widget> sections = <Widget>[];
    int remaining = _visibleCount;
    for (final JournalMonth month in months) {
      if (remaining <= 0) {
        break;
      }
      final List<JournalItem> items = month.items
          .take(remaining)
          .toList(growable: false);
      remaining -= items.length;
      sections.add(
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s32),
          child: _MonthSection(
            month: month,
            items: items,
            moodByDateKey: _moodByDateKey,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _PastTodayCard(records: records, today: today),
        _FilterChips(selected: _filter, onSelected: _selectFilter),
        if (sections.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s64),
            child: Text(
              "아직 모인 글이 없어요",
              textAlign: TextAlign.center,
              style: AppTypography.bodyMediumMedium.copyWith(
                color: AppNeutralColors.grey600,
              ),
            ),
          )
        else
          ...sections,
      ],
    );
  }
}

class _ExpandButton extends StatelessWidget {
  const _ExpandButton({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: double.infinity,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              expanded ? "접기" : "한 달 보기",
              style: AppTypography.bodySmallSemiBold.copyWith(
                color: brand.c600,
              ),
            ),
            Icon(
              expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              size: 20,
              color: brand.c600,
            ),
          ],
        ),
      ),
    );
  }
}

/// 오늘 질문에 작년 이전 글이 있을 때만 보여준다.
class _PastTodayCard extends StatelessWidget {
  const _PastTodayCard({required this.records, required this.today});

  final List<TodayQuestionRecord> records;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return ValueListenableBuilder<TodayQuestionPromptState>(
      valueListenable: TodayQuestionPromptStore.instance,
      builder: (BuildContext context, TodayQuestionPromptState prompt, _) {
        if (!prompt.hasLoaded) {
          return const SizedBox.shrink();
        }
        final String question = prompt.currentQuestionText;
        final List<AnnualRecordEntry> entries = buildAnnualRecordEntries(
          records: records,
          question: question,
          baseDate: today,
        );
        final List<AnnualRecordEntry> pastEntries = entries
            .where((AnnualRecordEntry e) => e.year < today.year)
            .toList(growable: false);
        if (pastEntries.isEmpty) {
          return const SizedBox.shrink();
        }
        final int gap = today.year - pastEntries.last.year;
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s32),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              borderRadius: AppRadius.br16,
              boxShadow: appSoftCardShadow,
            ),
            child: Material(
              color: AppNeutralColors.white,
              borderRadius: AppRadius.br16,
              child: InkWell(
                borderRadius: AppRadius.br16,
                onTap: () => openAnnualRecord(
                  context,
                  question: question,
                  entries: entries,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 20, 16),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: brand.panel,
                          shape: BoxShape.circle,
                        ),
                        child: const AppEmojiText(
                          "🕰️",
                          style: TextStyle(fontSize: 18),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              gap == 1 ? "작년 오늘의 나" : "$gap년 전 오늘의 나",
                              style: AppTypography.bodySmallSemiBold.copyWith(
                                color: brand.c600,
                              ),
                            ),
                            Text(
                              question.replaceAll("\n", " "),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyMediumSemiBold.copyWith(
                                color: AppNeutralColors.grey900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_right,
                        size: 20,
                        color: AppNeutralColors.grey600,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onSelected});

  final JournalFilter selected;
  final ValueChanged<JournalFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Wrap(
      spacing: AppSpacing.s8,
      runSpacing: AppSpacing.s8,
      children: <Widget>[
        for (final JournalFilter filter in JournalFilter.values)
          Semantics(
            button: true,
            selected: filter == selected,
            child: GestureDetector(
              onTap: () => onSelected(filter),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.s6,
                ),
                decoration: BoxDecoration(
                  color: filter == selected
                      ? brand.panel
                      : AppNeutralColors.white,
                  borderRadius: AppRadius.br20,
                  border: Border.all(
                    color: filter == selected
                        ? brand.c500
                        : Colors.transparent,
                  ),
                ),
                child: Text(
                  filter.label,
                  style: AppTypography.bodySmallSemiBold.copyWith(
                    color: filter == selected
                        ? brand.c600
                        : AppNeutralColors.grey600,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MonthSection extends StatelessWidget {
  const _MonthSection({
    required this.month,
    required this.items,
    required this.moodByDateKey,
  });

  final JournalMonth month;
  final List<JournalItem> items;
  final Map<String, int> moodByDateKey;

  @override
  Widget build(BuildContext context) {
    final int? longestDay = month.longestDay;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          "${month.year}년 ${month.month}월",
          style: AppTypography.headingSmall.copyWith(
            color: AppNeutralColors.grey900,
            height: 1.5,
          ),
        ),
        const SizedBox(height: AppSpacing.s2),
        Text(
          longestDay == null
              ? "${month.recordedDayCount}일 썼어요."
              : "${month.recordedDayCount}일 썼어요. "
                    "제일 길게 쓴 날은 $longestDay일이에요.",
          style: AppTypography.bodySmallMedium.copyWith(
            color: AppNeutralColors.grey600,
          ),
        ),
        for (final JournalItem item in items) ...<Widget>[
          const SizedBox(height: AppSpacing.s12),
          switch (item) {
            JournalRecordItem() => JournalRecordCard(
              date: item.date,
              record: item.record,
              moodIndex: moodByDateKey[journalDateKey(item.date)],
            ),
            JournalBlankItem() => JournalBlankCard(item: item),
          },
        ],
      ],
    );
  }
}

class _WriteTodayCard extends StatelessWidget {
  const _WriteTodayCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s24),
      decoration: const BoxDecoration(
        color: AppNeutralColors.white,
        borderRadius: AppRadius.br16,
        boxShadow: appSoftCardShadow,
      ),
      child: Column(
        children: <Widget>[
          const RecordPanelCharacter(size: 80),
          const SizedBox(height: AppSpacing.s8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.heading2XSmall.copyWith(
              color: AppNeutralColors.grey900,
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: TextButton(
              onPressed: () => HomeScreen.openTodayQuestionAnswer(context),
              style: TextButton.styleFrom(
                backgroundColor: brand.panel,
                foregroundColor: brand.c600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                "오늘의 질문에 답하기",
                style: AppTypography.bodySmallSemiBold.copyWith(
                  color: brand.c600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
