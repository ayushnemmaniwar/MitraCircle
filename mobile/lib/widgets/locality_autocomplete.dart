import 'package:flutter/material.dart';
import '../data/mock_data.dart';

class LocalityAutocomplete extends StatelessWidget {
  final String initialValue;
  final String label;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSelected;

  const LocalityAutocomplete({
    required this.initialValue,
    required this.label,
    required this.onChanged,
    required this.onSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Autocomplete<String>(
      initialValue: TextEditingValue(text: initialValue),
      optionsBuilder: (value) {
        final query = value.text.trim().toLowerCase();
        return localityOptions.where(
          (locality) => locality.toLowerCase().contains(query),
        );
      },
      onSelected: onSelected,
      fieldViewBuilder: (
        context,
        controller,
        focusNode,
        onFieldSubmitted,
      ) {
        return TextField(
          controller: controller,
          focusNode: focusNode,
          textCapitalization: TextCapitalization.words,
          onChanged: onChanged,
          onSubmitted: (_) => onFieldSubmitted(),
          decoration: InputDecoration(
            labelText: label,
            hintText: 'Search an area',
            suffixIcon: Icon(Icons.search),
          ),
        );
      },
    );
  }
}
