import "dart:async";

import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../../core/kst_date_time.dart";
import "../../design_system/design_system.dart";
import "../../design_system/tokens/app_panel_colors.dart";
import "ai_report_period_defaults.dart";
import "my_records_visibility.dart";
import "../navigation/main_tab_shell.dart";
import "../profile/user_profile_events.dart";
import "../profile/user_profile_prefs.dart";
import "../question/today_question_store.dart";
import "../report/ai_report_cache_store.dart";
import "../report/ai_report_timeline.dart";
import "../report/period_report_aggregation_service.dart";
import "../report/report_api_client.dart";
import "../report/report_aggregation_service.dart";
import "../report/report_detail.dart";
import "../report/report_models.dart";
import "../report/weekly_report_schedule.dart";
import "../report/report_source_signature.dart";
import "record_journal_tab.dart";
import "record_panel.dart";
import "report_detail_view.dart";

class MyRecordsScreen extends StatefulWidget {
  const MyRecordsScreen({super.key, this.showNavigationBar = true});

  final bool showNavigationBar;

  static const String _profileBucketlistAsset =
      "assets/images/record/profile_bucketlist.webp";
  static const String _profileInsightAsset =
      "assets/images/record/profile_insight.webp";
  static const String _profileRecordPatternAsset =
      "assets/images/record/profile_record_pattern.webp";

  @override
  State<MyRecordsScreen> createState() => _MyRecordsScreenState();
}

class _MyRecordsScreenState extends State<MyRecordsScreen> {
  static const String _installMonthKey = "my_records_install_month";
  static const String _installDateKey = "my_records_install_date";
  static const String _installDateSchemaVersionKey =
      "my_records_install_date_schema_version";
  static const int _installDateSchemaVersion = 1;
  static const double _bottomShadowBuffer = 8;

  late int _selectedYear;
  late int _selectedMonth;
  late DateTime _maxMonth;
  DateTime? _installMonth;
  DateTime? _installDate;
  String _nickname = "";
  int _tabIndex = 0;

  /// 리포트는 처음 열 때부터 불러온다.
  bool _didOpenReport = false;

  /// 고른 리포트의 설명과 한 문장. 위쪽 패널에 보여준다.
  final ValueNotifier<_ReportPanelInfo> _reportPanelInfo =
      ValueNotifier<_ReportPanelInfo>(const _ReportPanelInfo());

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    _maxMonth = DateTime(now.year, now.month);
    // 이번 달 리포트가 아직 없으면 지난달부터 보여준다.
    final bool hasReportThisMonth = buildWeeklyAiReportTimelineOptions(
      year: now.year,
      month: now.month,
      now: nowInKst(),
    ).any((AiReportTimelineOption option) => option.enabled);
    final DateTime reportMonth = hasReportThisMonth
        ? _maxMonth
        : DateTime(now.year, now.month - 1);
    _selectedYear = reportMonth.year;
    _selectedMonth = reportMonth.month;
    TodayQuestionStore.instance.addListener(_handleRecordsChanged);
    UserProfileEvents.nicknameRevision.addListener(_handleNicknameChanged);
    _loadInstallMonth();
    _loadNickname();
  }

  @override
  void dispose() {
    TodayQuestionStore.instance.removeListener(_handleRecordsChanged);
    UserProfileEvents.nicknameRevision.removeListener(_handleNicknameChanged);
    _reportPanelInfo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    final double bottomPadding =
        AppNavigationBar.totalHeight(context) +
        AppSpacing.s40 +
        _bottomShadowBuffer;
    final Widget tabs = RecordSegmentedTabs(
      labels: const <String>["기록", "리포트"],
      selectedIndex: _tabIndex,
      onChanged: (int index) => setState(() {
        _tabIndex = index;
        _didOpenReport = _didOpenReport || index == 1;
      }),
    );
    return Scaffold(
      backgroundColor: brand.bg,
      body: Padding(
        padding: EdgeInsets.zero,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              // 탭을 오가도 각 탭의 스크롤 위치를 유지한다.
              child: IndexedStack(
                index: _tabIndex,
                children: <Widget>[
                  RecordJournalTab(
                    tabs: tabs,
                    startDate: _installDate,
                    onPickMonth: _pickMonth,
                    bottomPadding: bottomPadding,
                  ),
                  if (_didOpenReport)
                    _buildReportTab(tabs, bottomPadding)
                  else
                    const SizedBox.shrink(),
                ],
              ),
            ),
            if (widget.showNavigationBar)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: AppNavigationBar(
                  currentIndex: 2,
                  onTap: (int index) {
                    if (index == 2) {
                      return;
                    }
                    MainTabShell.replace(context, index: index);
                  },
                  items: const <AppNavigationBarItemData>[
                    AppNavigationBarItemData(
                      label: "오늘의 질문",
                      icon: Icons.home_outlined,
                    ),
                    AppNavigationBarItemData(
                      label: "버킷리스트",
                      icon: Icons.format_list_bulleted,
                    ),
                    AppNavigationBarItemData(
                      label: "나의기록",
                      icon: Icons.assignment_outlined,
                    ),
                    AppNavigationBarItemData(
                      label: "더보기",
                      icon: Icons.more_horiz,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportTab(Widget tabs, double bottomPadding) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Column(
        children: <Widget>[
          RecordPanel(
            title: "나의 기록",
            child: Column(
              children: <Widget>[
                tabs,
                const SizedBox(height: AppSpacing.s20),
                ValueListenableBuilder<_ReportPanelInfo>(
                  valueListenable: _reportPanelInfo,
                  builder: (BuildContext context, _ReportPanelInfo info, _) {
                    final bool hasNickname = _nickname.isNotEmpty;
                    final bool hasHeadline = info.headline.isNotEmpty;
                    return RecordPanelHeadline(
                      caption: info.caption,
                      highlight: hasNickname ? _nickname : null,
                      headline: switch ((hasNickname, hasHeadline)) {
                        (true, true) => "님은\n${info.headline}",
                        (true, false) => "님의\n기록 리포트",
                        (false, true) => "나는\n${info.headline}",
                        (false, false) => "나의\n기록 리포트",
                      },
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                InkWell(
                  borderRadius: AppRadius.br8,
                  onTap: _handleTapReportMonth,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        "$_selectedYear.${_selectedMonth.toString().padLeft(2, "0")}",
                        style: AppTypography.headingSmall.copyWith(
                          color: AppNeutralColors.grey900,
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
                const SizedBox(height: AppSpacing.s16),
                _AiReportEntryCard(
                  selectedYear: _selectedYear,
                  selectedMonth: _selectedMonth,
                  nickname: _nickname,
                  panelInfo: _reportPanelInfo,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleTapReportMonth() async {
    final DateTime? picked = await _pickMonth(
      DateTime(_selectedYear, _selectedMonth),
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() {
      _selectedYear = picked.year;
      _selectedMonth = picked.month;
    });
  }

  Future<DateTime?> _pickMonth(DateTime month) async {
    final DateTime minMonth = _installMonth ?? _maxMonth;
    final DateTime initialMonth = _clampMonth(month, minMonth, _maxMonth);
    final _YearMonthSelection? picked =
        await showGeneralDialog<_YearMonthSelection>(
          context: context,
          barrierColor: const Color(0x40000000),
          barrierDismissible: true,
          barrierLabel: "year-month-picker",
          transitionDuration: const Duration(milliseconds: 120),
          pageBuilder:
              (
                BuildContext context,
                Animation<double> animation,
                Animation<double> secondaryAnimation,
              ) {
                return _YearMonthPickerDialog(
                  initialYear: initialMonth.year,
                  initialMonth: initialMonth.month,
                  minMonth: minMonth,
                  maxMonth: _maxMonth,
                );
              },
          transitionBuilder:
              (
                BuildContext context,
                Animation<double> animation,
                Animation<double> secondaryAnimation,
                Widget child,
              ) {
                return FadeTransition(
                  opacity: CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOut,
                  ),
                  child: child,
                );
              },
        );
    return picked == null ? null : DateTime(picked.year, picked.month);
  }

  Future<void> _loadInstallMonth() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final DateTime now = DateTime.now();
    final int schemaVersion = prefs.getInt(_installDateSchemaVersionKey) ?? 0;
    int? savedMillis = prefs.getInt(_installDateKey);
    if (schemaVersion < _installDateSchemaVersion || savedMillis == null) {
      savedMillis = DateTime(
        now.year,
        now.month,
        now.day,
      ).millisecondsSinceEpoch;
      await prefs.setInt(_installDateKey, savedMillis);
      await prefs.setInt(
        _installDateSchemaVersionKey,
        _installDateSchemaVersion,
      );
    }
    final DateTime storedDate = DateTime.fromMillisecondsSinceEpoch(
      savedMillis,
    );
    final DateTime installDate = DateTime(
      storedDate.year,
      storedDate.month,
      storedDate.day,
    );
    final DateTime resolvedInstallDate =
        resolveMyRecordsVisibleStartDate(
          storedInstallDate: installDate,
          records: TodayQuestionStore.instance.value,
        ) ??
        installDate;
    final DateTime installMonth = _monthOnly(resolvedInstallDate);
    await _persistInstallDate(
      prefs: prefs,
      installDate: resolvedInstallDate,
      installMonth: installMonth,
    );
    if (!mounted) return;
    setState(() {
      _installDate = resolvedInstallDate;
      _installMonth = installMonth;
      final DateTime selected = _clampMonth(
        DateTime(_selectedYear, _selectedMonth),
        installMonth,
        _maxMonth,
      );
      _selectedYear = selected.year;
      _selectedMonth = selected.month;
    });
  }

  void _handleRecordsChanged() {
    unawaited(_syncVisibleStartDateWithRecords());
  }

  void _handleNicknameChanged() {
    unawaited(_loadNickname());
  }

  Future<void> _syncVisibleStartDateWithRecords() async {
    final DateTime? nextInstallDate = resolveMyRecordsVisibleStartDate(
      storedInstallDate: _installDate,
      records: TodayQuestionStore.instance.value,
    );
    if (nextInstallDate == null) {
      return;
    }
    final DateTime normalized = DateTime(
      nextInstallDate.year,
      nextInstallDate.month,
      nextInstallDate.day,
    );
    if (_installDate != null &&
        normalized.millisecondsSinceEpoch ==
            _installDate!.millisecondsSinceEpoch) {
      return;
    }

    final DateTime installMonth = _monthOnly(normalized);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await _persistInstallDate(
      prefs: prefs,
      installDate: normalized,
      installMonth: installMonth,
    );

    if (!mounted) {
      return;
    }
    setState(() {
      _installDate = normalized;
      _installMonth = installMonth;
      final DateTime selected = _clampMonth(
        DateTime(_selectedYear, _selectedMonth),
        installMonth,
        _maxMonth,
      );
      _selectedYear = selected.year;
      _selectedMonth = selected.month;
    });
  }

  Future<void> _loadNickname() async {
    final String? saved = await UserProfilePrefs.getNickname();
    if (!mounted) {
      return;
    }
    final String trimmed = saved?.trim() ?? "";
    setState(() {
      _nickname = trimmed;
    });
  }

  DateTime _monthOnly(DateTime value) => DateTime(value.year, value.month);

  Future<void> _persistInstallDate({
    required SharedPreferences prefs,
    required DateTime installDate,
    required DateTime installMonth,
  }) async {
    await prefs.setInt(_installDateKey, installDate.millisecondsSinceEpoch);
    await prefs.setInt(_installMonthKey, installMonth.millisecondsSinceEpoch);
    await prefs.setInt(_installDateSchemaVersionKey, _installDateSchemaVersion);
  }

  DateTime _clampMonth(DateTime value, DateTime min, DateTime max) {
    final DateTime month = _monthOnly(value);
    if (month.isBefore(min)) return min;
    if (month.isAfter(max)) return max;
    return month;
  }
}

class _ReportPanelInfo {
  const _ReportPanelInfo({
    this.caption = "그동안 쓴 글을 모아 보여드려요",
    this.headline = "",
  });

  final String caption;
  final String headline;

  @override
  bool operator ==(Object other) =>
      other is _ReportPanelInfo &&
      other.caption == caption &&
      other.headline == headline;

  @override
  int get hashCode => Object.hash(caption, headline);
}

enum _AiReportPeriod { weekly, monthly, quarterly, yearly }

enum _AiSecondaryChipState { selected, defaultState, disabled }

class _AiSecondaryChipData {
  const _AiSecondaryChipData({
    required this.label,
    required this.state,
    this.onTap,
  });

  final String label;
  final _AiSecondaryChipState state;
  final VoidCallback? onTap;
}

class _AiReportEntryCard extends StatefulWidget {
  const _AiReportEntryCard({
    required this.selectedYear,
    required this.selectedMonth,
    required this.nickname,
    required this.panelInfo,
  });

  final int selectedYear;
  final int selectedMonth;
  final String nickname;
  final ValueNotifier<_ReportPanelInfo> panelInfo;

  @override
  State<_AiReportEntryCard> createState() => _AiReportEntryCardState();
}

class _AiReportEntryCardState extends State<_AiReportEntryCard>
    with WidgetsBindingObserver {
  _AiReportPeriod _selected = _AiReportPeriod.weekly;
  bool _didUserSelectPeriod = false;
  final ReportAggregationService _weeklyAggregationService =
      const ReportAggregationService();
  final PeriodReportAggregationService _periodAggregationService =
      const PeriodReportAggregationService();
  final ReportApiClient _apiClient = ReportApiClient();
  final AiReportCacheStore _cacheStore = const AiReportCacheStore();
  final Map<String, CachedAiReportEntry> _cachedReports =
      <String, CachedAiReportEntry>{};
  final Map<String, _AiGeneratedReportLoadState> _reportStates =
      <String, _AiGeneratedReportLoadState>{};
  String? _selectedWeeklyOptionId;
  int? _selectedMonthlyMonth;
  int? _selectedQuarter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selected = _defaultSelectedPeriod(now: nowInKst());
    TodayQuestionStore.instance.addListener(_handleRecordsChanged);
    unawaited(_bootstrapAiReports());
  }

  @override
  void dispose() {
    TodayQuestionStore.instance.removeListener(_handleRecordsChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 지난 기간의 빈 날을 채우면 보고 있던 리포트를 새 답변으로 다시 만든다.
  void _handleRecordsChanged() {
    if (!mounted) {
      return;
    }
    final _AiReportTarget? target = _selectedTarget();
    final CachedAiReportEntry? cachedEntry = target == null
        ? null
        : _cachedReports[target.cacheKey];
    if (target == null ||
        cachedEntry == null ||
        cachedEntry.effectiveSourceSignature == _sourceSignatureFor(target)) {
      return;
    }
    unawaited(_ensureSelectedReportLoaded());
  }

  String _sourceSignatureFor(_AiReportTarget target) {
    return reportSourceSignature(
      records: TodayQuestionStore.instance.value,
      startDate: target.startDate,
      endDate: target.endDate,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncDefaultSelectedPeriodIfNeeded();
      setState(() {
        _syncTimelineSelections();
      });
      unawaited(_ensureSelectedReportLoaded());
    }
  }

  @override
  void didUpdateWidget(covariant _AiReportEntryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedYear != widget.selectedYear ||
        oldWidget.selectedMonth != widget.selectedMonth) {
      _didUserSelectPeriod = false;
      setState(() {
        _selected = _defaultSelectedPeriod(now: nowInKst());
        _selectedWeeklyOptionId = null;
        _selectedMonthlyMonth = null;
        _selectedQuarter = null;
        _syncTimelineSelections(force: true);
      });
      unawaited(_ensureSelectedReportLoaded(forceRefresh: true));
    }
  }

  Future<void> _bootstrapAiReports() async {
    await TodayQuestionStore.instance.initialize();
    final Map<String, CachedAiReportEntry> cached = await _cacheStore.readAll();
    if (!mounted) {
      return;
    }
    setState(() {
      _cachedReports
        ..clear()
        ..addAll(cached);
      _reportStates
        ..clear()
        ..addEntries(
          cached.entries.map(
            (MapEntry<String, CachedAiReportEntry> entry) =>
                MapEntry<String, _AiGeneratedReportLoadState>(
                  entry.key,
                  _AiGeneratedReportLoadState.success(
                    report: entry.value.report,
                    payload: entry.value.payload,
                    generatedAt: entry.value.generatedAt,
                  ),
                ),
          ),
        );
      _syncTimelineSelections(force: true);
    });
    await _ensureSelectedReportLoaded(forceRefresh: true);
  }

  _AiReportPeriod _defaultSelectedPeriod({required DateTime now}) {
    return shouldDefaultAiReportToMonthly(
          year: widget.selectedYear,
          month: widget.selectedMonth,
          now: now,
        )
        ? _AiReportPeriod.monthly
        : _AiReportPeriod.weekly;
  }

  void _syncDefaultSelectedPeriodIfNeeded() {
    if (_didUserSelectPeriod) {
      return;
    }
    final _AiReportPeriod next = _defaultSelectedPeriod(now: nowInKst());
    if (next == _selected || !mounted) {
      return;
    }
    setState(() {
      _selected = next;
      _syncTimelineSelections();
    });
  }

  void _handlePeriodTap(_AiReportPeriod period) {
    setState(() {
      _didUserSelectPeriod = true;
      _selected = period;
      _syncTimelineSelections();
    });
    unawaited(_ensureSelectedReportLoaded(forceRefresh: true));
  }

  void _handleSecondaryChipTap(AiReportTimelineOption option) {
    if (!option.enabled) {
      return;
    }
    setState(() {
      switch (_selected) {
        case _AiReportPeriod.weekly:
          _selectedWeeklyOptionId = option.id;
        case _AiReportPeriod.monthly:
          _selectedMonthlyMonth = option.startDate.month;
        case _AiReportPeriod.quarterly:
          _selectedQuarter = _quarterFromMonth(option.startDate.month);
        case _AiReportPeriod.yearly:
          break;
      }
    });
    unawaited(_ensureSelectedReportLoaded(forceRefresh: true));
  }

  DateTime _firstRecordDate() {
    DateTime? earliest;
    for (final TodayQuestionRecord record
        in TodayQuestionStore.instance.value) {
      final DateTime displayDate = myRecordsDisplayDate(record);
      final DateTime normalized = DateTime(
        displayDate.year,
        displayDate.month,
        displayDate.day,
      );
      if (earliest == null || normalized.isBefore(earliest)) {
        earliest = normalized;
      }
    }
    return earliest ?? DateTime(widget.selectedYear, widget.selectedMonth, 1);
  }

  List<AiReportTimelineOption> _weeklyOptions() {
    return buildWeeklyAiReportTimelineOptions(
      year: widget.selectedYear,
      month: widget.selectedMonth,
      now: nowInKst(),
    );
  }

  List<AiReportTimelineOption> _monthlyOptions() {
    return buildMonthlyAiReportTimelineOptions(
      year: widget.selectedYear,
      firstRecordDate: _firstRecordDate(),
      now: nowInKst(),
    );
  }

  List<AiReportTimelineOption> _quarterlyOptions() {
    return buildQuarterlyAiReportTimelineOptions(
      year: widget.selectedYear,
      firstRecordDate: _firstRecordDate(),
      now: nowInKst(),
    );
  }

  AiReportTimelineOption _yearlyOption() {
    return buildYearlyAiReportTimelineOption(
      year: widget.selectedYear,
      now: nowInKst(),
    );
  }

  void _syncTimelineSelections({bool force = false}) {
    final List<AiReportTimelineOption> weeklyOptions = _weeklyOptions();
    final List<AiReportTimelineOption> monthlyOptions = _monthlyOptions();
    final List<AiReportTimelineOption> quarterlyOptions = _quarterlyOptions();

    if (force ||
        !weeklyOptions.any(
          (AiReportTimelineOption option) =>
              option.id == _selectedWeeklyOptionId,
        )) {
      _selectedWeeklyOptionId =
          _defaultWeeklyOption(weeklyOptions)?.id ?? _selectedWeeklyOptionId;
    }

    if (force ||
        !monthlyOptions.any(
          (AiReportTimelineOption option) =>
              option.startDate.month == _selectedMonthlyMonth,
        )) {
      _selectedMonthlyMonth =
          _defaultMonthlyOption(monthlyOptions)?.startDate.month ??
          _selectedMonthlyMonth;
    }

    if (force ||
        !quarterlyOptions.any(
          (AiReportTimelineOption option) =>
              _quarterFromMonth(option.startDate.month) == _selectedQuarter,
        )) {
      _selectedQuarter = _defaultQuarterlyOption(quarterlyOptions) == null
          ? _selectedQuarter
          : _quarterFromMonth(
              _defaultQuarterlyOption(quarterlyOptions)!.startDate.month,
            );
    }
  }

  AiReportTimelineOption? _defaultWeeklyOption(
    List<AiReportTimelineOption> options,
  ) {
    for (int index = options.length - 1; index >= 0; index--) {
      final AiReportTimelineOption option = options[index];
      if (option.enabled) {
        return option;
      }
    }
    return options.isEmpty ? null : options.first;
  }

  AiReportTimelineOption? _defaultMonthlyOption(
    List<AiReportTimelineOption> options,
  ) {
    for (final AiReportTimelineOption option in options) {
      if (option.startDate.month == widget.selectedMonth && option.enabled) {
        return option;
      }
    }
    for (int index = options.length - 1; index >= 0; index--) {
      if (options[index].enabled) {
        return options[index];
      }
    }
    return options.isEmpty ? null : options.first;
  }

  AiReportTimelineOption? _defaultQuarterlyOption(
    List<AiReportTimelineOption> options,
  ) {
    final int selectedQuarter = _quarterFromMonth(widget.selectedMonth);
    for (final AiReportTimelineOption option in options) {
      if (_quarterFromMonth(option.startDate.month) == selectedQuarter &&
          option.enabled) {
        return option;
      }
    }
    for (int index = options.length - 1; index >= 0; index--) {
      if (options[index].enabled) {
        return options[index];
      }
    }
    return options.isEmpty ? null : options.first;
  }

  String _weeklyRangeLabel(DateTime start, DateTime end) {
    final String startMonth = start.month.toString().padLeft(2, "0");
    final String startDay = start.day.toString().padLeft(2, "0");
    final String endMonth = end.month.toString().padLeft(2, "0");
    final String endDay = end.day.toString().padLeft(2, "0");
    return "$startMonth.$startDay - $endMonth.$endDay";
  }

  String _nextGenerationLabel(DateTime dateTime) {
    final List<String> weekdays = <String>["월", "화", "수", "목", "금", "토", "일"];
    final String month = dateTime.month.toString().padLeft(2, "0");
    final String day = dateTime.day.toString().padLeft(2, "0");
    final String weekday = weekdays[dateTime.weekday - 1];
    final String hour = dateTime.hour.toString().padLeft(2, "0");
    final String minute = dateTime.minute.toString().padLeft(2, "0");
    return "$month.$day($weekday) $hour:$minute";
  }

  int _quarterFromMonth(int month) => ((month - 1) ~/ 3) + 1;

  AiReportTimelineOption? _selectedWeeklyOption() {
    for (final AiReportTimelineOption option in _weeklyOptions()) {
      if (option.id == _selectedWeeklyOptionId) {
        return option;
      }
    }
    return _defaultWeeklyOption(_weeklyOptions());
  }

  AiReportTimelineOption? _selectedMonthlyOption() {
    for (final AiReportTimelineOption option in _monthlyOptions()) {
      if (option.startDate.month == _selectedMonthlyMonth) {
        return option;
      }
    }
    return _defaultMonthlyOption(_monthlyOptions());
  }

  AiReportTimelineOption? _selectedQuarterlyOption() {
    for (final AiReportTimelineOption option in _quarterlyOptions()) {
      if (_quarterFromMonth(option.startDate.month) == _selectedQuarter) {
        return option;
      }
    }
    return _defaultQuarterlyOption(_quarterlyOptions());
  }

  AiReportTimelineOption? _selectedTimelineOption() {
    return switch (_selected) {
      _AiReportPeriod.weekly => _selectedWeeklyOption(),
      _AiReportPeriod.monthly => _selectedMonthlyOption(),
      _AiReportPeriod.quarterly => _selectedQuarterlyOption(),
      _AiReportPeriod.yearly => _yearlyOption(),
    };
  }

  _AiReportTarget? _selectedTarget() {
    final AiReportTimelineOption? option = _selectedTimelineOption();
    if (option == null) {
      return null;
    }

    final String summaryTitle = switch (_selected) {
      _AiReportPeriod.weekly =>
        "${_weeklyRangeLabel(option.startDate, option.endDate)} 요약",
      _AiReportPeriod.monthly => "${option.startDate.month}월 요약",
      _AiReportPeriod.quarterly =>
        "${_quarterFromMonth(option.startDate.month)}분기 요약",
      _AiReportPeriod.yearly => "${option.startDate.year}년 요약",
    };

    final String actionTitle = switch (_selected) {
      _AiReportPeriod.yearly => "내년엔 이렇게 해볼까요?",
      _ => "이렇게 해볼까요?",
    };

    return _AiReportTarget(
      cacheKey: option.id,
      period: _selected,
      startDate: option.startDate,
      endDate: option.endDate,
      generatedAt: option.generatedAt,
      summaryTitle: summaryTitle,
      actionTitle: actionTitle,
      enabled: option.enabled,
    );
  }

  /// 예전 형식에서 새 형식으로 바꿔 본 리포트. 앱을 켠 동안 한 번만 시도한다.
  static final Set<String> _upgradedReportKeys = <String>{};

  Future<void> _ensureSelectedReportLoaded({bool forceRefresh = false}) async {
    final _AiReportTarget? target = _selectedTarget();
    if (target == null || !target.enabled) {
      return;
    }

    final CachedAiReportEntry? cachedEntry = _cachedReports[target.cacheKey];
    final _AiGeneratedReportLoadState current =
        _reportStates[target.cacheKey] ??
        const _AiGeneratedReportLoadState.idle();
    if (!forceRefresh &&
        current.status == _AiGeneratedReportLoadStatus.loading) {
      return;
    }

    // 기록을 불러오기 전에 비교하면 모두 달라진 것처럼 보이므로 먼저 기다린다.
    await TodayQuestionStore.instance.initialize();
    if (!mounted) {
      return;
    }

    if (_recordCountFor(target) == 0) {
      return;
    }

    // 답변이 그대로면 저장해 둔 리포트를 보여주고, 달라졌을 때만 다시 만든다.
    // 예전 형식의 리포트는 열어 봤을 때 새 형식으로 한 번 바꾼다.
    final String sourceSignature = _sourceSignatureFor(target);
    if (cachedEntry != null &&
        (cachedEntry.report.detail != null ||
            !_upgradedReportKeys.add(target.cacheKey)) &&
        !_shouldRefreshStaleAiReport(cachedEntry.report) &&
        cachedEntry.effectiveSourceSignature == sourceSignature) {
      setState(() {
        _reportStates[target.cacheKey] = _AiGeneratedReportLoadState.success(
          report: cachedEntry.report,
          payload: cachedEntry.payload,
          generatedAt: cachedEntry.generatedAt,
        );
      });
      return;
    }

    setState(() {
      _reportStates[target.cacheKey] =
          const _AiGeneratedReportLoadState.loading();
    });

    try {
      late final ReportAnalyzePayload payload;
      late final WeeklyAiReport report;
      String savedSignature = sourceSignature;

      debugPrint(
        "[ai_report] request api ${target.cacheKey} "
        "period=${target.period.name} force=$forceRefresh",
      );

      switch (target.period) {
        case _AiReportPeriod.weekly:
          final WeeklyAggregationSnapshot snapshot =
              await _weeklyAggregationService.buildWeeklySnapshotForWindow(
                startDate: target.startDate,
                endDate: target.endDate,
              );
          payload = snapshot.payload;
          final WeeklyAiReport fallbackReport = snapshot.recordedDays < 3
              ? _weeklyAggregationService.buildCompactLocalFallbackReport(
                  snapshot,
                )
              : _weeklyAggregationService.buildLocalFallbackReport(snapshot);
          try {
            report = await _fetchWeeklyReport(snapshot);
          } catch (error) {
            debugPrint(
              "[ai_report] weekly api failed; use personalized fallback "
              "${target.cacheKey}: $error",
            );
            report = cachedEntry?.report.isFromOpenAi == true
                ? cachedEntry!.report
                : fallbackReport;
            savedSignature = cachedEntry?.report.isFromOpenAi == true
                ? cachedEntry!.effectiveSourceSignature
                : sourceSignature;
          }
        case _AiReportPeriod.monthly:
        case _AiReportPeriod.quarterly:
        case _AiReportPeriod.yearly:
          final ReportPeriod period = switch (target.period) {
            _AiReportPeriod.monthly => ReportPeriod.monthly,
            _AiReportPeriod.quarterly => ReportPeriod.quarterly,
            _AiReportPeriod.yearly => ReportPeriod.yearly,
            _AiReportPeriod.weekly => throw StateError("weekly not supported"),
          };
          payload = await _periodAggregationService.buildPayloadForSelection(
            period: period,
            year: target.startDate.year,
            month: target.startDate.month,
          );
          final WeeklyAiReport fallbackReport = _periodAggregationService
              .buildLocalFallbackReport(
                payload: payload,
                period: period,
                year: target.startDate.year,
                month: target.startDate.month,
              );
          try {
            report = await _fetchCalendarReport(payload: payload);
          } catch (error) {
            debugPrint(
              "[ai_report] calendar api failed; use personalized fallback "
              "${target.cacheKey}: $error",
            );
            report = cachedEntry?.report.isFromOpenAi == true
                ? cachedEntry!.report
                : fallbackReport;
            savedSignature = cachedEntry?.report.isFromOpenAi == true
                ? cachedEntry!.effectiveSourceSignature
                : sourceSignature;
          }
      }

      final CachedAiReportEntry entry = CachedAiReportEntry(
        cacheKey: target.cacheKey,
        periodKey: target.period.name,
        generatedAt: target.generatedAt,
        startDate: target.startDate,
        endDate: target.endDate,
        payload: payload,
        report: report,
        sourceSignature: savedSignature,
      );
      await _cacheStore.upsert(entry);
      if (!mounted) {
        return;
      }
      setState(() {
        _cachedReports[target.cacheKey] = entry;
        _reportStates[target.cacheKey] = _AiGeneratedReportLoadState.success(
          report: report,
          payload: payload,
          generatedAt: target.generatedAt,
        );
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      if (cachedEntry != null) {
        setState(() {
          _reportStates[target.cacheKey] = _AiGeneratedReportLoadState.success(
            report: cachedEntry.report,
            payload: cachedEntry.payload,
            generatedAt: cachedEntry.generatedAt,
          );
        });
        return;
      }
      setState(() {
        _reportStates[target.cacheKey] =
            const _AiGeneratedReportLoadState.error(
              "리포트를 불러오지 못했어요.\n잠시 후 다시 불러와주세요.",
            );
      });
    }
  }

  Future<WeeklyAiReport> _fetchWeeklyReport(
    WeeklyAggregationSnapshot snapshot,
  ) async {
    final WeeklyAiReport report = await _apiClient.analyzeOpenAiOnly(
      snapshot.payload,
    );
    return _weeklyAggregationService.tuneWeeklyReport(
      report: report,
      snapshot: snapshot,
    );
  }

  Future<WeeklyAiReport> _fetchCalendarReport({
    required ReportAnalyzePayload payload,
  }) async {
    return _apiClient.analyzeOpenAiOnly(payload);
  }

  bool _shouldRefreshStaleAiReport(WeeklyAiReport? report) {
    return _apiClient.isConfigured && !(report?.isFromOpenAi ?? false);
  }

  String _scheduleBannerMessage() {
    final AiReportTimelineOption? option = _selectedTimelineOption();
    switch (_selected) {
      case _AiReportPeriod.weekly:
        if (option == null) {
          final String weekday = nowInKst().isBefore(weeklyReportMondayStart)
              ? "일요일"
              : "월요일";
          return "주간 리포트는 매주 $weekday 오전 8시에 만들어요";
        }
        return "${_weeklyRangeLabel(option.startDate, option.endDate)} 글로 "
            "${_nextGenerationLabel(option.generatedAt)}에 만들어요";
      case _AiReportPeriod.monthly:
        return "월간 리포트는 다음 달 1일 오전 8시에 만들어요";
      case _AiReportPeriod.quarterly:
        return "분기 리포트는 1·4·7·10월 1일 오전 8시에 만들어요";
      case _AiReportPeriod.yearly:
        return "연간 리포트는 다음 해 1월 1일 오전 8시에 만들어요";
    }
  }

  String _unavailablePeriodMessage(_AiReportPeriod period) {
    switch (period) {
      case _AiReportPeriod.weekly:
        return "이번 주 글이 모이면 알려드릴게요.";
      case _AiReportPeriod.monthly:
        return "월간 리포트는 그 달이 끝난 다음 날 오전 8시부터 볼 수 있어요.";
      case _AiReportPeriod.quarterly:
        return "분기 리포트는 1·4·7·10월 1일 오전 8시부터 볼 수 있어요.";
      case _AiReportPeriod.yearly:
        return "연간 리포트는 다음 해 1월 1일 오전 8시부터 볼 수 있어요.";
    }
  }

  List<_AiSecondaryChipData> _secondaryChips() {
    final List<AiReportTimelineOption> options = switch (_selected) {
      _AiReportPeriod.weekly => _weeklyOptions(),
      _AiReportPeriod.monthly => _monthlyOptions(),
      _AiReportPeriod.quarterly => _quarterlyOptions(),
      _AiReportPeriod.yearly => <AiReportTimelineOption>[_yearlyOption()],
    };

    final String? selectedId = _selectedTimelineOption()?.id;
    return options
        .map((AiReportTimelineOption option) {
          return _AiSecondaryChipData(
            label: option.label,
            state: option.id == selectedId
                ? _AiSecondaryChipState.selected
                : option.enabled
                ? _AiSecondaryChipState.defaultState
                : _AiSecondaryChipState.disabled,
            onTap: option.enabled
                ? () => _handleSecondaryChipTap(option)
                : null,
          );
        })
        .toList(growable: false);
  }

  Widget _buildSummaryCard({
    required String title,
    required WeeklyAiReport report,
  }) {
    return _AiReportPreviewCard(
      iconAsset: MyRecordsScreen._profileRecordPatternAsset,
      title: title,
      showAiBadge: report.isFromOpenAi,
      body: AppEmojiText(
        report.summary,
        style: AppTypography.bodyMediumRegular.copyWith(
          color: AppNeutralColors.grey900,
        ),
      ),
    );
  }

  Widget _buildInsightCard(WeeklyAiReport report) {
    final List<String> lines = report.insights.isEmpty
        ? const <String>["아직 인사이트가 없어요."]
        : report.insights;
    return _AiReportPreviewCard(
      iconAsset: MyRecordsScreen._profileInsightAsset,
      title: "인사이트",
      showAiBadge: report.isFromOpenAi,
      body: _AiReportTextGroup(lines: lines),
    );
  }

  Widget _buildActionCard(WeeklyAiReport report) {
    final List<String> lines = report.actions.isEmpty
        ? const <String>["아직 제안이 없어요."]
        : report.actions;
    return _AiReportPreviewCard(
      iconAsset: MyRecordsScreen._profileBucketlistAsset,
      title: _selectedTarget()?.actionTitle ?? "이렇게 해볼까요?",
      showAiBadge: report.isFromOpenAi,
      body: _AiReportTextGroup(lines: lines, bulleted: true),
    );
  }

  Widget _buildSelectedReportContent() {
    final _AiReportTarget? target = _selectedTarget();
    if (target == null) {
      return _AiDataAlert(message: _unavailablePeriodMessage(_selected));
    }

    if (_recordCountFor(target) == 0) {
      return _AiDataAlert(
        message: switch (target.period) {
          _AiReportPeriod.weekly => "이 주에는 쓴 글이 없어요.\n글이 모이면 알려드릴게요.",
          _ => "이 기간에는 쓴 글이 없어요.\n글이 모이면 알려드릴게요.",
        },
      );
    }

    final _AiGeneratedReportLoadState state =
        _reportStates[target.cacheKey] ??
        const _AiGeneratedReportLoadState.idle();

    if (state.status == _AiGeneratedReportLoadStatus.loading ||
        state.status == _AiGeneratedReportLoadStatus.idle) {
      return const SizedBox(
        width: double.infinity,
        height: 180,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.status == _AiGeneratedReportLoadStatus.error ||
        state.report == null) {
      return Column(
        children: <Widget>[
          _AiDataAlert(message: state.errorMessage ?? "리포트를 아직 준비하지 못했어요."),
          _buildRetryButton(),
        ],
      );
    }

    final WeeklyAiReport report = state.report!;
    final ReportDetail? detail = report.detail;
    final ReportAnalyzePayload? payload = state.payload;
    if (detail != null && payload != null) {
      return ReportDetailView(
        detail: detail,
        payload: payload,
        period: target.period.name,
        startDate: target.startDate,
        endDate: target.endDate,
        reportLabel: "${_periodLabel(target)} 리포트",
        nickname: widget.nickname,
      );
    }
    final bool compactWeekly =
        target.period == _AiReportPeriod.weekly && state.isCompact;

    if (compactWeekly) {
      return Column(
        children: <Widget>[
          _buildSummaryCard(title: target.summaryTitle, report: report),
          if (report.actions.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.s24),
            _buildActionCard(report),
          ],
          const SizedBox(height: AppSpacing.s24),
          _buildRetryButton(),
        ],
      );
    }

    return Column(
      children: <Widget>[
        _buildSummaryCard(title: target.summaryTitle, report: report),
        const SizedBox(height: AppSpacing.s24),
        _buildInsightCard(report),
        const SizedBox(height: AppSpacing.s24),
        _buildActionCard(report),
        const SizedBox(height: AppSpacing.s24),
        _buildRetryButton(),
      ],
    );
  }

  Widget _buildRetryButton() {
    return Center(
      child: TextButton.icon(
        onPressed: () =>
            unawaited(_ensureSelectedReportLoaded(forceRefresh: true)),
        icon: const Icon(Icons.refresh, size: 18),
        label: const Text("다시 불러오기"),
      ),
    );
  }

  int _recordCountFor(_AiReportTarget target) {
    return TodayQuestionStore.instance.value
        .map(myRecordsDisplayDate)
        .where(
          (DateTime date) =>
              !date.isBefore(target.startDate) && !date.isAfter(target.endDate),
        )
        .toSet()
        .length;
  }

  /// "12월 4주", "12월", "4분기", "2026년"
  String _periodLabel(_AiReportTarget target) {
    return switch (target.period) {
      _AiReportPeriod.weekly =>
        "${widget.selectedMonth}월 "
            "${_weeklyOptions().indexWhere((AiReportTimelineOption option) => option.id == target.cacheKey) + 1}주",
      _AiReportPeriod.monthly => "${target.startDate.month}월",
      _AiReportPeriod.quarterly =>
        "${_quarterFromMonth(target.startDate.month)}분기",
      _AiReportPeriod.yearly => "${target.startDate.year}년",
    };
  }

  /// 고른 리포트에 맞춰 위쪽 패널의 설명과 한 문장을 바꾼다.
  void _syncPanelInfo() {
    final _AiReportTarget? target = _selectedTarget();
    _ReportPanelInfo info = const _ReportPanelInfo();
    if (target != null && target.enabled) {
      final int count = _recordCountFor(target);
      final String caption = switch (target.period) {
        _AiReportPeriod.weekly => "${_periodLabel(target)}, $count번 썼어요",
        _AiReportPeriod.monthly => "${_periodLabel(target)}, $count일 썼어요",
        _AiReportPeriod.quarterly =>
          "${target.startDate.month}월부터 ${target.endDate.month}월까지, "
              "$count번 썼어요",
        _AiReportPeriod.yearly => "${target.startDate.year}년 한 해를 돌아봤어요",
      };
      if (count > 0) {
        info = _ReportPanelInfo(
          caption: caption,
          headline:
              _reportStates[target.cacheKey]?.report?.detail?.headline ?? "",
        );
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.panelInfo.value = info;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _syncPanelInfo();
    final AiReportTimelineOption? selectedOption = _selectedTimelineOption();
    final bool hasEnabledOption = switch (_selected) {
      _AiReportPeriod.weekly => _weeklyOptions().any(
        (AiReportTimelineOption option) => option.enabled,
      ),
      _AiReportPeriod.monthly => _monthlyOptions().any(
        (AiReportTimelineOption option) => option.enabled,
      ),
      _AiReportPeriod.quarterly => _quarterlyOptions().any(
        (AiReportTimelineOption option) => option.enabled,
      ),
      _AiReportPeriod.yearly => _yearlyOption().enabled,
    };

    final Widget content =
        hasEnabledOption && (selectedOption?.enabled ?? false)
        ? _buildSelectedReportContent()
        : _AiDataAlert(message: _unavailablePeriodMessage(_selected));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _AiPrimaryTabBar(selected: _selected, onChanged: _handlePeriodTap),
        const SizedBox(height: AppSpacing.s8),
        _AiSecondaryChipRow(chips: _secondaryChips()),
        const SizedBox(height: AppSpacing.s24),
        _AiScheduleBanner(message: _scheduleBannerMessage()),
        const SizedBox(height: AppSpacing.s24),
        content,
      ],
    );
  }
}

class _AiDataAlert extends StatelessWidget {
  const _AiDataAlert({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s20,
        vertical: AppSpacing.s24,
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: AppTypography.bodyMediumRegular.copyWith(
          color: AppNeutralColors.grey500,
        ),
      ),
    );
  }
}

class _AiScheduleBanner extends StatelessWidget {
  const _AiScheduleBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: brand.c100,
        borderRadius: AppRadius.br16,
      ),
      child: Text(
        message,
        style: AppTypography.bodySmallRegular.copyWith(
          color: AppNeutralColors.grey800,
        ),
      ),
    );
  }
}

String _aiReportPeriodLabel(_AiReportPeriod period) {
  return switch (period) {
    _AiReportPeriod.weekly => "주간",
    _AiReportPeriod.monthly => "월간",
    _AiReportPeriod.quarterly => "분기",
    _AiReportPeriod.yearly => "연간",
  };
}

class _AiPrimaryTabBar extends StatelessWidget {
  const _AiPrimaryTabBar({required this.selected, required this.onChanged});

  final _AiReportPeriod selected;
  final ValueChanged<_AiReportPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        border: Border(bottom: AppTabTokens.containerBottomBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: _AiReportPeriod.values
            .map(
              (_AiReportPeriod period) => _AiPrimaryTabButton(
                label: _aiReportPeriodLabel(period),
                selected: selected == period,
                onTap: () => onChanged(period),
              ),
            )
            .toList(growable: false),
      ),
    );
  }
}

class _AiPrimaryTabButton extends StatelessWidget {
  const _AiPrimaryTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    final AppTabButtonStyle style = AppTabTokens.style(
      selected ? AppControlState.selected : AppControlState.defaultState,
    );
    final Color textColor = selected ? brand.c600 : style.textColor;
    final Color borderColor = selected ? brand.c500 : style.borderColor;
    return InkWell(
      onTap: onTap,
      child: Container(
        width: AppTabTokens.width,
        padding: style.padding,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: borderColor,
              width: selected
                  ? AppTabTokens.selectedBottomBorderWidth
                  : AppSpacing.s0,
            ),
          ),
        ),
        child: Text(label, style: style.textStyle.copyWith(color: textColor)),
      ),
    );
  }
}

class _AiSecondaryChipRow extends StatelessWidget {
  const _AiSecondaryChipRow({required this.chips});

  final List<_AiSecondaryChipData> chips;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: List<Widget>.generate(chips.length, (int index) {
          return Padding(
            padding: EdgeInsets.only(
              right: index == chips.length - 1 ? AppSpacing.s0 : AppSpacing.s8,
            ),
            child: _AiSecondaryChip(data: chips[index]),
          );
        }),
      ),
    );
  }
}

class _AiSecondaryChip extends StatelessWidget {
  const _AiSecondaryChip({required this.data});

  final _AiSecondaryChipData data;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    final bool isSelected = data.state == _AiSecondaryChipState.selected;
    final bool isDisabled = data.state == _AiSecondaryChipState.disabled;
    final Color backgroundColor = isSelected
        ? brand.panel
        : isDisabled
        ? AppNeutralColors.grey50
        : AppNeutralColors.white;
    final Color borderColor = isSelected ? brand.c500 : Colors.transparent;
    final Color textColor = isSelected
        ? brand.c600
        : isDisabled
        ? AppNeutralColors.grey200
        : AppNeutralColors.grey600;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: AppRadius.pill,
        onTap: isDisabled ? null : data.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s20,
            vertical: AppSpacing.s6,
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: AppRadius.pill,
            border: Border.all(color: borderColor),
            boxShadow: AppElevation.level1,
          ),
          child: Text(
            data.label,
            style: AppTypography.bodySmallSemiBold.copyWith(color: textColor),
          ),
        ),
      ),
    );
  }
}

class _AiReportTextGroup extends StatelessWidget {
  const _AiReportTextGroup({required this.lines, this.bulleted = false});

  final List<String> lines;
  final bool bulleted;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = AppTypography.bodyMediumRegular.copyWith(
      color: AppNeutralColors.grey900,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List<Widget>.generate(lines.length, (int index) {
        final Widget child = bulleted
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                        color: AppNeutralColors.grey900,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(child: AppEmojiText(lines[index], style: style)),
                ],
              )
            : AppEmojiText(lines[index], style: style);

        return Padding(
          padding: EdgeInsets.only(
            bottom: index == lines.length - 1 ? AppSpacing.s0 : AppSpacing.s4,
          ),
          child: child,
        );
      }),
    );
  }
}

class _AiReportPreviewCard extends StatelessWidget {
  const _AiReportPreviewCard({
    required this.iconAsset,
    required this.title,
    required this.body,
    this.showAiBadge = false,
  });

  final String iconAsset;
  final String title;
  final Widget body;
  final bool showAiBadge;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s24),
      decoration: BoxDecoration(
        color: AppNeutralColors.white,
        borderRadius: AppRadius.br16,
        boxShadow: AppElevation.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: brand.c100,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Image.asset(
                    iconAsset,
                    width: 34,
                    height: 34,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s20),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.headingXSmall.copyWith(
                    color: AppNeutralColors.grey900,
                  ),
                ),
              ),
              if (showAiBadge) const AppAiBadge(),
            ],
          ),
          const SizedBox(height: AppSpacing.s20),
          body,
        ],
      ),
    );
  }
}

enum _AiGeneratedReportLoadStatus { idle, loading, success, error }

class _AiGeneratedReportLoadState {
  const _AiGeneratedReportLoadState({
    required this.status,
    this.report,
    this.payload,
    this.generatedAt,
    this.errorMessage,
  });

  const _AiGeneratedReportLoadState.idle()
    : this(status: _AiGeneratedReportLoadStatus.idle);

  const _AiGeneratedReportLoadState.loading()
    : this(status: _AiGeneratedReportLoadStatus.loading);

  const _AiGeneratedReportLoadState.success({
    required WeeklyAiReport report,
    required ReportAnalyzePayload payload,
    required DateTime generatedAt,
  }) : this(
         status: _AiGeneratedReportLoadStatus.success,
         report: report,
         payload: payload,
         generatedAt: generatedAt,
       );

  const _AiGeneratedReportLoadState.error(String errorMessage)
    : this(
        status: _AiGeneratedReportLoadStatus.error,
        errorMessage: errorMessage,
      );

  final _AiGeneratedReportLoadStatus status;
  final WeeklyAiReport? report;
  final ReportAnalyzePayload? payload;
  final DateTime? generatedAt;
  final String? errorMessage;

  bool get isCompact {
    final ReportAnalyzePayload? currentPayload = payload;
    if (currentPayload == null) {
      return false;
    }
    final int? recordedDays = _metricInt(
      currentPayload.metrics["recorded_days"],
    );
    return (recordedDays ?? currentPayload.days.length) < 3;
  }

  static int? _metricInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.round();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }
}

class _AiReportTarget {
  const _AiReportTarget({
    required this.cacheKey,
    required this.period,
    required this.startDate,
    required this.endDate,
    required this.generatedAt,
    required this.summaryTitle,
    required this.actionTitle,
    required this.enabled,
  });

  final String cacheKey;
  final _AiReportPeriod period;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime generatedAt;
  final String summaryTitle;
  final String actionTitle;
  final bool enabled;
}

class _YearMonthSelection {
  const _YearMonthSelection({required this.year, required this.month});

  final int year;
  final int month;
}

class _YearMonthPickerDialog extends StatefulWidget {
  const _YearMonthPickerDialog({
    required this.initialYear,
    required this.initialMonth,
    required this.minMonth,
    required this.maxMonth,
  });

  final int initialYear;
  final int initialMonth;
  final DateTime minMonth;
  final DateTime maxMonth;

  @override
  State<_YearMonthPickerDialog> createState() => _YearMonthPickerDialogState();
}

class _YearMonthPickerDialogState extends State<_YearMonthPickerDialog> {
  late int _selectedYear;
  late int _selectedMonth;
  late FixedExtentScrollController _yearController;
  late FixedExtentScrollController _monthController;

  @override
  void initState() {
    super.initState();
    _selectedYear = widget.initialYear;
    _selectedMonth = widget.initialMonth;
    _yearController = FixedExtentScrollController(
      initialItem: _yearValues.indexOf(_selectedYear),
    );
    _monthController = FixedExtentScrollController(
      initialItem: _monthValuesForYear(_selectedYear).indexOf(_selectedMonth),
    );
  }

  @override
  void dispose() {
    _yearController.dispose();
    _monthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<int> years = _yearValues;
    final List<int> months = _monthValuesForYear(_selectedYear);

    return Material(
      type: MaterialType.transparency,
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 156),
          child: Container(
            width: 350,
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            decoration: BoxDecoration(
              color: AppNeutralColors.white,
              borderRadius: AppRadius.br24,
              boxShadow: AppElevation.level3,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  "$_selectedYear년 $_selectedMonth월",
                  textAlign: TextAlign.center,
                  style: AppTypography.heading2XSmall.copyWith(
                    color: AppNeutralColors.grey900,
                  ),
                ),
                const SizedBox(height: AppSpacing.s24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    _WheelPickerColumn<int>(
                      width: 86,
                      itemExtent: 40,
                      controller: _yearController,
                      values: years,
                      selectedValue: _selectedYear,
                      labelBuilder: (int value) => "$value년",
                      onSelectedItemChanged: (int value) {
                        setState(() {
                          _selectedYear = value;
                          final List<int> nextMonths = _monthValuesForYear(
                            _selectedYear,
                          );
                          if (!nextMonths.contains(_selectedMonth)) {
                            _selectedMonth = nextMonths.first;
                          }
                          _monthController.dispose();
                          _monthController = FixedExtentScrollController(
                            initialItem: nextMonths.indexOf(_selectedMonth),
                          );
                        });
                      },
                    ),
                    const SizedBox(width: 44),
                    _WheelPickerColumn<int>(
                      width: 48,
                      itemExtent: 40,
                      controller: _monthController,
                      values: months,
                      selectedValue: _selectedMonth,
                      labelBuilder: (int value) => "$value월",
                      onSelectedItemChanged: (int value) {
                        setState(() {
                          _selectedMonth = value;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        "닫기",
                        style: AppTypography.buttonLarge.copyWith(
                          color: AppNeutralColors.grey500,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s16),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop(
                          _YearMonthSelection(
                            year: _selectedYear,
                            month: _selectedMonth,
                          ),
                        );
                      },
                      child: Text(
                        "확인",
                        style: AppTypography.buttonLarge.copyWith(
                          color: context.appBrandScale.c500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<int> get _yearValues {
    return List<int>.generate(
      widget.maxMonth.year - widget.minMonth.year + 1,
      (int index) => widget.minMonth.year + index,
      growable: false,
    );
  }

  List<int> _monthValuesForYear(int year) {
    int start = 1;
    int end = 12;
    if (year == widget.minMonth.year) {
      start = widget.minMonth.month;
    }
    if (year == widget.maxMonth.year) {
      end = widget.maxMonth.month;
    }
    return List<int>.generate(end - start + 1, (int index) => start + index);
  }
}

class _WheelPickerColumn<T> extends StatelessWidget {
  const _WheelPickerColumn({
    required this.width,
    required this.itemExtent,
    required this.controller,
    required this.values,
    required this.selectedValue,
    required this.labelBuilder,
    required this.onSelectedItemChanged,
  });

  final double width;
  final double itemExtent;
  final FixedExtentScrollController controller;
  final List<T> values;
  final T selectedValue;
  final String Function(T value) labelBuilder;
  final ValueChanged<T> onSelectedItemChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: itemExtent * 5,
      child: Stack(
        children: <Widget>[
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Container(
                height: itemExtent * 1.2,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[AppNeutralColors.white, Color(0x00FFFFFF)],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Container(
                height: itemExtent * 1.2,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[Color(0x00FFFFFF), AppNeutralColors.white],
                  ),
                ),
              ),
            ),
          ),
          ListWheelScrollView.useDelegate(
            controller: controller,
            physics: const FixedExtentScrollPhysics(),
            itemExtent: itemExtent,
            perspective: 0.003,
            diameterRatio: 4.5,
            onSelectedItemChanged: (int index) {
              onSelectedItemChanged(values[index]);
            },
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: values.length,
              builder: (BuildContext context, int index) {
                if (index < 0 || index >= values.length) return null;
                final T value = values[index];
                final bool selected = value == selectedValue;
                return Center(
                  child: Text(
                    labelBuilder(value),
                    textAlign: TextAlign.center,
                    style: AppTypography.headingLarge.copyWith(
                      color: selected
                          ? AppNeutralColors.grey900
                          : AppNeutralColors.grey200,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
