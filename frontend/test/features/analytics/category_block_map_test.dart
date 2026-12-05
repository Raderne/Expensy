import 'package:expensy/features/analytics/domain/analytics_breakdown.dart';
import 'package:expensy/features/analytics/presentation/widgets/category_block_map.dart';
import 'package:flutter_test/flutter_test.dart';

BreakdownItem _item(String key, double amount) => BreakdownItem(
  categoryId: key,
  key: key,
  label: key,
  color: '#888888',
  amount: amount,
  pct: 0,
);

void main() {
  test('sorts biggest first and drops zero amounts', () {
    final blocks = CategoryBlockMap.blocksFor([
      _item('food', 50),
      _item('home', 120),
      _item('fun', 0),
    ]);
    expect(blocks.map((b) => b.label), ['home', 'food']);
    expect(blocks.first.share, closeTo(120 / 170, 1e-9));
  });

  test('folds the tail beyond the block limit into Other', () {
    final blocks = CategoryBlockMap.blocksFor([
      _item('a', 60),
      _item('b', 50),
      _item('c', 40),
      _item('d', 30),
      _item('e', 20),
      _item('f', 10),
    ]);
    expect(blocks, hasLength(CategoryBlockMap.maxBlocks));
    expect(blocks.last.label, 'Other');
    expect(blocks.last.amount, 30); // e + f
    expect(
      blocks.fold<double>(0, (s, b) => s + b.share),
      closeTo(1, 1e-9),
    );
  });

  test('no spending gives no blocks', () {
    expect(CategoryBlockMap.blocksFor([_item('a', 0)]), isEmpty);
  });
}
