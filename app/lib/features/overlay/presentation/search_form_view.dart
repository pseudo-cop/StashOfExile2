import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/core/theme/app_theme.dart';
import 'package:stashofexile2/core/widgets/compact_dropdown.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';

/// The width of the labels in the item rows.
const _labelWidth = 112.0;

/// The editable trade search for a captured item (Ctrl+Alt+D): switch stat
/// filters on and off, change their bounds and the item filters. The
/// overlay page puts it in a panel with [SearchFormFooter], and handles
/// Enter (search) and Esc (close).
class SearchFormView extends StatelessWidget {
  /// Creates the form for [state].
  const new({required this.state, super.key});

  /// The form to show.
  final OverlaySearchForm state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OverlayCubit>();
    final query = state.query;
    final original = state.built.query;
    final isUnique = original.rarity == .unique;
    // Equipment and uniques; currency and the like search by type only.
    final hasItemFilters = original.rarity != null;
    final enabledStats = query.stats.where((f) => !f.disabled).length;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: AppColors.textMuted);

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        if (original.type case final type? when !isUnique)
          _CheckRow(
            key: const Key('base-type'),
            label: 'Base: $type',
            value: query.type != null,
            onChanged: (enabled) => cubit.setBaseTypeEnabled(enabled: enabled),
          ),
        if (hasItemFilters) ...[
          const SectionLabel('Item'),
          if (!isUnique)
            _LabeledRow(
              label: 'Rarity',
              child: CompactDropdown<RarityFilter?>(
                key: const Key('rarity'),
                value: query.rarity,
                onChanged: cubit.setRarity,
                options: const [
                  (.nonUnique, 'Any non-unique'),
                  (.normal, 'Normal'),
                  (.magic, 'Magic'),
                  (.rare, 'Rare'),
                  (null, 'Any'),
                ],
              ),
            ),
          _LabeledRow(
            label: 'Corrupted',
            child: _CorruptedChoice(
              corrupted: query.corrupted,
              onChanged: (corrupted) =>
                  cubit.setCorrupted(corrupted: corrupted),
            ),
          ),
          for (final (field, label, filter) in [
            (ItemFilterField.quality, 'Quality', query.quality),
            (ItemFilterField.itemLevel, 'Item level', query.itemLevel),
            (ItemFilterField.runeSockets, 'Sockets', query.runeSockets),
          ])
            _ItemFilterRow(
              key: Key('item-${field.name}'),
              label: label,
              filter: filter ?? const RangeFilter(disabled: true),
              onEnabled: (enabled) =>
                  cubit.setItemFilterEnabled(field, enabled: enabled),
              onMin: (min) => cubit.setItemFilterMin(field, min),
            ),
        ],
        if (query.stats.isNotEmpty) ...[
          SectionLabel(
            'Modifiers',
            trailing: Text(
              '$enabledStats of ${query.stats.length} on',
              style: muted,
            ),
          ),
          for (final (index, filter) in query.stats.indexed)
            _StatRow(
              key: Key('stat-$index'),
              filter: filter,
              onEnabled: (enabled) =>
                  cubit.setStatEnabled(index, enabled: enabled),
              onMin: (min) => cubit.setStatMin(index, min),
              onMax: (max) => cubit.setStatMax(index, max),
              onOriginRequired: (required) =>
                  cubit.setStatOriginRequired(index, required: required),
            ),
        ],
        if (state.built.unmatched.isNotEmpty)
          Padding(
            padding: const .only(top: 10),
            child: Text(
              '${state.built.unmatched.length} line(s) cannot be searched',
              style: muted,
            ),
          ),
      ],
    );
  }
}

/// The search form's footer: the search button and the keyboard hints.
class SearchFormFooter extends StatelessWidget {
  /// Creates the footer; [onSearch] runs the search.
  const new({required this.onSearch, super.key});

  /// Runs the search.
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          'Enter to search  ·  Esc to close',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textFaint),
        ),
      ),
      const SizedBox(width: 12),
      FilledButton.icon(
        key: const Key('search'),
        onPressed: onSearch,
        icon: const Icon(Icons.search_rounded, size: 16),
        label: const Text('Search'),
      ),
    ],
  );
}

/// A row with a fixed-width label and a control.
class _LabeledRow extends StatelessWidget {
  const new({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .symmetric(vertical: 3),
    child: Row(
      children: [
        SizedBox(
          width: _labelWidth,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ),
        child,
      ],
    ),
  );
}

/// A checkbox and its label.
class _CheckRow extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: const .all(.circular(6)),
    onTap: () => onChanged(!value),
    child: Row(
      children: [
        _Check(value: value, onChanged: onChanged),
        const SizedBox(width: 6),
        Expanded(child: Text(label)),
      ],
    ),
  );
}

class _Check extends StatelessWidget {
  const new({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 28,
    child: Checkbox(
      value: value,
      onChanged: (value) => onChanged(value ?? false),
    ),
  );
}

/// The form's corrupted choice: any, only corrupted, or only uncorrupted.
enum _Corruption { any, yes, no }

class _CorruptedChoice extends StatelessWidget {
  const new({required this.corrupted, required this.onChanged});

  final bool? corrupted;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 30,
    child: SegmentedButton<_Corruption>(
      key: const Key('corrupted'),
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: .any, label: Text('Any')),
        ButtonSegment(value: .yes, label: Text('Yes')),
        ButtonSegment(value: .no, label: Text('No')),
      ],
      selected: {
        switch (corrupted) {
          null => .any,
          true => .yes,
          false => .no,
        },
      },
      onSelectionChanged: (selected) => onChanged(switch (selected.first) {
        .any => null,
        .yes => true,
        .no => false,
      }),
    ),
  );
}

/// A whole-number item filter, such as quality: a checkbox and a minimum.
class _ItemFilterRow extends StatelessWidget {
  const new({
    required this.label,
    required this.filter,
    required this.onEnabled,
    required this.onMin,
    super.key,
  });

  final String label;
  final RangeFilter filter;
  final ValueChanged<bool> onEnabled;
  final ValueChanged<int?> onMin;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .symmetric(vertical: 2),
    child: Row(
      children: [
        _Check(value: !filter.disabled, onChanged: onEnabled),
        const SizedBox(width: 6),
        SizedBox(
          width: _labelWidth - 34,
          child: Text(
            label,
            style: TextStyle(
              color: filter.disabled ? AppColors.textMuted : AppColors.text,
            ),
          ),
        ),
        _NumberField(
          key: const Key('min'),
          hint: 'min',
          initial: filter.min?.toDouble(),
          wholeNumbers: true,
          onChanged: (min) => onMin(min?.toInt()),
        ),
      ],
    ),
  );
}

/// A stat filter: a checkbox, the stat and the item's value, and its
/// bounds.
class _StatRow extends StatelessWidget {
  const new({
    required this.filter,
    required this.onEnabled,
    required this.onMin,
    required this.onMax,
    required this.onOriginRequired,
    super.key,
  });

  final StatFilter filter;
  final ValueChanged<bool> onEnabled;
  final ValueChanged<double?> onMin;
  final ValueChanged<double?> onMax;
  final ValueChanged<bool> onOriginRequired;

  @override
  Widget build(BuildContext context) {
    final color = filter.disabled ? AppColors.textMuted : AppColors.text;
    return Padding(
      padding: const .symmetric(vertical: 3),
      child: Row(
        children: [
          _Check(value: !filter.disabled, onChanged: onEnabled),
          const SizedBox(width: 6),
          Expanded(child: _statText(color)),
          const SizedBox(width: 8),
          _NumberField(
            key: const Key('min'),
            hint: 'min',
            initial: filter.min,
            onChanged: onMin,
          ),
          const SizedBox(width: 4),
          _NumberField(
            key: const Key('max'),
            hint: 'max',
            initial: filter.max,
            onChanged: onMax,
          ),
        ],
      ),
    );
  }

  /// The stat text with the item's value, and the origin choice under it
  /// for a fractured or desecrated modifier.
  Widget _statText(Color color) {
    final text = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: filter.text),
          if (filter.itemValue case final value?)
            TextSpan(
              text: '   ${_format(value)}',
              style: const TextStyle(color: AppColors.gold, fontWeight: .w600),
            ),
        ],
      ),
      style: TextStyle(fontSize: 12.5, height: 1.3, color: color),
    );
    final origin = filter.origin;
    if (origin == null) return text;
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        text,
        const SizedBox(height: 4),
        _OriginChip(
          key: const Key('origin'),
          label: switch (origin.kind) {
            .fractured => 'Fractured',
            .desecrated => 'Desecrated',
          },
          selected: filter.requiresOrigin,
          onChanged: onOriginRequired,
        ),
      ],
    );
  }
}

/// A small toggle for a modifier's origin: on searches only modifiers with
/// that origin, off searches it whatever its origin.
class _OriginChip extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: selected
        ? 'Only $label modifiers. Click to search any.'
        : 'Any modifier. Click to search only $label ones.',
    child: InkWell(
      borderRadius: const .all(.circular(10)),
      onTap: () => onChanged(!selected),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const .symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.gold.withValues(alpha: 0.16)
              : Colors.transparent,
          borderRadius: const .all(.circular(10)),
          border: .all(color: selected ? AppColors.gold : AppColors.outline),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            Icon(
              selected ? Icons.check_rounded : Icons.add_rounded,
              size: 12,
              color: selected ? AppColors.gold : AppColors.textMuted,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: .w600,
                color: selected ? AppColors.gold : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A small number field. Keeps its own text while typing; reports the
/// parsed value, or null when it is empty or not a number.
class _NumberField extends StatefulWidget {
  const new({
    required this.hint,
    required this.initial,
    required this.onChanged,
    this.wholeNumbers = false,
    super.key,
  });

  final String hint;
  final double? initial;
  final ValueChanged<double?> onChanged;
  final bool wholeNumbers;

  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late final _controller = TextEditingController(
    text: widget.initial == null ? '' : _format(widget.initial!),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 54,
    child: TextField(
      controller: _controller,
      style: const TextStyle(fontSize: 12.5),
      textAlign: .end,
      keyboardType: TextInputType.numberWithOptions(
        signed: true,
        decimal: !widget.wholeNumbers,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          widget.wholeNumbers ? RegExp('[0-9]') : RegExp('[-0-9.]'),
        ),
      ],
      decoration: InputDecoration(hintText: widget.hint),
      onChanged: (text) => widget.onChanged(double.tryParse(text.trim())),
    ),
  );
}

/// `61.0` as `61`, `12.5` as `12.5`.
String _format(double value) => value == value.truncateToDouble()
    ? value.toInt().toString()
    : value.toString();
