import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/analytics_breakdown.dart';

/// Spending by category as a block map: each category is a solid block whose
/// area matches its share of the month. Blocks are laid out slice-and-dice —
/// the biggest takes its share of the width, the rest split the remainder the
/// other way, and so on — so the largest category always reads first.
class CategoryBlockMap extends StatelessWidget {
  final List<BreakdownItem> items;
  final double height;

  /// More than this many categories and the smallest fold into "Other", so no
  /// block gets too thin to read.
  static const int maxBlocks = 5;
  static const double _gap = 8;

  const CategoryBlockMap({super.key, required this.items, this.height = 340});

  @override
  Widget build(BuildContext context) {
    final blocks = blocksFor(items);
    if (blocks.isEmpty) return const SizedBox.shrink();
    return SizedBox(height: height, child: _slice(blocks, Axis.horizontal));
  }

  /// Sorted biggest-first, with the tail beyond [maxBlocks] merged into one
  /// "Other" block. Zero-amount categories are dropped.
  static List<MapBlock> blocksFor(List<BreakdownItem> items) {
    final sorted = items.where((i) => i.amount > 0).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final total = sorted.fold<double>(0, (s, i) => s + i.amount);
    if (total <= 0) return const [];

    MapBlock of(BreakdownItem i) => MapBlock(
      label: i.label,
      amount: i.amount,
      share: i.amount / total,
      color: i.colorValue,
    );

    if (sorted.length <= maxBlocks) return sorted.map(of).toList();
    final head = sorted.take(maxBlocks - 1).map(of).toList();
    final rest = sorted
        .skip(maxBlocks - 1)
        .fold<double>(0, (s, i) => s + i.amount);
    return [
      ...head,
      MapBlock(
        label: 'Other',
        amount: rest,
        share: rest / total,
        color: AppColors.surfaceAlt,
      ),
    ];
  }

  Widget _slice(List<MapBlock> blocks, Axis axis) {
    if (blocks.length == 1) return _Block(block: blocks.first);
    final first = blocks.first;
    final rest = blocks.sublist(1);
    final restAmount = rest.fold<double>(0, (s, b) => s + b.amount);
    int flex(double v) => (v * 1000).round().clamp(1, 1 << 30);
    final next = axis == Axis.horizontal ? Axis.vertical : Axis.horizontal;

    return Flex(
      direction: axis,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: flex(first.amount),
          child: _Block(block: first),
        ),
        SizedBox(
          width: axis == Axis.horizontal ? _gap : 0,
          height: axis == Axis.vertical ? _gap : 0,
        ),
        Expanded(flex: flex(restAmount), child: _slice(rest, next)),
      ],
    );
  }
}

@immutable
class MapBlock {
  final String label;
  final double amount;
  final double share; // 0..1
  final Color color;

  const MapBlock({
    required this.label,
    required this.amount,
    required this.share,
    required this.color,
  });
}

class _Block extends StatelessWidget {
  final MapBlock block;
  const _Block({required this.block});

  @override
  Widget build(BuildContext context) {
    final fg = AppColors.onFill(block.color);
    final pct = '${(block.share * 100).round()}%';
    final money = NumberFormat.simpleCurrency(
      locale: 'en_US',
    ).format(block.amount);

    return Semantics(
      label: '${block.label}, $money, $pct of spending',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: block.color,
          borderRadius: BorderRadius.circular(22),
        ),
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, c) {
            // A long name in a narrow block shrinks rather than truncating.
            final label = FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                block.label,
                maxLines: 1,
                style: AppTextStyles.titleS.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w800,
                ),
              ),
            );
            // Too small for anything legible: colour alone, the label is in
            // the semantics.
            if (c.maxHeight < 18 || c.maxWidth < 28) {
              return const SizedBox.shrink();
            }
            // Short strip: one line, name and share.
            if (c.maxHeight < 64) {
              return Row(
                children: [
                  Expanded(child: label),
                  const SizedBox(width: 6),
                  Text(
                    pct,
                    style: AppTextStyles.labelStrong.copyWith(color: fg),
                  ),
                ],
              );
            }
            final big = c.maxWidth > 110 && c.maxHeight > 110;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                label,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        pct,
                        style: AppTextStyles.moneyDisplay(
                          size: big ? 30 : 22,
                          color: fg,
                        ),
                      ),
                    ),
                    Text(
                      money,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelStrong.copyWith(
                        color: fg,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
