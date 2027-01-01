import "dart:async";

import "package:flutter/material.dart";

import "../../design_system/design_system.dart";
import "../../design_system/tokens/app_panel_colors.dart";
import "../question/today_question_store.dart";
import "../report/self_manual_store.dart";
import "record_journal_model.dart";
import "record_panel.dart";
import "report_cards.dart";
import "share_image.dart";

/// 리포트에서 '맞아요'를 누른 발견을 모아 보는 화면.
class SelfManualScreen extends StatelessWidget {
  const SelfManualScreen({super.key, required this.nickname});

  final String nickname;

  static const int _minimumCountForImage = 3;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Scaffold(
      backgroundColor: brand.bg,
      body: ValueListenableBuilder<List<SelfManualEntry>>(
        valueListenable: SelfManualStore.instance,
        builder: (BuildContext context, _, _) {
          final List<SelfManualEntry> entries = SelfManualStore.instance.saved;
          return SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.s40,
            ),
            child: Column(
              children: <Widget>[
                RecordPanel(
                  title: "나의 기록",
                  onBack: () => Navigator.of(context).maybePop(),
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s8),
                    child: RecordPanelHeadline(
                      caption:
                          "지금까지 쓴 글 "
                          "${TodayQuestionStore.instance.value.length}개",
                      highlight: nickname.isEmpty ? null : nickname,
                      headline: nickname.isEmpty ? "나 사용 설명서" : "님\n사용 설명서",
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
                  child: entries.isEmpty
                      ? const _EmptyManual()
                      : _buildBody(context, entries),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, List<SelfManualEntry> entries) {
    final BrandScale brand = context.appBrandScale;
    final SelfManualEntry latest = entries.first;
    final bool canSaveImage = entries.length >= _minimumCountForImage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Expanded(
              child: ReportSectionTitle(
                title: "내가 아는 나",
                caption: "리포트에서 ‘맞아요’를 누르면 여기에 모여요.",
              ),
            ),
            Text(
              "${entries.length}가지 발견",
              style: AppTypography.bodySmallSemiBold.copyWith(
                color: brand.c600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        _LatestCard(
          entry: latest,
          count: _countOf(entries, latest.topic),
          onTap: () => _openTopic(context, latest.topic),
        ),
        for (final String topic in selfManualTopics)
          if (topic != latest.topic && _countOf(entries, topic) > 0)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s12),
              child: _TopicCard(
                topic: topic,
                entries: entries
                    .where((SelfManualEntry entry) => entry.topic == topic)
                    .toList(growable: false),
                onTap: () => _openTopic(context, topic),
              ),
            ),
        const SizedBox(height: AppSpacing.s32),
        SizedBox(
          height: 54,
          child: FilledButton(
            onPressed: canSaveImage
                ? () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ReportPosterScreen(
                        title: nickname.isEmpty
                            ? "나 사용 설명서"
                            : "$nickname님 사용 설명서",
                        fileName: "daily_question_manual.png",
                        sections: <ReportPosterSection>[
                          for (final String topic in selfManualTopics)
                            if (_countOf(entries, topic) > 0)
                              ReportPosterSection(
                                label: "${selfManualTopicEmojis[topic]} $topic",
                                lines: entries
                                    .where(
                                      (SelfManualEntry entry) =>
                                          entry.topic == topic,
                                    )
                                    .take(4)
                                    .map((SelfManualEntry entry) => entry.title)
                                    .toList(growable: false),
                              ),
                        ],
                      ),
                    ),
                  )
                : null,
            style: FilledButton.styleFrom(
              backgroundColor: brand.c600,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              canSaveImage ? "설명서 이미지로 저장하기" : "발견이 3개 모이면 저장할 수 있어요",
              style: AppTypography.bodyMediumSemiBold.copyWith(
                color: canSaveImage
                    ? AppNeutralColors.white
                    : AppNeutralColors.grey600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  int _countOf(List<SelfManualEntry> entries, String topic) =>
      entries.where((SelfManualEntry entry) => entry.topic == topic).length;

  void _openTopic(BuildContext context, String topic) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SelfManualTopicScreen(topic: topic),
      ),
    );
  }
}

class _EmptyManual extends StatelessWidget {
  const _EmptyManual();

  @override
  Widget build(BuildContext context) {
    return ReportCard(
      child: Text(
        "리포트에서 ‘맞아요’를 누르면 여기에 모여요.",
        textAlign: TextAlign.center,
        style: AppTypography.bodyMediumMedium.copyWith(
          color: AppNeutralColors.grey600,
        ),
      ),
    );
  }
}

TodayQuestionRecord? _recordOf(SelfManualEntry entry) {
  for (final TodayQuestionRecord record in recordsByDate(
    TodayQuestionStore.instance.value,
  ).values) {
    if (journalDateKey(_dateOf(record)) == entry.dateKey) {
      return record;
    }
  }
  return null;
}

DateTime _dateOf(TodayQuestionRecord record) =>
    recordsByDate(<TodayQuestionRecord>[record]).keys.first;

class _TopicLabel extends StatelessWidget {
  const _TopicLabel({required this.topic});

  final String topic;

  @override
  Widget build(BuildContext context) {
    return AppEmojiText(
      "${selfManualTopicEmojis[topic] ?? "📖"} $topic",
      style: AppTypography.bodySmallSemiBold.copyWith(
        color: context.appBrandScale.c600,
      ),
    );
  }
}

class _ReportBadge extends StatelessWidget {
  const _ReportBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: brand.panel,
        borderRadius: AppRadius.pill,
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.copyWith(color: brand.c600),
      ),
    );
  }
}

class _LatestCard extends StatelessWidget {
  const _LatestCard({
    required this.entry,
    required this.count,
    required this.onTap,
  });

  final SelfManualEntry entry;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TodayQuestionRecord? record = _recordOf(entry);
    return ReportCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: _TopicLabel(topic: entry.topic)),
              if (entry.reportLabel.isNotEmpty)
                _ReportBadge(label: entry.reportLabel),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            entry.title,
            style: AppTypography.headingXSmall.copyWith(
              color: AppNeutralColors.grey900,
            ),
          ),
          if (record != null) ...<Widget>[
            const SizedBox(height: AppSpacing.s12),
            AnswerQuoteBox(record: record),
          ],
          const SizedBox(height: AppSpacing.s12),
          _CountText(count: count),
        ],
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({
    required this.topic,
    required this.entries,
    required this.onTap,
  });

  final String topic;
  final List<SelfManualEntry> entries;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ReportCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _TopicLabel(topic: topic),
          const SizedBox(height: AppSpacing.s8),
          for (final SelfManualEntry entry in entries.take(2))
            Text(
              entry.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.heading2XSmall.copyWith(
                color: AppNeutralColors.grey900,
                height: 1.5,
              ),
            ),
          const SizedBox(height: AppSpacing.s8),
          _CountText(count: entries.length),
        ],
      ),
    );
  }
}

class _CountText extends StatelessWidget {
  const _CountText({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Text(
      "모은 발견 $count개",
      style: AppTypography.captionSmall.copyWith(
        color: AppNeutralColors.grey600,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

/// 주제 하나에 모은 발견 전체. 고치거나 지울 수 있다.
class SelfManualTopicScreen extends StatelessWidget {
  const SelfManualTopicScreen({super.key, required this.topic});

  final String topic;

  Future<void> _rename(BuildContext context, SelfManualEntry entry) async {
    final String? title = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initialValue: entry.title),
    );
    if (title != null && title.isNotEmpty && title != entry.title) {
      await SelfManualStore.instance.rename(entry.id, title);
    }
  }

  Future<void> _delete(BuildContext context, SelfManualEntry entry) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppNeutralColors.white,
        title: const Text("설명서에서 지울까요?"),
        content: const Text("쓴 글은 지워지지 않아요."),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text("취소"),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text("지우기"),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await SelfManualStore.instance.delete(entry.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Scaffold(
      backgroundColor: brand.bg,
      body: ValueListenableBuilder<List<SelfManualEntry>>(
        valueListenable: SelfManualStore.instance,
        builder: (BuildContext context, _, _) {
          final List<SelfManualEntry> entries = SelfManualStore.instance.saved
              .where((SelfManualEntry entry) => entry.topic == topic)
              .toList(growable: false);
          return ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              AppHeaderTokens.topInset,
              20,
              MediaQuery.paddingOf(context).bottom + AppSpacing.s40,
            ),
            children: <Widget>[
              SizedBox(
                height: AppHeaderTokens.height,
                child: Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      tooltip: "뒤로",
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 24,
                        height: 24,
                      ),
                      icon: const Icon(Icons.arrow_back, size: 24),
                    ),
                    Expanded(
                      child: Text(
                        topic,
                        textAlign: TextAlign.center,
                        style: AppHeaderTokens.titleStyle.copyWith(
                          color: AppHeaderTokens.titleColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                  ],
                ),
              ),
              if (entries.isEmpty) const _EmptyManual(),
              for (final SelfManualEntry entry in entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                  child: _buildEntry(context, entry),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEntry(BuildContext context, SelfManualEntry entry) {
    final TodayQuestionRecord? record = _recordOf(entry);
    return ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  entry.title,
                  style: AppTypography.heading2XSmall.copyWith(
                    color: AppNeutralColors.grey900,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: "수정하거나 지우기",
                color: AppNeutralColors.white,
                icon: const Icon(
                  Icons.more_horiz,
                  color: AppNeutralColors.grey600,
                ),
                onSelected: (String action) => unawaited(
                  action == "edit"
                      ? _rename(context, entry)
                      : _delete(context, entry),
                ),
                itemBuilder: (_) => const <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(value: "edit", child: Text("수정")),
                  PopupMenuItem<String>(value: "delete", child: Text("지우기")),
                ],
              ),
            ],
          ),
          if (record != null) ...<Widget>[
            const SizedBox(height: AppSpacing.s8),
            AnswerQuoteBox(record: record),
          ],
          if (entry.reportLabel.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.s12),
            _ReportBadge(label: entry.reportLabel),
          ],
        ],
      ),
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initialValue});

  final String initialValue;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppNeutralColors.white,
      title: const Text("내 말로 고치기"),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 30,
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text("취소"),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text("저장"),
        ),
      ],
    );
  }
}

class ReportPosterSection {
  const ReportPosterSection({required this.label, required this.lines});

  final String label;
  final List<String> lines;
}

/// 이미지로 저장하기 전에 보여주는 화면. 내가 쓴 글 원문은 넣지 않는다.
class ReportPosterScreen extends StatefulWidget {
  const ReportPosterScreen({
    super.key,
    required this.title,
    required this.sections,
    required this.fileName,
  });

  final String title;
  final List<ReportPosterSection> sections;
  final String fileName;

  @override
  State<ReportPosterScreen> createState() => _ReportPosterScreenState();
}

class _ReportPosterScreenState extends State<ReportPosterScreen> {
  final GlobalKey _posterKey = GlobalKey();
  bool _isSaving = false;

  Future<void> _save(BuildContext buttonContext) async {
    setState(() {
      _isSaving = true;
    });
    final bool saved = await shareBoundaryAsImage(
      boundaryKey: _posterKey,
      buttonContext: buttonContext,
      fileName: widget.fileName,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _isSaving = false;
    });
    if (!saved) {
      showImageSaveError(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final BrandScale brand = context.appBrandScale;
    return Scaffold(
      backgroundColor: brand.bg,
      appBar: AppBar(
        backgroundColor: brand.bg,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        title: const Text("이미지로 저장하기", style: AppTypography.headingXSmall),
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.s20),
              child: RepaintBoundary(
                key: _posterKey,
                child: Container(
                  width: double.infinity,
                  color: brand.panel,
                  padding: const EdgeInsets.all(AppSpacing.s24),
                  child: Column(
                    children: <Widget>[
                      const RecordPanelCharacter(size: 120),
                      const SizedBox(height: AppSpacing.s8),
                      Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        style: AppTypography.headingLarge.copyWith(
                          color: AppNeutralColors.grey900,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s20),
                      for (final ReportPosterSection section in widget.sections)
                        _PosterSection(section: section),
                      const SizedBox(height: AppSpacing.s8),
                      Text(
                        "Daily Question",
                        style: AppTypography.bodySmallSemiBold.copyWith(
                          color: brand.c600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Builder(
                builder: (BuildContext buttonContext) => SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: _isSaving ? null : () => _save(buttonContext),
                    style: FilledButton.styleFrom(
                      backgroundColor: brand.c600,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      "저장하기",
                      style: AppTypography.bodyMediumSemiBold.copyWith(
                        color: AppNeutralColors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterSection extends StatelessWidget {
  const _PosterSection({required this.section});

  final ReportPosterSection section;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      padding: const EdgeInsets.all(AppSpacing.s20),
      decoration: const BoxDecoration(
        color: AppNeutralColors.white,
        borderRadius: AppRadius.br16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppEmojiText(
            section.label,
            style: AppTypography.bodySmallSemiBold.copyWith(
              color: context.appBrandScale.c600,
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          for (final String line in section.lines)
            Text(
              line,
              style: AppTypography.bodyMediumSemiBold.copyWith(
                color: AppNeutralColors.grey900,
                height: 1.6,
              ),
            ),
        ],
      ),
    );
  }
}
