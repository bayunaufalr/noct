import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../features/account/account_page.dart';
import '../features/home/home_dashboard_page.dart';
import '../features/more/more_page.dart';
import '../features/route_planner/route_planner_page.dart';
import '../features/running/activity_setup_page.dart';
import '../features/running/models/run_session.dart';
import '../features/running/running_page.dart';
import '../features/running/services/training_plan_repository.dart';
import '../features/running/services/training_plan_service.dart';
import '../screens/timer_page.dart';
import '../services/app_language_service.dart';
import '../theme/volt_theme.dart';
import '../widgets/noct_primary_navigation.dart';
import 'strength_training_page.dart';

class SportDashboardPage extends StatelessWidget {
  const SportDashboardPage({super.key, required this.profile});

  final Map<String, dynamic> profile;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: voltThemeModeNotifier,
      builder: (context, mode, _) {
        final systemBrightness = MediaQuery.platformBrightnessOf(context);
        final brightness = mode == ThemeMode.system
            ? systemBrightness
            : mode == ThemeMode.dark
                ? Brightness.dark
                : Brightness.light;
        return Theme(
          data: buildVoltTheme(brightness: brightness),
          child: RootShell(profile: profile),
        );
      },
    );
  }
}

Future<void> _restorePlanNotificationsAfterLogin() async {
  try {
    await TrainingPlanRepository.instance.restoreUpcomingNotifications().timeout(
      const Duration(seconds: 20),
    );
  } catch (error) {
    debugPrint('Pengingat rencana latihan belum dapat dipulihkan: $error');
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key, required this.profile});

  final Map<String, dynamic> profile;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      unawaited(_restorePlanNotificationsAfterLogin());
    });
  }
  int _index = 0;
  int? _previousTab;
  List<RunPoint> _plannedRoute = <RunPoint>[];
  ActivityStartConfig? _activeRunConfig;
  bool _showRunningPage = false;
  bool _runningSessionActive = false;
  bool _exitDialogOpen = false;
  int _runPageGeneration = 0;

  final GlobalKey<HomeDashboardPageState> _homeKey =
      GlobalKey<HomeDashboardPageState>();
  final GlobalKey<ActivitySetupPageState> _activityKey =
      GlobalKey<ActivitySetupPageState>();
  final GlobalKey<AccountPageState> _accountKey = GlobalKey<AccountPageState>();

  List<Widget> get _pages => <Widget>[
        HomeDashboardPage(
          key: _homeKey,
          onRecord: () => _selectTab(2),
          onHistory: () => _openAccountSection(1),
          onStartPlannedSession: _startPlannedSession,
        ),
        RoutePlannerPage(
          active: _index == 1,
          onUseRoute: (List<RunPoint> route) {
            _plannedRoute = List<RunPoint>.unmodifiable(route);
            _selectTab(2);
          },
        ),
        ActivitySetupPage(
          key: _activityKey,
          sessionAlreadyActive: _runningSessionActive,
          onStart: _startActivity,
        ),
        MorePage(
          onOpenTimer: () => _selectTab(6),
          onOpenStrength: () => _selectTab(5),
        ),
        AccountPage(key: _accountKey),
        StrengthTrainingPage(
          profile: widget.profile,
          onBack: () => _selectTab(0),
        ),
        TimerPage(onBack: () => _selectTab(0)),
      ];

  Future<void> _openRecordOptions() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.gps_fixed_rounded),
                title: const Text('Rekam aktivitas'),
                subtitle: const Text('Lari, jalan, sepeda, indoor, dan interval'),
                onTap: () => Navigator.pop(sheetContext, 'activity'),
              ),
              ListTile(
                leading: const Icon(Icons.fitness_center_rounded),
                title: const Text('Latihan kekuatan'),
                subtitle: const Text('Mulai program otot dan catat setiap set'),
                onTap: () => Navigator.pop(sheetContext, 'strength'),
              ),
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('Timer latihan'),
                subtitle: const Text('Timer ronde, interval, dan istirahat'),
                onTap: () => Navigator.pop(sheetContext, 'timer'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'activity':
        _selectTab(2);
        break;
      case 'strength':
        _selectTab(5);
        break;
      case 'timer':
        _selectTab(6);
        break;
    }
  }

  void _selectTab(int value) {
    if (value < 0 || value > 6 || value == _index) return;
    _previousTab = _index;
    _showTab(value);
  }

  void _showTab(int value) {
    if (_index != value) setState(() => _index = value);
    switch (value) {
      case 0:
        unawaited(_homeKey.currentState?.reload() ?? Future<void>.value());
        break;
      case 1:
        break;
      case 2:
        unawaited(_activityKey.currentState?.loadLocation() ?? Future<void>.value());
        unawaited(_activityKey.currentState?.refreshTrainingPlan() ?? Future<void>.value());
        break;
      case 3:
        break;
      case 4:
        unawaited(_accountKey.currentState?.reload() ?? Future<void>.value());
        break;
      case 5:
      case 6:
        break;
    }
  }

  void _handleBackNavigation() {
    if (!mounted || _showRunningPage) return;

    if (_index == 2 && (_activityKey.currentState?.handleBack() ?? false)) {
      return;
    }
    if (_index == 4 && (_accountKey.currentState?.handleBack() ?? false)) {
      return;
    }
    final int? previousTab = _previousTab;
    if (previousTab != null) {
      _previousTab = null;
      _showTab(previousTab);
      return;
    }
    if (_index != 0) {
      _showTab(0);
      return;
    }
    unawaited(_confirmExitApplication());
  }

  void _openAccountSection(int section) {
    _selectTab(4);
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      _accountKey.currentState?.openSection(section);
    });
  }

  void _startPlannedSession(PlannedTrainingSession planned) {
    final TrainingPlanDay day = planned.day;
    if (day.isRestDay || day.completed || day.notCompleted) return;
    if (_runningSessionActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selesaikan sesi yang sedang merekam terlebih dahulu.')),
      );
      return;
    }
    _startActivity(ActivityStartConfig(
      activityType: day.activityType,
      environment: day.activityType == RunActivityType.hiit
          ? RunEnvironment.indoor
          : RunEnvironment.outdoor,
      intervalPlan: day.intervalPlan,
      paceNotificationsEnabled: false,
      activityDetails: day.description,
      targetDurationMinutes: day.durationMinutes,
      plannedWorkoutTitle: day.title,
      plannedWorkoutDescription: day.description,
      trainingPlanId: planned.planId,
      trainingPlanDayId: day.id,
    ));
  }

  void _startActivity(ActivityStartConfig config) {
    if (_runningSessionActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLanguageService.text(
            context,
            'Sesi sebelumnya masih merekam. Selesaikan sesi itu sebelum memulai aktivitas baru.',
            'The current session is still recording. Finish it before starting another activity.',
          )),
        ),
      );
      return;
    }

    setState(() {
      _activeRunConfig = config;
      _runPageGeneration++;
      _showRunningPage = true;
      _index = 2;
    });
  }

  void _onRunningSessionActiveChanged(bool active) {
    if (!mounted || _runningSessionActive == active) return;
    setState(() => _runningSessionActive = active);
  }

  void _minimizeRunningPage() {
    if (!mounted) return;
    setState(() {
      _showRunningPage = false;
      _index = 0;
      _previousTab = null;
    });
  }

  void _exitRunningPage() {
    if (!mounted) return;
    setState(() {
      _activeRunConfig = null;
      _showRunningPage = false;
      _runningSessionActive = false;
      _index = 0;
      _previousTab = null;
    });
    unawaited(_homeKey.currentState?.reload() ?? Future<void>.value());
    unawaited(_accountKey.currentState?.reload() ?? Future<void>.value());
    unawaited(_activityKey.currentState?.refreshTrainingPlan() ?? Future<void>.value());
  }

  void _openAiPlanRequestFromRun() {
    if (!mounted) return;
    setState(() {
      _activeRunConfig = null;
      _showRunningPage = false;
      _runningSessionActive = false;
      _index = 2;
      _previousTab = 0;
    });
    unawaited(_homeKey.currentState?.reload() ?? Future<void>.value());
    unawaited(_accountKey.currentState?.reload() ?? Future<void>.value());
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      unawaited(
        _activityKey.currentState?.openAiRequestPlanner(reviseCurrentPlan: true) ??
            Future<void>.value(),
      );
    });
  }

  Widget _activeSessionBanner(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final ActivityStartConfig? config = _activeRunConfig;
    final String? plannedName = config?.plannedWorkoutTitle?.trim();
    final String activity;
    if (plannedName != null && plannedName.isNotEmpty) {
      activity = plannedName;
    } else if (config?.activityType == RunActivityType.walk) {
      activity = AppLanguageService.text(context, 'Jalan', 'Walk');
    } else if (config?.activityType == RunActivityType.cycle) {
      activity = AppLanguageService.text(context, 'Sepeda', 'Cycling');
    } else if (config?.activityType == RunActivityType.hiit) {
      activity = 'HIIT';
    } else {
      activity = AppLanguageService.text(context, 'Lari', 'Run');
    }
    return Material(
      color: colors.surface,
      elevation: 5,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54, maxHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(border: Border.all(color: colors.outline)),
        child: Row(
          children: <Widget>[
            Icon(Icons.gps_fixed_rounded, color: colors.onSurface, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                AppLanguageService.text(
                  context,
                  '$activity masih merekam',
                  '$activity is still recording',
                ),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () => setState(() => _showRunningPage = true),
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 36),
              ),
              child: Text(
                AppLanguageService.text(context, 'Kembali', 'Resume'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmExitApplication() async {
    if (!mounted || _exitDialogOpen) return;
    _exitDialogOpen = true;
    try {
      final bool? shouldExit = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: Text(AppLanguageService.text(
            context,
            'Apakah Anda ingin keluar dari NOCT?',
            'Do you want to exit NOCT?',
          )),
          actionsAlignment: MainAxisAlignment.center,
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
          actions: <Widget>[
            SizedBox(
              width: 108,
              child: TextButton(
                style: TextButton.styleFrom(alignment: Alignment.center),
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(AppLanguageService.text(context, 'Batal', 'Cancel')),
              ),
            ),
            SizedBox(
              width: 108,
              child: FilledButton(
                style: FilledButton.styleFrom(alignment: Alignment.center),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(AppLanguageService.text(context, 'Keluar', 'Exit')),
              ),
            ),
          ],
        ),
      );
      if (shouldExit == true && mounted) {
        await SystemNavigator.pop();
      }
    } finally {
      _exitDialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ActivityStartConfig? config = _activeRunConfig;
    return PopScope<Object?>(
      canPop: _showRunningPage,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop || _showRunningPage) return;
        _handleBackNavigation();
      },
      child: Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Offstage(
            offstage: _showRunningPage,
            child: TickerMode(
              enabled: !_showRunningPage,
              child: IndexedStack(index: _index, children: _pages),
            ),
          ),
          if (config != null)
            Offstage(
              offstage: !_showRunningPage,
              child: TickerMode(
                enabled: _showRunningPage,
                child: RunningPage(
                  key: ValueKey<int>(_runPageGeneration),
                  activityType: config.activityType,
                  environment: config.environment,
                  initialIntervalPlan: config.intervalPlan,
                  activityDetails: config.activityDetails,
                  targetDistanceKm: config.targetDistanceKm,
                  targetPaceSecondsPerKm: config.targetPaceSecondsPerKm,
                  targetDurationMinutes: config.targetDurationMinutes,
                  plannedWorkoutTitle: config.plannedWorkoutTitle,
                  plannedWorkoutDescription: config.plannedWorkoutDescription,
                  trainingPlanId: config.trainingPlanId,
                  trainingPlanDayId: config.trainingPlanDayId,
                  plannedRoute: _plannedRoute,
                  paceNotificationsEnabled: config.paceNotificationsEnabled,
                  autoStart: true,
                  onExit: _exitRunningPage,
                  onRequestAiPlan: _openAiPlanRequestFromRun,
                  onMinimize: _minimizeRunningPage,
                  onSessionActiveChanged: _onRunningSessionActiveChanged,
                  isVisible: _showRunningPage,
                ),
              ),
            ),
          if (!_showRunningPage && _runningSessionActive)
            Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: _activeSessionBanner(context),
            ),
        ],
      ),
      bottomNavigationBar: _showRunningPage
          ? null
          : NoctPrimaryNavigation(
              selectedIndex: _index == 4 ? 2 : ((_index == 0) ? 0 : ((_index == 2 || _index == 5 || _index == 6) ? 1 : -1)),
              onHome: () => _selectTab(0),
              onRecord: _openRecordOptions,
              onMe: () => _selectTab(4),
              actions: [
                NoctNavigationAction(
                  label: 'Rute',
                  icon: Icons.map_outlined,
                  onPressed: () => _selectTab(1),
                ),
                NoctNavigationAction(
                  label: 'Latihan kekuatan',
                  icon: Icons.fitness_center_outlined,
                  onPressed: () => _selectTab(5),
                ),
                NoctNavigationAction(
                  label: 'Timer latihan',
                  icon: Icons.timer_outlined,
                  onPressed: () => _selectTab(6),
                ),
                NoctNavigationAction(
                  label: 'Lainnya',
                  icon: Icons.more_horiz_rounded,
                  onPressed: () => _selectTab(3),
                ),
                NoctNavigationAction(
                  label: 'Riwayat aktivitas',
                  icon: Icons.history_rounded,
                  onPressed: () => _openAccountSection(1),
                ),
              ],
            ),
      ),
    );
  }
}
