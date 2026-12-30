import 'package:flutter/material.dart';
import 'package:positive_phill/models/affirmation.dart';
import 'package:positive_phill/models/card_look.dart';
import 'package:positive_phill/services/storage_service.dart';

/// Portrait share card in the app's cream, lavender, and mint palette.
///
/// The look stays the same in light and dark mode so a shared image is
/// always the same quiet card. A chosen card tint recolors the paper and ink.
class ShareCardCanvas extends StatelessWidget {
  const ShareCardCanvas({
    super.key,
    required this.affirmation,
    this.categoryLabel,
    this.tint,
  });

  final Affirmation affirmation;
  final String? categoryLabel;

  /// When null, the saved card tint is used.
  final CardTint? tint;

  static const Color paper = Color(0xFFFFF8F1);
  static const Color ink = Color(0xFF1A1730);
  static const Color muted = Color(0xFF5C5670);
  static const Color lavender = Color(0xFF6F5CFF);
  static const Color mint = Color(0xFF1FB8AE);
  static const Color peach = Color(0xFFFFB089);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = (categoryLabel != null && categoryLabel!.trim().isNotEmpty)
        ? categoryLabel!.trim()
        : 'A line for today';
    final look = tint ?? StorageService.cardTint.value;
    final paperColor = look.sharePaper;
    final inkColor = look.shareInk;
    final mutedColor = look.shareMuted;

    return ColoredBox(
      color: paperColor,
      child: Stack(
        children: [
          const Positioned(
            top: -70,
            right: -40,
            child: _Wash(color: Color(0x556F5CFF), size: 220),
          ),
          const Positioned(
            bottom: -80,
            left: -50,
            child: _Wash(color: Color(0x661FB8AE), size: 240),
          ),
          const Positioned(
            top: 150,
            left: -30,
            child: _Wash(color: Color(0x33FFB089), size: 140),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'POSITIVE PHILL',
                  textAlign: TextAlign.center,
                  style: textTheme.labelMedium?.copyWith(
                    color: lavender,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2.4,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 18),
                Align(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: mint.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      child: Text(
                        label,
                        style: textTheme.labelMedium?.copyWith(
                          color: mutedColor,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 300),
                        child: Text(
                          affirmation.text,
                          textAlign: TextAlign.center,
                          maxLines: 8,
                          softWrap: true,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.headlineMedium?.copyWith(
                            color: inkColor,
                            fontSize: 28,
                            height: 1.28,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 48),
                  color: mint.withValues(alpha: 0.45),
                ),
                const SizedBox(height: 14),
                Text(
                  'A quieter start',
                  textAlign: TextAlign.center,
                  style: textTheme.labelMedium?.copyWith(
                    color: mutedColor,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Wash extends StatelessWidget {
  const _Wash({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color,
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
