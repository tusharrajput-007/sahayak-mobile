import 'dart:math';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/screens/meetings/scroll_box.dart';
import 'package:sahayak_mobile/screens/meetings/transcript_line_view.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What is being said. It stays at the newest line until the reader scrolls up.
class LiveTranscript extends StatefulWidget {
  final MeetingRoom room;

  const LiveTranscript(this.room, {super.key});

  @override
  State<LiveTranscript> createState() => _LiveTranscriptState();
}

class _LiveTranscriptState extends State<LiveTranscript> {
  final _scroll = ScrollController();
  String _chosenView = kSpokenView;
  bool _isFollowing = true;
  bool _isJumping = false;

  /// The lines that show their exact words, by number: the server sends only the newest lines,
  /// so a line's place in the list changes.
  final _opened = <int>{};

  /// The chosen language, unless the server no longer offers it.
  String get _view => widget.room.transcriptLanguages.contains(_chosenView)
      ? _chosenView
      : kSpokenView;

  @override
  void initState() {
    super.initState();
    _loadView();
    _toEnd();
  }

  @override
  void didUpdateWidget(LiveTranscript old) {
    super.didUpdateWidget(old);
    String drafts(MeetingRoom room) => room.drafts.map((d) => d.text).join('|');
    if (widget.room.transcript.length != old.room.transcript.length ||
        drafts(widget.room) != drafts(old.room)) {
      _toEnd();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadView() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(kTranscriptViewKey);
    if (saved != null && mounted) _show(saved);
  }

  void _show(String view) {
    setState(() => _chosenView = view);
    _toEnd();
  }

  Future<void> _choose(String view) async {
    _show(view);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(kTranscriptViewKey, view);
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_isFollowing || !_scroll.hasClients) return;
    final end = _scroll.position.maxScrollExtent;
    if (_scroll.offset == end) return;
    _isJumping = true;
    _scroll.jumpTo(end);
    _isJumping = false;
    // The end is an estimate until the last line is built
    _toEnd();
  });

  bool _onScroll(ScrollUpdateNotification notification) {
    if (_isJumping) return false;
    final isFollowing = notification.metrics.extentAfter < kFollowDistance;
    if (isFollowing != _isFollowing) setState(() => _isFollowing = isFollowing);
    return false;
  }

  void _toggleOriginal(int seq) => setState(() {
    if (!_opened.remove(seq)) _opened.add(seq);
  });

  void _jumpToLatest() {
    setState(() => _isFollowing = true);
    _toEnd();
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Semantics(
              header: true,
              child: Text('Live transcript', style: kTextSm.semibold),
            ),
            SizedBox(
              width: 160,
              child: Semantics(
                label: 'Show the transcript in',
                child: AppSelect(
                  options: [
                    const Option(kSpokenView, 'As spoken'),
                    for (final code in room.transcriptLanguages)
                      Option(code, languageName(code)),
                  ],
                  value: _view,
                  onChanged: _choose,
                  height: kControlHeightSm,
                  textStyle: kTextXs,
                ),
              ),
            ),
          ],
        ),
        if (_view != kSpokenView && !room.isTranslating)
          const MutedText(
            'Translation is not switched on here: lines without a ready '
            'translation show as spoken.',
            style: kTextXs,
          ),
        Stack(
          alignment: Alignment.bottomCenter,
          children: [
            DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.all(color: context.colors.border),
                borderRadius: BorderRadius.circular(kRadiusLg),
              ),
              child: ScrollBox(
                minHeight: kTranscriptMinHeight,
                maxHeight: max(
                  kTranscriptMinHeight,
                  min(
                    kInnerListMaxHeight,
                    MediaQuery.sizeOf(context).height * 0.7,
                  ),
                ),
                builder: _lines,
              ),
            ),
            if (!_isFollowing)
              Positioned(bottom: 12, child: _JumpButton(_jumpToLatest)),
          ],
        ),
      ],
    );
  }

  Widget _lines(BuildContext context, ScrollPhysics physics) {
    final MeetingRoom(:transcript, :drafts, :meeting) = widget.room;
    if (transcript.isEmpty && drafts.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: MutedText(
            meeting.isLive ? 'Waiting for the first words…' : 'No transcript.',
          ),
        ),
      );
    }
    return NotificationListener<ScrollUpdateNotification>(
      onNotification: _onScroll,
      child: ListView.separated(
        controller: _scroll,
        physics: physics,
        shrinkWrap: true,
        padding: const EdgeInsets.all(8),
        itemCount: transcript.length + drafts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, index) {
          if (index >= transcript.length) {
            return TranscriptDraftView(drafts[index - transcript.length]);
          }
          final line = transcript[index];
          return TranscriptLineView(
            line,
            view: _view,
            translating: widget.room.isTranslating
                ? widget.room.transcriptLanguages
                : const [],
            showsOriginal: _opened.contains(line.seq),
            onToggleOriginal: () => _toggleOriginal(line.seq),
          );
        },
      ),
    );
  }
}

class _JumpButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _JumpButton(this.onPressed);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const ShapeDecoration(
      shape: StadiumBorder(),
      shadows: kShadowMd,
    ),
    child: Material(
      color: context.colors.muted,
      shape: StadiumBorder(side: BorderSide(color: context.colors.border)),
      clipBehavior: Clip.antiAlias,
      child: AppButton(
        'Jump to latest',
        icon: LucideIcons.arrowDown,
        kind: ButtonKind.secondary,
        size: ButtonSize.small,
        onPressed: onPressed,
      ),
    ),
  );
}
