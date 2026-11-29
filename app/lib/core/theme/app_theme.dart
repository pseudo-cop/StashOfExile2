import 'package:flutter/material.dart';
import 'package:poe_core/poe_core.dart';

/// The overlay's colours: a dark, slightly warm surface with a muted gold
/// accent, so the panels sit quietly over the game.
abstract final class AppColors {
  /// The panel background.
  static const surface = Color(0xFF16171B);

  /// Raised areas inside a panel: fields, chips, the footer.
  static const surfaceRaised = Color(0xFF1F2026);

  /// Hover and pressed fills.
  static const surfaceHover = Color(0xFF292A31);

  /// Hairlines: the panel border and dividers.
  static const outline = Color(0xFF2E3038);

  /// Body text.
  static const text = Color(0xFFE9E5DC);

  /// Secondary text: labels, hints, meta lines.
  static const textMuted = Color(0xFF9B978E);

  /// Faint text: placeholders, disabled rows.
  static const textFaint = Color(0xFF6B6962);

  /// The accent: buttons, switches, the best price.
  static const gold = Color(0xFFC9A96E);

  /// Text and icons on [gold].
  static const onGold = Color(0xFF1B1509);

  /// Warnings and failures.
  static const warning = Color(0xFFE0A35A);

  /// The colour the game gives an item's name, by rarity.
  static Color rarity(ItemRarity rarity) => switch (rarity) {
    .normal => const Color(0xFFD8D6D0),
    .magic => const Color(0xFF9C9CFF),
    .rare => const Color(0xFFEBDB72),
    .unique => const Color(0xFFD27B3F),
    .currency => const Color(0xFFBFB08F),
    .gem => const Color(0xFF3FB7AE),
    .unknown => text,
  };
}

/// The app's [ThemeData]: dark, compact, built on [AppColors].
ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.gold,
        brightness: .dark,
      ).copyWith(
        primary: AppColors.gold,
        onPrimary: AppColors.onGold,
        secondary: AppColors.gold,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        onSurfaceVariant: AppColors.textMuted,
        surfaceContainerHighest: AppColors.surfaceRaised,
        outline: AppColors.outline,
        outlineVariant: AppColors.outline,
        error: AppColors.warning,
      );

  const base = TextTheme(
    titleLarge: TextStyle(fontSize: 24, fontWeight: .w600, height: 1.15),
    titleMedium: TextStyle(fontSize: 15, fontWeight: .w600, height: 1.25),
    titleSmall: TextStyle(fontSize: 13, fontWeight: .w600),
    bodyLarge: TextStyle(fontSize: 14, height: 1.35),
    bodyMedium: TextStyle(fontSize: 13, height: 1.35),
    bodySmall: TextStyle(fontSize: 12, height: 1.3),
    labelLarge: TextStyle(fontSize: 13, fontWeight: .w600),
    labelMedium: TextStyle(fontSize: 12, fontWeight: .w500),
    labelSmall: TextStyle(
      fontSize: 10.5,
      fontWeight: .w600,
      letterSpacing: 0.9,
    ),
  );
  final textTheme = base.apply(
    bodyColor: AppColors.text,
    displayColor: AppColors.text,
  );

  const fieldBorder = OutlineInputBorder(
    borderRadius: .all(.circular(6)),
    borderSide: BorderSide(color: AppColors.outline),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: .dark,
    colorScheme: scheme,
    textTheme: textTheme,
    visualDensity: .compact,
    materialTapTargetSize: .shrinkWrap,
    splashFactory: NoSplash.splashFactory,
    dividerTheme: const DividerThemeData(
      color: AppColors.outline,
      thickness: 1,
      space: 1,
    ),
    iconTheme: const IconThemeData(color: AppColors.textMuted, size: 18),
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 500),
      decoration: BoxDecoration(
        color: AppColors.surfaceHover,
        borderRadius: .all(.circular(4)),
      ),
      textStyle: TextStyle(fontSize: 12, color: AppColors.text),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: AppColors.surfaceRaised,
      hintStyle: const TextStyle(color: AppColors.textFaint, fontSize: 12),
      contentPadding: const .symmetric(horizontal: 8, vertical: 7),
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.gold),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      visualDensity: .compact,
      materialTapTargetSize: .shrinkWrap,
      shape: const RoundedRectangleBorder(borderRadius: .all(.circular(3))),
      side: const BorderSide(color: AppColors.textFaint, width: 1.4),
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.gold
            : Colors.transparent,
      ),
      checkColor: const WidgetStatePropertyAll(AppColors.onGold),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.onGold,
        textStyle: textTheme.labelLarge,
        padding: const .symmetric(horizontal: 16, vertical: 10),
        minimumSize: const Size(0, 34),
        shape: const RoundedRectangleBorder(borderRadius: .all(.circular(6))),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textMuted,
        textStyle: textTheme.labelMedium,
        padding: const .symmetric(horizontal: 10, vertical: 8),
        minimumSize: const Size(0, 30),
        shape: const RoundedRectangleBorder(borderRadius: .all(.circular(6))),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.textMuted,
        hoverColor: AppColors.surfaceHover,
        iconSize: 16,
        minimumSize: const Size(28, 28),
        padding: .zero,
        shape: const RoundedRectangleBorder(borderRadius: .all(.circular(6))),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        visualDensity: .compact,
        tapTargetSize: .shrinkWrap,
        textStyle: textTheme.labelMedium,
        foregroundColor: AppColors.textMuted,
        selectedForegroundColor: AppColors.onGold,
        selectedBackgroundColor: AppColors.gold,
        side: const BorderSide(color: AppColors.outline),
        padding: const .symmetric(horizontal: 10),
        shape: const RoundedRectangleBorder(borderRadius: .all(.circular(6))),
      ),
    ),
    switchTheme: SwitchThemeData(
      materialTapTargetSize: .shrinkWrap,
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.onGold
            : AppColors.textMuted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.gold
            : AppColors.surfaceRaised,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(AppColors.outline),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.gold,
      inactiveTrackColor: AppColors.outline,
      thumbColor: AppColors.gold,
      overlayColor: Color(0x22C9A96E),
      trackHeight: 3,
      showValueIndicator: ShowValueIndicator.never,
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: textTheme.bodyMedium,
      menuStyle: const MenuStyle(
        backgroundColor: WidgetStatePropertyAll(AppColors.surfaceRaised),
      ),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: AppColors.surfaceRaised,
      textStyle: TextStyle(fontSize: 13, color: AppColors.text),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.gold,
      linearTrackColor: AppColors.outline,
    ),
  );
}

/// A small upper-case heading for a group of rows, such as "MODIFIERS".
class SectionLabel extends StatelessWidget {
  /// Creates the label for [text].
  const new(this.text, {super.key, this.trailing});

  /// The heading; shown in upper case.
  final String text;

  /// Shown at the label's end, such as a count.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .only(top: 14, bottom: 6),
    child: Row(
      children: [
        Text(
          text.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: AppColors.textFaint),
        ),
        const Spacer(),
        ?trailing,
      ],
    ),
  );
}
