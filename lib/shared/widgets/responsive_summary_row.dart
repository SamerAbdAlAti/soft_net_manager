import 'package:flutter/material.dart';

/// Lays out summary cards in a row when there's enough space,
/// or wraps them to multiple rows on narrower screens.
class ResponsiveSummaryRow extends StatelessWidget {
  final List<Widget> cards;
  final double minCardWidth;
  final double spacing;

  const ResponsiveSummaryRow({
    super.key,
    required this.cards,
    this.minCardWidth = 160,
    this.spacing = 12,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final cols = ((constraints.maxWidth + spacing) / (minCardWidth + spacing))
            .floor()
            .clamp(1, cards.length);
        final cardWidth =
            (constraints.maxWidth - (cols - 1) * spacing) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((c) => SizedBox(width: cardWidth, child: c))
              .toList(),
        );
      },
    );
  }
}
