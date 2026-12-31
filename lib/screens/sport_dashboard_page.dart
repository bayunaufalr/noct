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
          onOpenTimer: () => _openPage(const TimerPage()),
          onOpenStrength: () => _openPage(
            StrengthTrainingPage(profile: widget.profile),
          ),
        ),
        AccountPage(key: _accountKey),
      ];

  void _selectTab(int value) {
    if (value < 0 || value > 4 || value == _index) return;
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

  Future<void> _openPage(Widget page) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext routeContext) => Theme(
          data: buildVoltTheme(brightness: Theme.of(context).brightness),
          child: page,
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
          : _NoctCompactBottomNavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _selectTab,
            ),
      ),
    );
  }
}



/// Bilah navigasi ringkas bergaya Olahraga NOCT: lima tab dengan tinggi visual ringkas,
/// latar ivory, garis pemisah tipis, dan aksen maroon NOCT.
class _NoctCompactBottomNavigationBar extends StatelessWidget {
  const _NoctCompactBottomNavigationBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const List<IconData> _icons = <IconData>[
    Icons.home_outlined,
    Icons.map_outlined,
    Icons.add_rounded,
    Icons.more_horiz_rounded,
    Icons.person_outline_rounded,
  ];
  static const List<IconData> _selectedIcons = <IconData>[
    Icons.home_rounded,
    Icons.map_rounded,
    Icons.add_rounded,
    Icons.more_horiz_rounded,
    Icons.person_rounded,
  ];
  List<String> _labels(BuildContext context) => <String>[
    AppLanguageService.text(context, 'Beranda', 'Home'),
    AppLanguageService.text(context, 'Rute', 'Routes'),
    AppLanguageService.text(context, 'Rekam', 'Record'),
    AppLanguageService.text(context, 'Lainnya', 'More'),
    AppLanguageService.text(context, 'Saya', 'Me'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final labels = _labels(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 44,
          child: Row(
            children: List<Widget>.generate(labels.length, (index) {
              final selected = index == selectedIndex;
              final accent = colors.primary;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: selected,
                  label: labels[index],
                  child: InkWell(
                    onTap: () => onDestinationSelected(index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (index == 2)
                            Container(
                              width: 28,
                              height: 23,
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              alignment: Alignment.center,
                              child: Icon(_selectedIcons[index], size: 18,
                                  color: colors.onPrimary),
                            )
                          else
                            Icon(
                              selected ? _selectedIcons[index] : _icons[index],
                              size: 18,
                              color: selected ? accent : colors.onSurfaceVariant,
                            ),
                          const SizedBox(height: 2),
                          Text(
                            labels[index],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 8.5,
                              height: 1.0,
                              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                              color: selected ? accent : colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
