import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/models/transcript.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_rules.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

const _padding = EdgeInsets.symmetric(horizontal: 8, vertical: 6);
const _tiny = TextStyle(fontSize: 11, height: 1.5, letterSpacing: 0);
final _spoken = kTextSm.copyWith(height: 1.375);
final _original = kTextXs.copyWith(height: 1.375);

/// One line of the transcript, in the language [view] when there is a translation.
class TranscriptLineView extends StatelessWidget {
  final TranscriptLine line;
  final String view;

  /// The languages that are being translated now; empty when translation is off.
  final Iterable<String> translating;

  /// The words exactly as heard are open.
  final bool showsOriginal;
  final VoidCallback onToggleOriginal;

  const TranscriptLineView(
    this.line, {
    super.key,
    required this.view,
    required this.translating,
    required this.showsOriginal,
    required this.onToggleOriginal,
  });

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.mutedForeground;
    final isAsSpoken = view == kSpokenView || view == line.language;
    final translation = isAsSpoken ? null : line.translations[view];
    final isMissing = !isAsSpoken && translation == null && line.isSettled;
    final isUnclear = [line.text, line.rawText, translation].any(hasMaskedWord);

    return Padding(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LineHead(
            speaker: line.speaker,
            speakerColor: line.isUser ? context.colors.foreground : muted,
            before: Text(
              formatTime(line.spokenAt, seconds: true),
              style: kTextXs.tabular.colored(muted),
            ),
            after: [
              _LanguageTag(line.language),
              if (isUnclear) const _UnclearTag(),
            ],
          ),
          Text(
            translation ?? line.text,
            style: line.isSettled || translation != null
                ? _spoken
                : _spoken.colored(muted),
          ),
          if (translation != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  _LanguageTag(line.language),
                  Expanded(
                    child: Text(line.text, style: _original.colored(muted)),
                  ),
                ],
              ),
            ),
          if (isMissing)
            Text(
              translating.contains(line.language)
                  ? 'translating…'
                  : 'not translated',
              style: _tiny.copyWith(fontStyle: FontStyle.italic).colored(muted),
            ),
          if (line.rawText != null)
            _AsCaptured(
              line.rawText!,
              isOpen: showsOriginal,
              onTap: onToggleOriginal,
            ),
        ],
      ),
    );
  }
}

/// A sentence that is still being spoken; it is replaced by the finished line.
class TranscriptDraftView extends StatelessWidget {
  final TranscriptDraft draft;

  const TranscriptDraftView(this.draft, {super.key});

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.mutedForeground;
    const italic = TextStyle(fontStyle: FontStyle.italic);
    return Tooltip(
      message: 'Still being transcribed',
      triggerMode: TooltipTriggerMode.tap,
      child: Padding(
        padding: _padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LineHead(
              speaker: draft.speaker,
              speakerColor: muted,
              after: [
                // Some note-takers send no words before the sentence ends
                if (draft.text.isNotEmpty) _LanguageTag(draft.language),
                Text('speaking…', style: kTextXs.merge(italic).colored(muted)),
              ],
            ),
            if (draft.text.isNotEmpty)
              Text(draft.text, style: _spoken.merge(italic).colored(muted)),
          ],
        ),
      ),
    );
  }
}

class _LineHead extends StatelessWidget {
  final String speaker;
  final Color speakerColor;
  final Widget? before;
  final List<Widget> after;

  const _LineHead({
    required this.speaker,
    required this.speakerColor,
    this.before,
    required this.after,
  });

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      ?before,
      Text(speaker, style: kTextXs.semibold.colored(speakerColor)),
      ...after,
    ],
  );
}

class _LanguageTag extends StatelessWidget {
  final String code;

  const _LanguageTag(this.code);

  @override
  Widget build(BuildContext context) => _Tag(
    kLanguageTags[code] ?? code.toUpperCase(),
    message: languageName(code),
    fill: context.colors.muted,
    color: context.colors.mutedForeground,
  );
}

class _UnclearTag extends StatelessWidget {
  const _UnclearTag();

  @override
  Widget build(BuildContext context) => _Tag(
    'unclear word',
    message:
        'A word here was heard as an offensive word, so it is hidden. '
        'Check the recording or ask the speaker.',
    // Tailwind amber
    fill: context.isDark ? const Color(0x6678350F) : const Color(0xFFFEF3C7),
    color: Color(context.isDark ? 0xFFFDE68A : 0xFF78350F),
  );
}

/// A small label that explains itself when tapped.
class _Tag extends StatelessWidget {
  final String label;
  final String message;
  final Color fill;
  final Color color;

  const _Tag(
    this.label, {
    required this.message,
    required this.fill,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
    message: message,
    triggerMode: TooltipTriggerMode.tap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          height: 1.5,
          letterSpacing: 0,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    ),
  );
}

/// The exact words, one tap away when tidying changed them.
class _AsCaptured extends StatelessWidget {
  final String words;
  final bool isOpen;
  final VoidCallback onTap;

  const _AsCaptured(this.words, {required this.isOpen, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.mutedForeground;
    return Semantics(
      button: true,
      hint: isOpen
          ? null
          : 'Fillers and self-corrections were removed. Show the exact words.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          // More than the website's, for a finger
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: isOpen
              ? Text.rich(
                  TextSpan(
                    text: 'As captured:',
                    style: _original.medium.colored(muted),
                    children: [
                      TextSpan(
                        text: ' $words ',
                        style: const TextStyle(fontWeight: FontWeight.w400),
                      ),
                      const TextSpan(
                        text: 'hide',
                        style: TextStyle(
                          fontWeight: FontWeight.w400,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                )
              : Text('as captured', style: _tiny.colored(muted)),
        ),
      ),
    );
  }
}

/// A language in its own script.
String languageName(String code) => kLanguageNames[code] ?? code.toUpperCase();
