import 'package:flutter/material.dart';
import 'package:stashofexile2/core/theme/app_theme.dart';

/// A small dropdown in a field-like box, for choices inside a panel.
class CompactDropdown<T> extends StatelessWidget {
  /// Creates the dropdown over [options], each a value and its label.
  const new({
    required this.value,
    required this.options,
    required this.onChanged,
    this.width,
    super.key,
  });

  /// The chosen value; must be one of [options]' values.
  final T value;

  /// The values to choose from, with their labels.
  final List<(T, String)> options;

  /// Runs with the chosen value.
  final ValueChanged<T> onChanged;

  /// The box's width; null fits the longest label.
  final double? width;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    final dropdown = DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        value: value,
        isDense: true,
        isExpanded: width != null,
        style: style,
        dropdownColor: AppColors.surfaceRaised,
        borderRadius: const .all(.circular(8)),
        icon: const Icon(
          Icons.expand_more_rounded,
          size: 18,
          color: AppColors.textMuted,
        ),
        focusColor: Colors.transparent,
        onChanged: (value) {
          if (value is T) onChanged(value);
        },
        items: [
          for (final (value, label) in options)
            DropdownMenuItem(value: value, child: Text(label)),
        ],
      ),
    );
    return Container(
      width: width,
      padding: const .symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: const .all(.circular(6)),
        border: .all(color: AppColors.outline),
      ),
      child: dropdown,
    );
  }
}
