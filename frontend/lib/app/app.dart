import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import '../core/data/categories_repository.dart';
import '../core/network/connectivity_service.dart';
import '../core/sync/sync_engine.dart';
import '../core/update/auto_update.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/island_toast.dart';
import '../core/widgets/sync_banner.dart';
import '../core/widgets_home/home_widget_service.dart';
import '../core/widgets_home/widget_appearance_service.dart';
import '../features/analytics/application/analytics_controller.dart';
import '../features/auth/application/auth_controller.dart';
import '../features/auth/domain/auth_state.dart';
import '../features/contacts/data/contacts_repository.dart';
import '../features/dashboard/application/dashboard_controller.dart';
import '../features/goals/application/goals_controller.dart';
import '../features/goals/domain/goal.dart';
import '../features/shared/application/owed_controller.dart';
import '../features/settings/application/widget_appearance_controller.dart';
import '../features/transactions/application/transactions_controller.dart';
import 'router.dart';

class ExpensyApp extends ConsumerStatefulWidget {
  const ExpensyApp({super.key});

  @override
  ConsumerState<ExpensyApp> createState() => _ExpensyAppState();
}

class _ExpensyAppState extends ConsumerState<ExpensyApp>
    with WidgetsBindingObserver {
  StreamSubscription<Uri?>? _widgetClickSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initHomeWidgetDeepLinks();
    // Push saved widget appearance to the home screen once mounted, so the
    // widgets reflect persisted settings even after an app reinstall.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        WidgetAppearanceService.applyAll(ref.read(widgetAppearanceProvider)),
      );
      // Warm a possibly-suspended server and flush any queued writes on launch.
      _kickSync();
    });
  }

  /// Drains the outbox; [SyncEngine.process] internally checks connectivity and
  /// wakes the server first, so this is safe to call opportunistically.
  void _kickSync() =>
      unawaited(ref.read(syncEngineProvider.notifier).process());

  /// Rebuild when the phone toggles light/dark so System mode re-resolves the
  /// active palette (see [build]).
  @override
  void didChangePlatformBrightness() => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // Fire-and-forget: result handled by screen-level listeners (dashboard,
      // profile). Interval-gated to at most once every 7 days.
      maybeAutoCheckOnResume(ref);
      // Resuming is a good moment to retry queued writes (the server may have
      // suspended while we were backgrounded).
      _kickSync();
    }
  }

  /// Handle taps on the home-screen widgets: the warm-start stream while the app
  /// is running, plus the cold-start URI captured when the app was launched from
  /// a widget.
  Future<void> _initHomeWidgetDeepLinks() async {
    _widgetClickSub = HomeWidget.widgetClicked.listen(_handleWidgetUri);
    final launchUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
    if (launchUri != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _handleWidgetUri(launchUri),
      );
    }
  }

  void _handleWidgetUri(Uri? uri) {
    if (uri == null || !mounted) return;
    final router = ref.read(routerProvider);
    switch (uri.host) {
      case 'add':
        router.push('/add');
      case 'transactions':
        router.go('/transactions');
      case 'goals':
        router.go('/profile/goals');
      case 'budget':
        router.go('/profile');
      default:
        router.go('/');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetClickSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Push the latest dashboard snapshot to the home-screen widgets whenever it
    // changes — this covers app launch, SWR background refresh, and any mutation
    // that invalidates the dashboard (add expense, delete, budget change).
    // The signed-out state has no month; it is handled by the auth listener, so
    // a launch that is still restoring the session doesn't blank the widgets.
    ref.listen<AsyncValue<DashboardState>>(dashboardControllerProvider, (
      _,
      next,
    ) {
      final data = next.asData?.value;
      if (data != null && data.month.isNotEmpty) {
        unawaited(HomeWidgetService.sync(data));
      }
    });
    ref.listen<AsyncValue<List<Goal>>>(goalsControllerProvider, (_, next) {
      final signedIn =
          ref.read(authControllerProvider).value is AuthAuthenticated;
      final goals = next.asData?.value;
      if (signedIn && goals != null) {
        unawaited(HomeWidgetService.syncGoals(goals));
      }
    });
    ref.listen<AsyncValue<AuthState>>(authControllerProvider, (_, next) {
      if (next.asData?.value is AuthUnauthenticated) {
        unawaited(HomeWidgetService.clear());
      }
    });

    // When connectivity returns, try to flush the outbox.
    ref.listen<AsyncValue<bool>>(hasNetworkProvider, (prev, next) {
      if (next.value == true && prev?.value != true) _kickSync();
    });

    // After the SyncEngine drains queued writes, refetch canonical data so the
    // optimistic overlays are replaced by the server's source of truth.
    ref.listen<SyncEngineState>(syncEngineProvider, (prev, next) {
      if (next.lastSyncedAt != null &&
          next.lastSyncedAt != prev?.lastSyncedAt) {
        ref.invalidate(categoriesProvider);
        ref.invalidate(contactsProvider);
        ref.invalidate(dashboardControllerProvider);
        ref.invalidate(transactionsControllerProvider);
        ref.invalidate(analyticsControllerProvider);
        ref.invalidate(owedControllerProvider);
      }
    });

    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Expensy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      // App-wide offline/sync status bar above the navigator. Self-hides when
      // there's nothing to report.
      // The status island floats above every route, sheets and dialogs too.
      builder: (context, child) => Stack(
        children: [
          Column(
            children: [
              const SyncBanner(),
              Expanded(child: child ?? const SizedBox.shrink()),
            ],
          ),
          IslandToastHost(key: IslandToast.hostKey),
        ],
      ),
      routerConfig: router,
    );
  }
}
