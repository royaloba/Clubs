import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/tone.dart';
import '../../services/tts_service.dart';
import '../theme/clubes_theme.dart';

/// A 44 dp speaker that reads a passage with the OS voice.
///
/// It is deliberately small and quiet: a child should discover it, not be
/// shouted at by it. The icon switches to stop while this passage is playing,
/// so the same tap always means "stop what I started".
class SpeakerButton extends StatelessWidget {
  const SpeakerButton({
    super.key,
    required this.id,
    required this.text,
    this.size = 40,
    this.color,
    this.tooltip = 'Listen',
  });

  final String id;
  final String text;
  final double size;
  final Color? color;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final tts = context.watch<TtsService>();
    if (!tts.isAvailable) return const SizedBox.shrink();

    final active = tts.speakingId == id;
    final fg = color ?? (Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFA0A0FF)
        : C.blue);

    return Semantics(
      button: true,
      label: active ? 'Stop reading' : tooltip,
      child: SizedBox(
        width: size,
        height: size,
        child: IconButton(
          padding: EdgeInsets.zero,
          tooltip: active ? 'Stop reading' : tooltip,
          onPressed: () => tts.toggle(id: id, text: text),
          icon: AnimatedSwitcher(
            duration: C.fast,
            child: Icon(
              active ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
              key: ValueKey(active),
              size: size * 0.52,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

/// A quiet strip that shows the word the OS voice is reading.
///
/// It is a read-along cue for a child who is still learning to read, and a
/// visible confirmation that the speaker button actually started. When the
/// platform does not report progress, it falls back to "Reading…" rather
/// than inventing a word.
class ReadAlongStrip extends StatelessWidget {
  const ReadAlongStrip({
    super.key,
    required this.id,
    this.tone = Tone.blue,
  });

  final String id;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final tts = context.watch<TtsService>();
    if (tts.speakingId != id) return const SizedBox.shrink();

    final dark = Theme.of(context).brightness == Brightness.dark;
    final word = tts.currentWord;
    return AnimatedSwitcher(
      duration: C.fast,
      child: Container(
        key: ValueKey(word ?? 'reading'),
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: C.s10, vertical: 6),
        decoration: BoxDecoration(
          color: dark ? tone.softDark : tone.soft,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          children: [
            Icon(Icons.graphic_eq_rounded, size: 14, color: tone.base),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                word == null ? 'Reading…' : '“$word”',
                style: C.labelSm.copyWith(
                  color: dark ? Colors.white70 : C.inkSoft,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
