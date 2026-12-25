import 'package:flutter/material.dart';
import '../theme.dart';

class MultiSelectChipInput extends StatefulWidget {
  final String title;
  final String addLabel;
  final String selectionHint;
  final List<String> options;
  final Set<String> selectedValues;
  final int minSelections;
  final int? maxSelections;
  final bool lockMinimumSelection;
  final ValueChanged<Set<String>> onChanged;

  const MultiSelectChipInput({
    required this.title,
    required this.addLabel,
    required this.selectionHint,
    required this.options,
    required this.selectedValues,
    required this.minSelections,
    required this.onChanged,
    this.maxSelections,
    this.lockMinimumSelection = false,
    super.key,
  });

  @override
  State<MultiSelectChipInput> createState() => _MultiSelectChipInputState();
}

class _MultiSelectChipInputState extends State<MultiSelectChipInput> {
  final _controller = TextEditingController();
  String? _inputError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _containsValue(Iterable<String> values, String candidate) {
    return values.any(
      (value) => value.toLowerCase() == candidate.toLowerCase(),
    );
  }

  void _addCustomValue() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;

    if (_containsValue(widget.selectedValues, value)) {
      setState(() => _inputError = 'Already selected.');
      return;
    }
    if (widget.maxSelections != null &&
        widget.selectedValues.length >= widget.maxSelections!) {
      setState(
        () =>
            _inputError = 'You can select up to ${widget.maxSelections} items.',
      );
      return;
    }

    widget.onChanged({...widget.selectedValues, value});
    _controller.clear();
    setState(() => _inputError = null);
  }

  void _toggleOption(String option, bool selected) {
    final values = Set<String>.from(widget.selectedValues);
    if (selected) {
      if (widget.maxSelections != null &&
          values.length >= widget.maxSelections!) {
        setState(
          () => _inputError =
              'You can select up to ${widget.maxSelections} items.',
        );
        return;
      }
      values.add(option);
    } else {
      if (widget.lockMinimumSelection &&
          values.length <= widget.minSelections) {
        return;
      }
      values.removeWhere(
        (value) => value.toLowerCase() == option.toLowerCase(),
      );
    }

    widget.onChanged(values);
    setState(() => _inputError = null);
  }

  void _removeCustomValue(String option) {
    final values = Set<String>.from(widget.selectedValues)
      ..removeWhere(
        (value) => value.toLowerCase() == option.toLowerCase(),
      );
    widget.onChanged(values);
    setState(() => _inputError = null);
  }

  @override
  Widget build(BuildContext context) {
    final options = [...widget.options];
    for (final value in widget.selectedValues) {
      if (!_containsValue(options, value)) options.add(value);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.title, style: TextStyle(fontWeight: FontWeight.w700)),
        SizedBox(height: 4),
        Text(
          '${widget.selectedValues.length} selected · ${widget.selectionHint}',
          style: TextStyle(fontSize: 12, color: MitraColors.muted),
        ),
        SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options.map((option) {
            final isCustom = !_containsValue(widget.options, option);
            if (isCustom) {
              return InputChip(
                label: Text(option),
                selected: true,
                onDeleted: () => _removeCustomValue(option),
                deleteIcon: Icon(Icons.close, size: 18),
                deleteButtonTooltipMessage: 'Remove $option',
              );
            }

            return FilterChip(
              label: Text(option),
              selected: _containsValue(widget.selectedValues, option),
              onSelected: (selected) => _toggleOption(option, selected),
            );
          }).toList(),
        ),
        SizedBox(height: 10),
        TextField(
          controller: _controller,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _addCustomValue(),
          decoration: InputDecoration(
            labelText: widget.addLabel,
            hintText: 'Type and tap Add',
            suffixIcon: IconButton(
              tooltip: 'Add custom item',
              onPressed: _addCustomValue,
              icon: Icon(Icons.add),
            ),
          ),
        ),
        if (_inputError != null) ...[
          SizedBox(height: 4),
          Text(
            _inputError!,
            style: TextStyle(fontSize: 12, color: MitraColors.danger),
          ),
        ],
      ],
    );
  }
}
