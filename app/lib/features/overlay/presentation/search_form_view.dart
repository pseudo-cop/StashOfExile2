import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';

/// The search form's width, in logical pixels.
const formWidth = 376.0;

/// The editable trade search for a captured item (Ctrl+Alt+D): switch stat
/// filters on and off, change their bounds and the item filters, then
/// search with the button or Enter. Esc closes it.
class SearchFormView extends StatelessWidget {
  /// Creates the form for [state].
  const new({required this.state, super.key});

  /// The form to show.
  final OverlaySearchForm state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<OverlayCubit>();
    final query = state.query;
    final original = state.built.query;
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final isUnique = original.rarity == .unique;
    // Equipment and uniques; currency and the like search by type only.
    final hasItemFilters = original.rarity != null;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): cubit.submitSearch,
        const SingleActivator(LogicalKeyboardKey.numpadEnter):
            cubit.submitSearch,
        const SingleActivator(LogicalKeyboardKey.escape): cubit.hide,
      },
      // Takes the keyboard when the window gets focus, so Enter and Esc
      // work before a field is clicked.
      child: Focus(
        autofocus: true,
        // Fits the overlay window (440 wide, less the panel's padding).
        child: SizedBox(
          width: formWidth,
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(
                state.item.name ?? state.item.typeLine,
                style: theme.textTheme.titleMedium,
              ),
              Text('Search ${state.league}', style: muted),
              const SizedBox(height: 8),
              if (original.type case final type? when !isUnique)
                _CheckRow(
                  key: const Key('base-type'),
                  label: 'Base: $type',
                  value: query.type != null,
                  onChanged: (enabled) =>
                      cubit.setBaseTypeEnabled(enabled: enabled),
                ),
              if (hasItemFilters && !isUnique)
                _RarityRow(rarity: query.rarity, onChanged: cubit.setRarity),
              if (hasItemFilters) ...[
                _CorruptedRow(
                  corrupted: query.corrupted,
                  onChanged: (corrupted) =>
                      cubit.setCorrupted(corrupted: corrupted),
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
                const Divider(height: 16),
                for (final (index, filter) in query.stats.indexed)
                  _StatRow(
                    key: Key('stat-$index'),
                    filter: filter,
                    onEnabled: (enabled) =>
                        cubit.setStatEnabled(index, enabled: enabled),
                    onMin: (min) => cubit.setStatMin(index, min),
                    onMax: (max) => cubit.setStatMax(index, max),
                  ),
              ],
              if (state.built.unmatched.isNotEmpty)
                Text(
                  '${state.built.unmatched.length} line(s) cannot be searched',
                  style: muted.copyWith(fontSize: 12),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  FilledButton(
                    key: const Key('search'),
                    onPressed: cubit.submitSearch,
                    child: const Text('Search'),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text('Enter to search, Esc to close', style: muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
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
  Widget build(BuildContext context) => Row(
    children: [
      _Check(value: value, onChanged: onChanged),
      Expanded(child: Text(label)),
    ],
  );
}

class _Check extends StatelessWidget {
  const new({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Checkbox(
    value: value,
    visualDensity: .compact,
    materialTapTargetSize: .shrinkWrap,
    onChanged: (value) => onChanged(value ?? false),
  );
}

class _RarityRow extends StatelessWidget {
  const new({required this.rarity, required this.onChanged});

  final RarityFilter? rarity;
  final ValueChanged<RarityFilter?> onChanged;

  static const _options = <(RarityFilter?, String)>[
    (.nonUnique, 'Any non-unique'),
    (.normal, 'Normal'),
    (.magic, 'Magic'),
    (.rare, 'Rare'),
    (null, 'Any'),
  ];

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SizedBox(width: 92, child: Text('Rarity')),
      DropdownButton<RarityFilter?>(
        key: const Key('rarity'),
        value: rarity,
        isDense: true,
        onChanged: onChanged,
        items: [
          for (final (value, label) in _options)
            DropdownMenuItem(value: value, child: Text(label)),
        ],
      ),
    ],
  );
}

/// The form's corrupted choice: any, only corrupted, or only uncorrupted.
enum _Corruption { any, yes, no }

class _CorruptedRow extends StatelessWidget {
  const new({required this.corrupted, required this.onChanged});

  final bool? corrupted;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .symmetric(vertical: 4),
    child: Row(
      children: [
        const SizedBox(width: 92, child: Text('Corrupted')),
        SegmentedButton<_Corruption>(
          key: const Key('corrupted'),
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: .compact),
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
      ],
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
  Widget build(BuildContext context) => Row(
    children: [
      _Check(value: !filter.disabled, onChanged: onEnabled),
      SizedBox(width: 60, child: Text(label)),
      _NumberField(
        key: const Key('min'),
        hint: 'min',
        initial: filter.min?.toDouble(),
        wholeNumbers: true,
        onChanged: (min) => onMin(min?.toInt()),
      ),
    ],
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
    super.key,
  });

  final StatFilter filter;
  final ValueChanged<bool> onEnabled;
  final ValueChanged<double?> onMin;
  final ValueChanged<double?> onMax;

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const .symmetric(vertical: 2),
      child: Row(
        children: [
          _Check(value: !filter.disabled, onChanged: onEnabled),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: filter.text),
                  if (filter.itemValue case final value?)
                    TextSpan(text: '  ${_format(value)}', style: muted),
                ],
              ),
              style: const TextStyle(fontSize: 13),
            ),
          ),
          const SizedBox(width: 4),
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
    width: 56,
    child: TextField(
      controller: _controller,
      style: const TextStyle(fontSize: 13),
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
      decoration: InputDecoration(
        hintText: widget.hint,
        isDense: true,
        contentPadding: const .symmetric(horizontal: 6, vertical: 6),
        border: const OutlineInputBorder(),
      ),
      onChanged: (text) => widget.onChanged(double.tryParse(text.trim())),
    ),
  );
}

/// `61.0` as `61`, `12.5` as `12.5`.
String _format(double value) => value == value.truncateToDouble()
    ? value.toInt().toString()
    : value.toString();
