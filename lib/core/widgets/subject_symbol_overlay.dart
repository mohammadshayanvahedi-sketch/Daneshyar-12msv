// ===== Subject symbol overlay =====
// Decorative animated symbols that drift out from the sides of a subject card.
// Math: radicals/π/∑ with yellow glow. Other subjects: their own symbols.
// Lightweight: uses AnimatedOpacity + SlideTransition; auto-dismiss after 1.5s.
// Toggleable via the app settings ("decorative animations").
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

enum SubjectSymbolSet {
  math,
  physics,
  chemistry,
  biology,
  persian,
  arabic,
  english,
  logic,
  geography,
  history,
  economics,
  sociology,
  psychology,
  law,
  engineering,
  art,
  general,
}

extension SubjectSymbolSetData on SubjectSymbolSet {
  List<String> get symbols {
    switch (this) {
      case SubjectSymbolSet.math:
        return ['√', 'π', '∑', '∞', '+', '×', '÷', '∫'];
      case SubjectSymbolSet.physics:
        return ['⚡', '⚛', '∿', '⌀', '△', '⊙', 'Hz', 'e'];
      case SubjectSymbolSet.chemistry:
        return ['⚗', '⬡', '○', '●', 'H₂', 'O₂', 'pH', '∆'];
      case SubjectSymbolSet.biology:
        return ['🍃', '🧬', '●', '○', '⛅', '☘', '◉', '✿'];
      case SubjectSymbolSet.persian:
        return ['✒', '❝', '❞', '«', '»', '✦', '✧', '✎'];
      case SubjectSymbolSet.arabic:
        return ['✦', '☪', '✧', '❁', '★', '☆', '✶', '✷'];
      case SubjectSymbolSet.english:
        return ['A', 'B', 'C', '?', '!', '.', '"', ','];
      case SubjectSymbolSet.logic:
        return ['∴', '∵', '⊢', '⊨', '∀', '∃', '¬', '⇒'];
      case SubjectSymbolSet.geography:
        return ['🌍', '🧭', '⌖', '△', '≈', 'N', 'E', 'S'];
      case SubjectSymbolSet.history:
        return ['⌛', '🏛', '⚱', '✦', 'Ⅰ', 'Ⅱ', 'Ⅲ', '◈'];
      case SubjectSymbolSet.economics:
        return ['٪', '↗', '↘', '₮', '∑', '◉', '▤', '◇'];
      case SubjectSymbolSet.sociology:
        return ['◎', '◉', '◌', '⌘', '✧', '○', '◇', '↔'];
      case SubjectSymbolSet.psychology:
        return ['☼', '◉', '◌', '∿', '✧', '∞', '◇', '⌘'];
      case SubjectSymbolSet.law:
        return ['⚖', '§', '¶', '⚑', 'Ⅰ', 'Ⅱ', 'Ⅲ', '✦'];
      case SubjectSymbolSet.engineering:
        return ['⚙', '⌁', '⌖', '△', '◈', '∠', '⊙', '⌬'];
      case SubjectSymbolSet.art:
        return ['✎', '✦', '◈', '❋', '✿', '◌', '✧', '❖'];
      case SubjectSymbolSet.general:
        return ['✦', '✧', '◈', '◇', '○', '✺', '⌁', '✶'];
    }
  }

  Color get glow {
    switch (this) {
      case SubjectSymbolSet.math:
        return AppColors.glowYellow;
      case SubjectSymbolSet.physics:
        return AppColors.physics;
      case SubjectSymbolSet.chemistry:
        return AppColors.chemistry;
      case SubjectSymbolSet.biology:
        return AppColors.biology;
      case SubjectSymbolSet.persian:
        return AppColors.persian;
      case SubjectSymbolSet.arabic:
        return AppColors.arabic;
      case SubjectSymbolSet.english:
        return AppColors.english;
      case SubjectSymbolSet.logic:
      case SubjectSymbolSet.economics:
      case SubjectSymbolSet.law:
        return AppColors.glowYellow;
      case SubjectSymbolSet.geography:
      case SubjectSymbolSet.history:
      case SubjectSymbolSet.sociology:
      case SubjectSymbolSet.psychology:
      case SubjectSymbolSet.engineering:
      case SubjectSymbolSet.art:
      case SubjectSymbolSet.general:
        return AppColors.purple;
    }
  }
}

SubjectSymbolSet? subjectSymbolSetFromId(String id) {
  for (final value in SubjectSymbolSet.values) {
    if (value.name == id) return value;
  }
  return null;
}

class SubjectSymbolOverlay extends StatefulWidget {
  const SubjectSymbolOverlay({
    super.key,
    required this.set,
    this.enabled = true,
    this.triggerKey,
  });

  final SubjectSymbolSet set;
  final bool enabled;
  // Bumping this key re-triggers the animation.
  final Key? triggerKey;

  @override
  State<SubjectSymbolOverlay> createState() => _SubjectSymbolOverlayState();
}

class _SubjectSymbolOverlayState extends State<SubjectSymbolOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
      ),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0.6, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    // Auto-play once on first mount.
    WidgetsBinding.instance.addPostFrameCallback((_) => _play());
  }

  void _play() {
    if (!mounted || !widget.enabled) return;
    _ctrl.forward(from: 0).then((_) {
      if (mounted) Future.delayed(const Duration(milliseconds: 700), () {
        if (mounted) _ctrl.reverse();
      });
    });
  }

  @override
  void didUpdateWidget(covariant SubjectSymbolOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.triggerKey != widget.triggerKey) _play();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return const SizedBox.shrink();
    final symbols = widget.set.symbols;
    final glow = widget.set.glow;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return Stack(
            children: [
              for (int i = 0; i < symbols.length; i++)
                Positioned(
                  right: i.isEven ? 4 + (i * 6.0) : null,
                  left: i.isOdd ? 4 + (i * 6.0) : null,
                  top: 6 + ((i % 4) * 12.0),
                  child: FadeTransition(
                    opacity: _fade,
                    child: SlideTransition(
                      position: _slide,
                      child: Text(
                        symbols[i],
                        style: TextStyle(
                          fontSize: 14 + (i % 3) * 3,
                          color: glow.withOpacity(0.85),
                          fontWeight: FontWeight.bold,
                          shadows: [
                            Shadow(
                              color: glow,
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
