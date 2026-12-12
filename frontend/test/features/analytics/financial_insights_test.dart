import 'dart:async';

import 'package:dio/dio.dart';
import 'package:expensy/core/cache/http_cache.dart';
import 'package:expensy/features/analytics/application/analytics_insights_controller.dart';
import 'package:expensy/features/analytics/data/analytics_repository.dart';
import 'package:expensy/features/analytics/domain/financial_insights.dart';
import 'package:expensy/features/analytics/presentation/financial_insights_screen.dart';
import 'package:expensy/features/analytics/presentation/widgets/ai_insights_card.dart';
import 'package:expensy/features/analytics/presentation/widgets/insights_report.dart';
import 'package:expensy/features/goals/application/goals_controller.dart';
import 'package:expensy/features/goals/domain/goal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

class _MemoryCache implements HttpCache {
  @override
  Future<void> clear() async {}

  @override
  Future<Map<String, dynamic>?> read(String key) async => null;

  @override
  Future<void> write(String key, Map<String, dynamic> value) async {}
}

class _Repo extends AnalyticsRepository {
  _Repo() : super(Dio(), _MemoryCache());

  FinancialInsightsReport? report;
  Object? error;
  bool? lastRefresh;
  int calls = 0;
  Completer<FinancialInsightsReport>? gate;

  @override
  Future<FinancialInsightsReport> getInsights({
    required String month,
    bool refresh = false,
  }) async {
    calls += 1;
    lastRefresh = refresh;
    final pending = gate;
    if (pending != null) return pending.future;
    if (error != null) throw error!;
    return report!;
  }
}

const _json = {
  'version': 3,
  'currencyCode': 'USD',
  'month': '2026-06',
  'generatedAt': '2026-06-15T12:00:00.000Z',
  'aiStatus': 'generated',
  'verdict': {
    'tone': 'strong',
    'label': 'Strong month',
    'headline': r'You kept $1,000 of the $3,000 that came in.',
    'detail': r'Spending is 83% of your $2,400 budget.',
  },
  'opportunities': [
    {
      'id': 'habit_1',
      'kind': 'habit',
      'target': 'transactions',
      'categoryId': 'c1',
      'transactionIds': ['t1', 't2', 't3'],
      'monthlySaving': 45,
      'title': 'Lunches out add up',
      'detail': 'Your notes say Lunch 3 times. Pack lunch twice a week.',
      'chips': [
        {'label': '3 times', 'amount': null},
        {'label': 'Total', 'amount': 90},
      ],
    },
    {
      'id': 'bill_1',
      'kind': 'bill',
      'target': 'recurring_expenses',
      'categoryId': null,
      'transactionIds': [],
      'monthlySaving': 15.99,
      'title': 'Review Netflix',
      'detail': 'Netflix renews every month.',
      'chips': [
        {'label': 'Netflix', 'amount': 15.99},
      ],
    },
  ],
  'comingUp': [
    {
      'label': 'Salary',
      'amount': 3000,
      'dueAt': '2026-07-01T00:00:00.000Z',
      'kind': 'income',
    },
    {
      'label': 'Netflix',
      'amount': 15.99,
      'dueAt': '2026-07-05T00:00:00.000Z',
      'kind': 'bill',
    },
  ],
  'nextMove': {
    'goalId': 'g1',
    'goalName': 'Trip',
    'amount': 400,
    'remaining': 800,
    'title': 'Top up Trip',
    'detail': r'June left $400 unspent.',
  },
  'goingWell': {'text': 'Spending is 10% lower than May.'},
  'scorecard': {
    'income': 3000,
    'expenses': 2000,
    'net': 1000,
    'savingsRatePct': 33,
    'budgetAmount': 2400,
    'budgetPct': 83,
    'incomeChangePct': 0,
    'expenseChangePct': -10,
  },
  'trend': [
    {
      'month': '2026-05',
      'income': 3000,
      'expenses': 2200,
      'net': 800,
      'savingsRatePct': 27,
      'hasActivity': true,
    },
    {
      'month': '2026-06',
      'income': 3000,
      'expenses': 2000,
      'net': 1000,
      'savingsRatePct': 33,
      'hasActivity': true,
    },
  ],
  'categoryChanges': [
    {
      'categoryId': 'c1',
      'label': 'Food',
      'amount': 1200,
      'sharePct': 60,
      'baselineAmount': 400,
      'changePct': 200,
    },
  ],
  'dataCoverage': {
    'historyMonths': 4,
    'notesAnalysed': 12,
    'limitations': ['No goals are set.'],
  },
};

FinancialInsightsReport _report({InsightAiStatus? status}) {
  final json = Map<String, dynamic>.from(_json);
  if (status == InsightAiStatus.unavailable) json['aiStatus'] = 'unavailable';
  return FinancialInsightsReport.fromJson(json);
}

class _NoGoals extends GoalsController {
  @override
  Future<List<Goal>> build() async => const [];
}

Widget _screen(_Repo repo) => ProviderScope(
  overrides: [
    analyticsRepositoryProvider.overrideWithValue(repo),
    goalsControllerProvider.overrideWith(_NoGoals.new),
  ],
  child: const MaterialApp(home: FinancialInsightsScreen(month: '2026-06')),
);

Widget _body(FinancialInsightsReport report, {MediaQueryData? media}) {
  final app = MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: InsightsReportBody(
          report: report,
          onOpportunity: (_) {},
          onNextMove: (_) {},
        ),
      ),
    ),
  );
  return media == null ? app : MediaQuery(data: media, child: app);
}

void main() {
  setUpAll(() => registerFallbackValue(RequestOptions(path: '/')));

  group('FinancialInsightsReport', () {
    test('parses verdict, opportunities, coming up and next move', () {
      final report = _report();
      expect(report.version, 3);
      expect(report.verdict.tone, InsightVerdictTone.strong);
      expect(report.headline, startsWith('You kept'));
      expect(report.opportunities, hasLength(2));
      expect(report.opportunities.first.kind, InsightOpportunityKind.habit);
      expect(report.opportunities.first.actionLabel, 'See these 3 expenses');
      expect(
        report.opportunities.last.target,
        InsightActionTarget.recurringExpenses,
      );
      expect(report.comingUp.first.isIncome, isTrue);
      expect(report.nextMove?.amount, 400);
      expect(report.goingWell, contains('10% lower'));
      expect(insightPath(InsightActionTarget.budget), '/profile');
      expect(formatInsightMoney(15.99, 'MAD'), '15.99\u00A0DH');
      expect(formatInsightMoney(8515.4, 'MAD'), '8,515\u00A0DH');
      // Reports from before the switch still say what they are in.
      expect(formatInsightMoney(8515.4, 'USD'), '\$8,515');
      final now = DateTime(2026, 6, 15, 18);
      expect(
        insightsWrittenLabel(DateTime(2026, 6, 15, 9), now),
        'Written today',
      );
      expect(
        insightsWrittenLabel(DateTime(2026, 6, 14), now),
        'Written yesterday',
      );
    });
  });

  group('AnalyticsRepository.getInsights', () {
    late _MockDio dio;
    late AnalyticsRepository repo;

    setUp(() {
      dio = _MockDio();
      repo = AnalyticsRepository(dio, _MemoryCache());
    });

    test('parses a 200 response', () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: '/analytics/insights'),
          statusCode: 200,
          data: {'insights': _json},
        ),
      );

      final report = await repo.getInsights(month: '2026-06');
      expect(report.headline, startsWith('You kept'));
      verify(
        () => dio.get<Map<String, dynamic>>(
          '/analytics/insights',
          queryParameters: {'month': '2026-06'},
        ),
      ).called(1);
    });

    test('sends refresh=true and maps insufficient data', () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: '/analytics/insights'),
          statusCode: 422,
          data: {'code': 'INSUFFICIENT_DATA', 'title': 'No data'},
        ),
      );

      await expectLater(
        () => repo.getInsights(month: '2026-06', refresh: true),
        throwsA(
          isA<AnalyticsApiException>().having(
            (e) => e.code,
            'code',
            'INSUFFICIENT_DATA',
          ),
        ),
      );
      verify(
        () => dio.get<Map<String, dynamic>>(
          '/analytics/insights',
          queryParameters: {'month': '2026-06', 'refresh': 'true'},
        ),
      ).called(1);
    });
  });

  group('InsightsController', () {
    late _Repo repo;

    setUp(() => repo = _Repo());

    ProviderContainer container() {
      final result = ProviderContainer(
        overrides: [analyticsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(result.dispose);
      return result;
    }

    test(
      'stays idle until generate, then keeps the report while refreshing',
      () async {
        repo.report = _report();
        final box = container();
        final provider = analyticsInsightsControllerProvider('2026-06');
        expect(box.read(provider), isNull);

        await box.read(provider.notifier).generate();
        expect(
          box.read(provider)?.asData?.value.headline,
          startsWith('You kept'),
        );
        expect(repo.lastRefresh, isFalse);

        repo.gate = Completer<FinancialInsightsReport>();
        final pending = box.read(provider.notifier).generate(refresh: true);
        expect(box.read(provider)?.isLoading, isTrue);
        expect(box.read(provider)?.value?.headline, startsWith('You kept'));

        repo.gate!.complete(_report());
        await pending;
        expect(repo.lastRefresh, isTrue);
        expect(box.read(provider)?.hasError, isFalse);
      },
    );

    test('surfaces insufficient data without a report', () async {
      repo.error = const AnalyticsApiException(
        status: 422,
        code: 'INSUFFICIENT_DATA',
        message: 'No data',
      );
      final box = container();
      await box
          .read(analyticsInsightsControllerProvider('2026-06').notifier)
          .generate();
      final state = box.read(analyticsInsightsControllerProvider('2026-06'));
      expect(state?.hasError, isTrue);
      expect((state?.error as AnalyticsApiException).code, 'INSUFFICIENT_DATA');
    });
  });

  group('insights UI', () {
    late _Repo repo;

    setUp(() => repo = _Repo()..report = _report());

    Future<void> pumpCard(WidgetTester tester) {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) =>
                const Scaffold(body: AiInsightsCard(month: '2026-06')),
          ),
          GoRoute(
            path: '/analytics/insights/:month',
            builder: (_, _) => const Scaffold(body: Text('opened-report')),
          ),
        ],
      );
      addTearDown(router.dispose);
      return tester.pumpWidget(
        ProviderScope(
          overrides: [analyticsRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
    }

    testWidgets('idle card discloses that notes are sent to Gemini', (
      tester,
    ) async {
      await pumpCard(tester);
      expect(find.text('Generate insights'), findsOneWidget);
      expect(
        find.textContaining('expense notes are sent to Google Gemini'),
        findsOneWidget,
      );
      expect(find.textContaining('Contact names are removed'), findsOneWidget);
      expect(repo.calls, 0);
    });

    testWidgets('opening the report shows loading, then the review', (
      tester,
    ) async {
      repo.gate = Completer<FinancialInsightsReport>();
      await tester.pumpWidget(_screen(repo));
      await tester.pump();
      expect(
        find.text('Reading your month: spending, notes, bills and goals…'),
        findsOneWidget,
      );

      repo.gate!.complete(_report());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.text('June review'), findsOneWidget);
      expect(find.text('Strong month'), findsOneWidget);
      expect(
        find.text('You kept \$1,000 of the \$3,000 that came in.'),
        findsOneWidget,
      );
      expect(find.text('Where you could save'), findsOneWidget);
      expect(find.text('~\$45/mo'), findsOneWidget);
      expect(find.text('up to \$15.99/mo'), findsOneWidget);
      expect(find.text('See these 3 expenses'), findsOneWidget);
    });

    testWidgets('insufficient data explains the next step', (tester) async {
      repo.error = const AnalyticsApiException(
        status: 422,
        code: 'INSUFFICIENT_DATA',
        message: 'No data',
      );
      await tester.pumpWidget(_screen(repo));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.text('Not enough to analyse yet'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('shows coming up, next move and going well', (tester) async {
      await tester.pumpWidget(_body(_report()));
      expect(find.text('Coming up'), findsOneWidget);
      expect(find.text('+\$3,000'), findsOneWidget);
      expect(find.text('Jul 1 · expected'), findsOneWidget);
      expect(find.text('Add \$400 to Trip'), findsOneWidget);
      expect(find.text('Spending is 10% lower than May.'), findsOneWidget);
      expect(find.textContaining('AI-generated'), findsOneWidget);
    });

    testWidgets('the numbers open on tap and expose the trend', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_body(_report()));
      expect(find.bySemanticsLabel(RegExp(r'Net by month')), findsNothing);
      await tester.ensureVisible(find.text('The numbers'));
      await tester.tap(find.text('The numbers'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp(r'Net by month')), findsOneWidget);
      expect(find.text('Budget used'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('unavailable commentary says Expensy wrote it', (tester) async {
      await tester.pumpWidget(
        _body(_report(status: InsightAiStatus.unavailable)),
      );
      expect(
        find.textContaining('AI commentary is unavailable'),
        findsOneWidget,
      );
      expect(find.text('Strong month'), findsOneWidget);
    });

    testWidgets('large text does not overflow', (tester) async {
      await tester.pumpWidget(
        _body(
          _report(),
          media: const MediaQueryData(
            size: Size(360, 1400),
            textScaler: TextScaler.linear(2),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('refresh keeps the report and asks for a recompute', (
      tester,
    ) async {
      await tester.pumpWidget(_screen(repo));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.text('Strong month'), findsOneWidget);

      repo.gate = Completer<FinancialInsightsReport>();
      await tester.tap(find.bySemanticsLabel('Refresh review'));
      await tester.pump();
      expect(find.text('Strong month'), findsOneWidget);
      expect(find.text('Writing…'), findsOneWidget);
      expect(repo.lastRefresh, isTrue);

      repo.gate!.complete(_report());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
    });
  });
}
