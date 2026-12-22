import 'package:flutter/material.dart';

import 'controllers/app_preferences_controller.dart';
import 'controllers/auth_controller.dart';
import 'controllers/dashboard_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/study_sessions_controller.dart';
import 'core/network/api_client.dart';
import 'data/services/auth_service.dart';
import 'l10n/app_localizations.dart';
import 'l10n/l10n.dart';
import 'screens/ai_home.dart';
import 'screens/ai_insights_screen.dart';
import 'screens/assistant_chat_sheet.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/modules_screen.dart';
import 'screens/recommendations_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/statistics_screen.dart';
import 'screens/study_sessions_screen.dart';
import 'services/fast_api_ai_insights_repository.dart';
import 'services/ai_insights_repository.dart';
import 'services/chat_repository.dart';
import 'services/dashboard_repository.dart';
import 'services/fast_api_recommendations_repository.dart';
import 'services/fast_api_statistics_repository.dart';
import 'services/module_details_repository.dart';
import 'services/modules_repository.dart';
import 'services/recommendations_repository.dart';
import 'services/settings_repository.dart';
import 'services/statistics_repository.dart';
import 'services/study_sessions_repository.dart';
import 'services/study_reminder_service.dart';
import 'services/focus_service.dart';
import 'services/token_storage.dart';
import 'theme/app_theme.dart';
import 'widgets/app_bottom_nav.dart';
import 'widgets/app_loading_skeleton.dart';
import 'widgets/motion_indexed_stack.dart';

void main() {
  runApp(const AiLearningDashboardApp());
}

/// Application principale AI Learning Dashboard.
class AiLearningDashboardApp extends StatefulWidget {
  const AiLearningDashboardApp({
    super.key,
    this.authController,
    this.preferencesController,
    this.repository,
    this.modulesRepository,
    this.aiInsightsRepository,
    this.statisticsRepository,
    this.recommendationsRepository,
    this.moduleDetailsRepository,
    this.studySessionsRepository,
    this.settingsRepository,
    this.chatRepository,
  });

  final AuthController? authController;
  final AppPreferencesController? preferencesController;
  final DashboardRepository? repository;
  final ModulesRepository? modulesRepository;
  final AiInsightsRepository? aiInsightsRepository;
  final StatisticsRepository? statisticsRepository;
  final RecommendationsRepository? recommendationsRepository;
  final ModuleDetailsRepository? moduleDetailsRepository;
  final StudySessionsRepository? studySessionsRepository;
  final SettingsRepository? settingsRepository;
  final ChatRepository? chatRepository;

  @override
  State<AiLearningDashboardApp> createState() => _AiLearningDashboardAppState();
}

class _AiLearningDashboardAppState extends State<AiLearningDashboardApp> {
  late final AuthController _authController;
  late final bool _ownsAuthController;
  late final AppPreferencesController _preferencesController;
  late final bool _ownsPreferencesController;
  AuthStatus? _lastAuthStatus;

  @override
  void initState() {
    super.initState();
    _ownsAuthController = widget.authController == null;
    _ownsPreferencesController = widget.preferencesController == null;
    _preferencesController =
        widget.preferencesController ??
        AppPreferencesController(
          repository: widget.settingsRepository ?? defaultSettingsRepository,
        );
    _authController =
        widget.authController ??
        (AuthController(
          authService: AuthService(sharedApiClient),
          tokenStorage: SecureTokenStorage(),
          apiClient: sharedApiClient,
        )..initialize());
    _authController.addListener(_handleAuthChanged);
    _preferencesController.addListener(_handleRemindersPreference);
    _handleAuthChanged();
  }

  void _handleAuthChanged() {
    final current = _authController.status;
    if (current == _lastAuthStatus) return;
    _lastAuthStatus = current;
    if (current == AuthStatus.authenticated) {
      _handleRemindersPreference();
      _preferencesController.loadForAuthenticatedUser(
        userId: _authController.user?.id,
      );
    } else if (current == AuthStatus.unauthenticated) {
      if (_ownsAuthController) FocusService.stop();
      _preferencesController.reset();
      _handleRemindersPreference();
    }
  }

  void _handleRemindersPreference() {
    if (_ownsAuthController) {
      StudyReminderService.instance.setEnabled(
        _authController.status == AuthStatus.authenticated &&
            (_preferencesController.preferences?.notificationsEnabled ?? true),
      );
    }
  }

  @override
  void dispose() {
    _authController.removeListener(_handleAuthChanged);
    _preferencesController.removeListener(_handleRemindersPreference);
    if (_ownsAuthController) {
      _authController.dispose();
    }
    if (_ownsPreferencesController) {
      _preferencesController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _authController,
        _preferencesController,
        _authController.isOffline,
      ]),
      builder: (context, _) {
        return MaterialApp(
          title: 'AI Learning Dashboard',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(
            accent: _preferencesController.accent,
            highContrast: _preferencesController.highContrast,
          ),
          darkTheme: AppTheme.dark(
            accent: _preferencesController.accent,
            highContrast: _preferencesController.highContrast,
          ),
          highContrastTheme: AppTheme.light(
            accent: _preferencesController.accent,
            highContrast: true,
          ),
          highContrastDarkTheme: AppTheme.dark(
            accent: _preferencesController.accent,
            highContrast: true,
          ),
          themeMode: _preferencesController.themeMode,
          locale: _preferencesController.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) {
            if (!_authController.isOffline.value ||
                _authController.status != AuthStatus.authenticated) {
              return _preferencesController.wrapTextScale(context, child!);
            }
            return _preferencesController.wrapTextScale(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Material(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: ValueListenableBuilder<DateTime?>(
                          valueListenable: _authController.lastDataSync,
                          builder: (context, date, _) {
                            final local = MaterialLocalizations.of(context);
                            final sync = date == null
                                ? context.l10n.offlineUnknownSync
                                : '${context.l10n.offlineLastSync} · ${local.formatFullDate(date.toLocal())} ${local.formatTimeOfDay(TimeOfDay.fromDateTime(date.toLocal()), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}';
                            return Semantics(
                              liveRegion: true,
                              child: Text(
                                '${context.l10n.offlineSnapshot}\n$sync',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: child!),
                ],
              ),
            );
          },
          home: switch (_authController.status) {
            AuthStatus.loading => const _SessionLoadingScreen(),
            AuthStatus.error => _SessionErrorScreen(
              message: _authController.errorMessage,
              onRetry: _authController.initialize,
              onLogout: _authController.logout,
            ),
            AuthStatus.unauthenticated => LoginScreen(
              authController: _authController,
            ),
            AuthStatus.authenticated => _AppNavigationShell(
              key: ValueKey(_authController.user?.id),
              chatRepository:
                  widget.chatRepository ?? ChatRepository(sharedApiClient),
              onLogout: _authController.logout,
              preferencesController: _preferencesController,
              repository: widget.repository ?? defaultDashboardRepository,
              modulesRepository:
                  widget.modulesRepository ?? defaultModulesRepository,
              aiInsightsRepository:
                  widget.aiInsightsRepository ?? defaultAiInsightsRepository,
              statisticsRepository:
                  widget.statisticsRepository ?? defaultStatisticsRepository,
              recommendationsRepository:
                  widget.recommendationsRepository ??
                  defaultRecommendationsRepository,
              moduleDetailsRepository:
                  widget.moduleDetailsRepository ??
                  defaultModuleDetailsRepository,
              studySessionsRepository:
                  widget.studySessionsRepository ??
                  defaultStudySessionsRepository,
              settingsRepository:
                  widget.settingsRepository ?? defaultSettingsRepository,
            ),
          },
        );
      },
    );
  }
}

class _AppNavigationShell extends StatefulWidget {
  const _AppNavigationShell({
    super.key,
    required this.chatRepository,
    required this.onLogout,
    required this.preferencesController,
    required this.repository,
    required this.modulesRepository,
    required this.aiInsightsRepository,
    required this.statisticsRepository,
    required this.recommendationsRepository,
    required this.moduleDetailsRepository,
    required this.studySessionsRepository,
    required this.settingsRepository,
  });

  final VoidCallback onLogout;
  final ChatRepository chatRepository;
  final AppPreferencesController preferencesController;

  final DashboardRepository repository;
  final ModulesRepository modulesRepository;
  final AiInsightsRepository aiInsightsRepository;
  final StatisticsRepository statisticsRepository;
  final RecommendationsRepository recommendationsRepository;
  final ModuleDetailsRepository moduleDetailsRepository;
  final StudySessionsRepository studySessionsRepository;
  final SettingsRepository settingsRepository;

  @override
  State<_AppNavigationShell> createState() => _AppNavigationShellState();
}

class _AppNavigationShellState extends State<_AppNavigationShell> {
  int _selectedIndex = 0;
  int _modulesRefreshToken = 0;
  int _statisticsRefreshToken = 0;
  String? _assistantConversation;
  ModalRoute<dynamic>? _assistantRoute;
  bool _assistantOpening = false;
  late final DashboardController _dashboardController;
  late final StudySessionsController _studySessionsController;
  late final SettingsController _settingsController;

  @override
  void initState() {
    super.initState();
    _dashboardController = DashboardController(repository: widget.repository);
    _studySessionsController = StudySessionsController(
      repository: widget.studySessionsRepository,
      modulesRepository: widget.modulesRepository,
    );
    _settingsController = SettingsController(
      repository: widget.settingsRepository,
      onPreferencesSaved: widget.preferencesController.applySavedPreferences,
    );
    _dashboardController.loadDashboard();
    _settingsController.load();
  }

  @override
  void dispose() {
    _dashboardController.dispose();
    _studySessionsController.dispose();
    _settingsController.dispose();
    final route = _assistantRoute;
    final navigator = route?.navigator;
    if (route != null && navigator != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (navigator.mounted && route.isActive) navigator.removeRoute(route);
      });
    }
    super.dispose();
  }

  void _selectDestination(int index) {
    if (index != _selectedIndex) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.clearSnackBars();
      messenger.removeCurrentSnackBar();
    }
    if (index == 0 && _selectedIndex != 0) {
      _dashboardController.refreshDashboard();
    }
    if (index == 1 && _selectedIndex != 1) {
      _modulesRefreshToken++;
    }
    if (index == 2) {
      _studySessionsController.load();
    }
    if (index == 3 && _selectedIndex != 3) {
      _statisticsRefreshToken++;
    }
    setState(() => _selectedIndex = index);
  }

  Future<void> _openAssistant([String? draft]) async {
    if (_assistantOpening) return;
    _assistantOpening = true;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        constraints: const BoxConstraints(maxWidth: 740),
        sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        builder: (context) {
          _assistantRoute = ModalRoute.of(context);
          return AssistantChatSheet(
            repository: widget.chatRepository,
            initialConversation: _assistantConversation,
            draft: draft,
            onConversationChanged: (id) {
              if (mounted) _assistantConversation = id;
            },
          );
        },
      );
    } finally {
      _assistantOpening = false;
      _assistantRoute = null;
    }
  }

  void _openRecommendations() {
    final width = context.size?.width ?? MediaQuery.sizeOf(context).width;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => RecommendationsScreen(
          repository: widget.recommendationsRepository,
          modulesRepository: widget.modulesRepository,
          moduleDetailsRepository: widget.moduleDetailsRepository,
          currentNavIndex: _selectedIndex,
          showBottomNavigationBar: width < workspaceRailBreakpoint,
          onNavIndexChanged: (index) {
            Navigator.of(context).pop();
            _selectDestination(index);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final assistant = Material(
      elevation: 3,
      shadowColor: colors.primary.withValues(alpha: .35),
      color: colors.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: IconButton(
        key: const ValueKey('assistant-chat-launcher'),
        tooltip: AssistantChatSheet.label(context),
        color: colors.onPrimary,
        padding: const EdgeInsets.all(14),
        onPressed: _openAssistant,
        icon: const Icon(Icons.auto_awesome),
      ),
    );
    final page = MotionIndexedStack(
      index: _selectedIndex,
      children: [
        ListenableBuilder(
          listenable: _settingsController,
          builder: (context, _) => DashboardScreen(
            controller: _dashboardController,
            repository: widget.repository,
            showBottomNavigationBar: false,
            onNavIndexChanged: _selectDestination,
            studentName: _settingsController.profile?.fullName,
          ),
        ),
        ModulesScreen(
          repository: widget.modulesRepository,
          moduleDetailsRepository: widget.moduleDetailsRepository,
          showBottomNavigationBar: false,
          refreshToken: _modulesRefreshToken,
        ),
        StudySessionsScreen(
          controller: _studySessionsController,
          notificationsEnabled:
              widget.preferencesController.preferences?.notificationsEnabled ??
              true,
        ),
        StatisticsScreen(
          repository: widget.statisticsRepository,
          refreshToken: _statisticsRefreshToken,
        ),
        AiHome(
          onChat: _openAssistant,
          onRecommendations: _openRecommendations,
          onInsights: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AiInsightsScreen(
                repository: widget.aiInsightsRepository,
                modulesRepository: widget.modulesRepository,
                recommendationsRepository: widget.recommendationsRepository,
                onOpenRecommendations: _openRecommendations,
              ),
            ),
          ),
        ),
        SettingsScreen(
          controller: _settingsController,
          displayPreferences: widget.preferencesController,
          onLogout: widget.onLogout,
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final showRail = width >= workspaceRailBreakpoint;
        return Scaffold(
          body: Row(
            children: [
              SizedBox(
                width: showRail
                    ? (width >= workspaceExpandedRailBreakpoint ? 220 : 78)
                    : 0,
                child: showRail
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          border: BorderDirectional(
                            end: BorderSide(color: colors.outlineVariant),
                          ),
                        ),
                        child: WorkspaceNavigationRail(
                          currentIndex: _selectedIndex,
                          onDestinationSelected: _selectDestination,
                          extended: width >= workspaceExpandedRailBreakpoint,
                          assistant: assistant,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              Expanded(child: page),
            ],
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
          floatingActionButton: showRail || _selectedIndex == 4
              ? null
              : assistant,
          bottomNavigationBar: showRail
              ? null
              : AppBottomNav(
                  currentIndex: _selectedIndex,
                  onDestinationSelected: _selectDestination,
                ),
        );
      },
    );
  }
}

class _SessionLoadingScreen extends StatelessWidget {
  const _SessionLoadingScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AppLoadingSkeleton(label: context.l10n.commonLoading),
    ),
  );
}

class _SessionErrorScreen extends StatelessWidget {
  const _SessionErrorScreen({
    required this.message,
    required this.onRetry,
    required this.onLogout,
  });

  final String? message;
  final Future<void> Function() onRetry;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message ?? l10n.authSessionVerifyError,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
              const SizedBox(height: 8),
              TextButton(
                onPressed: onLogout,
                child: Text(l10n.authSignInButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
