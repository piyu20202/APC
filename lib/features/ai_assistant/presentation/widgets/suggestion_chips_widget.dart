import 'package:flutter/material.dart';

class SuggestionChipsWidget extends StatelessWidget {
  final List<String> chips;
  final ValueChanged<String>? onSelected;
  final bool enabled;

  const SuggestionChipsWidget({
    super.key,
    required this.chips,
    this.onSelected,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    if (chips.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final label = chips[index];
          return ActionChip(
            label: Text(label),
            onPressed: enabled && onSelected != null
                ? () => onSelected!(label)
                : null,
            backgroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFF151D51)),
            labelStyle: const TextStyle(
              color: Color(0xFF151D51),
              fontSize: 13,
            ),
          );
        },
      ),
    );
  }
}
