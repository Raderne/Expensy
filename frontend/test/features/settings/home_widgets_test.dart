import 'package:expensy/core/models/category.dart';
import 'package:expensy/core/widgets_home/home_widget_service.dart';
import 'package:expensy/features/dashboard/application/dashboard_controller.dart';
import 'package:expensy/features/dashboard/domain/dashboard_summary.dart';
import 'package:expensy/features/dashboard/domain/recent_transaction.dart';
import 'package:expensy/features/goals/application/goals_controller.dart';
import 'package:expensy/features/goals/domain/goal.dart';
import 'package:expensy/features/settings/application/widget_appearance_controller.dart';
import 'package:expensy/features/settings/domain/widget_appearance.dart';
import 'package:expensy/features/settings/presentation/widget_appearance_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _food = Category(
  id: 'c1',
  key: 'food',
  label: 'Food',
  abbr: 'FO',
  color: '#F56B1E',
  bgTint: '#FFF0E7',
);
const _custom = Category(
  id: 'c2',
  key: 'custom_x',
  label: 'Dog',
  abbr: 'DO',
  color: '#1B45D0',
  bgTint: '#E7ECFF',
);

RecentTransaction _tx(String id, double amount, Category c, {String? note}) =>
    RecentTransaction(
      id: id,
      amount: amount,
      note: note,
      occurredAt: DateTime.utc(2026, 12, 5),
      category: c,
    );

DashboardState _state(List<RecentTransaction> txs) => DashboardState(
  summary: const DashboardSummary(
    balance: 0,
    net: 0,
    income: 0,
    expenses: 0,
    budget: BudgetInfo(
      amount: 2200,
      spent: 351.5,
      pct: 16,
      billsPaid: 200,
      billsDue: 75.25,
    ),
  ),
  recentTransactions: txs,
  month: '2026-12',
);

Goal _goal(String name, double saved) => Goal(
  id: name,
  name: name,
  icon: 'flight',
  color: '#2DD4BF',
  targetAmount: 1000,
  savedAmount: saved,
);

class _Dash extends DashboardController {
  @override
  Future<DashboardState> build() async =>
      _state([_tx('1', -23.4, _food, note: 'Lunch')]);
}

class _Goals extends GoalsController {
  @override
  Future<List<Goal>> build() async => [_goal('Japan trip', 340)];
}

void main() {
  group('widget data', () {
    test('sends raw budget figures and dates for the widgets to work out', () {
      final data = dashboardWidgetData(
        _state([_tx('1', -23.4, _food, note: 'Lunch'), _tx('2', 50, _custom)]),
      );
      expect(data['signed_in'], true);
      expect(data['budget_amount'], '2200.00');
      expect(data['budget_spent'], '351.50');
      expect(data['budget_bills_paid'], '200.00');
      expect(data['budget_bills_due'], '75.25');
      expect(data['budget_month'], '2026-12');
      expect(data['tx_count'], '2');
      expect(data['tx0_date'], '2026-12-05');
      expect(data['tx0_amount'], '−23.40\u00A0DH');
      expect(data['tx0_color'], '#ff7a2f');
      expect(data['tx0_icon'], '${Icons.restaurant_rounded.codePoint}');
      expect(data['tx1_amount'], '+50.00\u00A0DH');
      expect(data['tx1_income'], true);
      // A custom category has no icon; the widget draws its letters instead.
      expect(data['tx1_icon'], '');
      // Rows past the end are cleared.
      expect(data['tx2_label'], '');
      expect(data['tx3_label'], '');
    });

    test('never sends more rows than the widget can show', () {
      final data = dashboardWidgetData(
        _state([for (var i = 0; i < 6; i++) _tx('$i', -1, _food)]),
      );
      expect(data['tx_count'], '4');
      expect(data.containsKey('tx4_label'), isFalse);
    });

    test('shows the goal furthest from done', () {
      final data = goalWidgetData([_goal('Laptop', 900), _goal('Trip', 340)]);
      expect(data['goal_name'], 'Trip');
      expect(data['goal_pct'], '34');
      expect(data['goal_left'], '660\u00A0DH to go');
      expect(
        goalWidgetData([_goal('Trip', 1200)])['goal_left'],
        'Goal reached',
      );
      expect(goalWidgetData(const [])['goal_name'], '');
    });
  });

  test('looks saved by older versions carry over', () {
    expect(
      WidgetLook.decode('transparent|85|match', WidgetType.budget),
      WidgetLook.glass,
    );
    expect(
      WidgetLook.decode('solid|85|dark', WidgetType.budget),
      WidgetLook.dark,
    );
    expect(
      WidgetLook.decode('solid|85|match', WidgetType.budget),
      WidgetLook.color,
    );
    expect(WidgetLook.decode(null, WidgetType.recent), WidgetLook.dark);
    expect(WidgetLook.decode('glass', WidgetType.recent), WidgetLook.glass);
  });

  testWidgets('settings screen previews each widget and changes its look', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 2000 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('home_widget'),
      (call) async {
        calls.add(call);
        return true;
      },
    );
    final container = ProviderContainer(
      overrides: [
        dashboardControllerProvider.overrideWith(_Dash.new),
        goalsControllerProvider.overrideWith(_Goals.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: WidgetAppearanceScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1,849\u00A0DH'), findsOneWidget);
    expect(find.text('Japan trip'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.bySemanticsLabel('Budget, See-through'));
    await tester.pumpAndSettle();
    expect(
      container.read(widgetAppearanceProvider)[WidgetType.budget],
      WidgetLook.glass,
    );
    expect(
      calls.any(
        (c) =>
            c.method == 'saveWidgetData' &&
            c.arguments['id'] == 'wcfg_budget_look' &&
            c.arguments['data'] == 'glass',
      ),
      isTrue,
    );
  });
}
