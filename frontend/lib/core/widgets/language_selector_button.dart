import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Compact flag-based language selector (ES / EN) backed by [languageProvider].
class LanguageSelectorButton extends ConsumerWidget {
  const LanguageSelectorButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(languageProvider);
    final tokens =
        Theme.of(context).extension<AppThemeTokens>() ?? AppThemeTokens.dark;

    return Semantics(
      identifier: 'language-selector-button',
      button: true,
      label: AppStrings.languageSelectorTooltip,
      child: PopupMenuButton<AppLanguage>(
        key: const Key('language_selector_button'),
        tooltip: AppStrings.languageSelectorTooltip,
        color: tokens.card,
        offset: const Offset(0, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: tokens.border),
        ),
        onSelected: (lang) {
          ref.read(languageProvider.notifier).setLanguage(lang);
        },
        itemBuilder: (context) => [
          _buildMenuItem(
            language: AppLanguage.es,
            selected: current == AppLanguage.es,
          ),
          _buildMenuItem(
            language: AppLanguage.en,
            selected: current == AppLanguage.en,
          ),
        ],
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: tokens.card,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _FlagIcon(language: current, width: 20, height: 14),
              const SizedBox(width: 4),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  PopupMenuItem<AppLanguage> _buildMenuItem({
    required AppLanguage language,
    required bool selected,
  }) {
    return PopupMenuItem<AppLanguage>(
      key: Key('language_option_${language.code}'),
      value: language,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FlagIcon(language: language, width: 22, height: 15),
          const SizedBox(width: 10),
          Text(
            language.nativeName,
            style: AppTypography.label.copyWith(
              color: selected ? AppColors.brand : AppColors.textPrimary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          if (selected) ...[
            const SizedBox(width: 8),
            const Icon(
              Icons.check_rounded,
              size: 16,
              color: AppColors.brand,
            ),
          ],
        ],
      ),
    );
  }
}

class _FlagIcon extends StatelessWidget {
  const _FlagIcon({
    required this.language,
    required this.width,
    required this.height,
  });

  final AppLanguage language;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: CustomPaint(
        size: Size(width, height),
        painter: language == AppLanguage.es
            ? _SpainFlagPainter()
            : _UkFlagPainter(),
      ),
    );
  }
}

class _SpainFlagPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final red = Paint()..color = const Color(0xFFAA151B);
    final yellow = Paint()..color = const Color(0xFFF1BF00);
    final band = size.height / 4;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, band), red);
    canvas.drawRect(Rect.fromLTWH(0, band, size.width, band * 2), yellow);
    canvas.drawRect(Rect.fromLTWH(0, band * 3, size.width, band), red);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _UkFlagPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF012169),
    );

    final whiteDiag = Paint()
      ..color = Colors.white
      ..strokeWidth = h * 0.22;
    canvas.drawLine(Offset.zero, Offset(w, h), whiteDiag);
    canvas.drawLine(Offset(w, 0), Offset(0, h), whiteDiag);

    final redDiag = Paint()
      ..color = const Color(0xFFC8102E)
      ..strokeWidth = h * 0.1;
    canvas.drawLine(Offset.zero, Offset(w, h), redDiag);
    canvas.drawLine(Offset(w, 0), Offset(0, h), redDiag);

    final whiteCross = Paint()..color = Colors.white;
    canvas.drawRect(Rect.fromLTWH(0, h * 0.34, w, h * 0.32), whiteCross);
    canvas.drawRect(Rect.fromLTWH(w * 0.38, 0, w * 0.24, h), whiteCross);

    final redCross = Paint()..color = const Color(0xFFC8102E);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.41, w, h * 0.18), redCross);
    canvas.drawRect(Rect.fromLTWH(w * 0.43, 0, w * 0.14, h), redCross);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
