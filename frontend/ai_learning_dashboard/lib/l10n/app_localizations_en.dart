// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'AI Learning Dashboard';

  @override
  String get navHome => 'Home';

  @override
  String get navModules => 'Modules';

  @override
  String get navSessions => 'Sessions';

  @override
  String get navStatistics => 'Statistics';

  @override
  String get navAi => 'AI';

  @override
  String get navProfile => 'Profile';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonClose => 'Close';

  @override
  String get commonAll => 'All';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get commonUnexpectedError => 'An unexpected error occurred.';

  @override
  String get commonLogout => 'Log out';

  @override
  String get authLoginTitle => 'Sign In';

  @override
  String get authLoginSubtitle => 'Access your learning dashboard.';

  @override
  String get authRegisterTitle => 'Create Account';

  @override
  String get authFullNameLabel => 'Full Name';

  @override
  String get authEmailLabel => 'Gmail Address';

  @override
  String get authLoginEmailLabel => 'Email Address';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authPasswordMinLabel => 'Password (12 chars min.)';

  @override
  String get authSignInButton => 'Sign in';

  @override
  String get authSignUpButton => 'Sign up';

  @override
  String get authNoAccountButton => 'Create an account';

  @override
  String get authAccountCreated =>
      'Account created successfully. Sign in to continue.';

  @override
  String get authSessionVerifyError => 'Unable to verify session.';

  @override
  String get authFullNameRequired => 'Please enter your full name.';

  @override
  String get authEmailInvalid => 'Please enter a valid email address.';

  @override
  String get authPasswordRequired => 'Please enter your password.';

  @override
  String get authPasswordTooShort => 'Password must be at least 12 characters.';

  @override
  String get authPasswordTooLong => 'Password must not exceed 128 characters.';

  @override
  String get dashboardTitle => 'Dashboard';

  @override
  String get dashboardGreeting => 'Academic tracking';

  @override
  String get dashboardOverallAverage => 'Overall average';

  @override
  String get dashboardModulesCount => 'Modules';

  @override
  String get dashboardAssessmentsCount => 'Assessments';

  @override
  String get dashboardStudyTime => 'Study time';

  @override
  String get dashboardRecentAssessments => 'Recent assessments';

  @override
  String get dashboardModulesOverview => 'Modules overview';

  @override
  String get dashboardAddAssessment => 'New assessment';

  @override
  String get dashboardAssessmentAdded => 'Assessment added to dashboard.';

  @override
  String get dashboardNoModulesFirst =>
      'Add a module first from the Modules tab.';

  @override
  String get dashboardEmptyTitle => 'No data yet';

  @override
  String get dashboardEmptySubtitle =>
      'Add a module and a first assessment to start tracking your progress.';

  @override
  String get modulesTitle => 'My Modules';

  @override
  String get modulesSearchHint => 'Module name or code';

  @override
  String get modulesAdd => 'Add module';

  @override
  String get modulesEdit => 'Edit module';

  @override
  String get modulesDeleteConfirmTitle => 'Delete this module?';

  @override
  String modulesDeleteConfirmBody(String name) {
    return 'Module \"$name\" and its related data will be deleted.';
  }

  @override
  String get modulesEmptyTitle => 'No modules yet';

  @override
  String get modulesEmptySubtitle =>
      'Create your first module to organize your assessments and study sessions.';

  @override
  String get modulesDetails => 'View details';

  @override
  String get modulesOptions => 'Module options';

  @override
  String get modulesCurrentAverage => 'Current average';

  @override
  String modulesAssessmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count assessments',
      one: '1 assessment',
      zero: '0 assessments',
    );
    return '$_temp0';
  }

  @override
  String modulesEvolution(String delta) {
    return 'Trend: $delta';
  }

  @override
  String modulesTarget(String score) {
    return 'Target $score/20';
  }

  @override
  String modulesCoeff(String coeff) {
    return 'Coeff. $coeff';
  }

  @override
  String get sessionsTitle => 'Study Sessions';

  @override
  String get sessionsAdd => 'New session';

  @override
  String get sessionsEdit => 'Edit session';

  @override
  String get sessionsAdded => 'Session added.';

  @override
  String get sessionsUpdated => 'Session updated.';

  @override
  String get sessionsDeleted => 'Session deleted.';

  @override
  String get sessionsDeleteConfirmTitle => 'Delete this session?';

  @override
  String sessionsDeleteConfirmBody(String title) {
    return '\"$title\" will be deleted.';
  }

  @override
  String get sessionsNeedModuleFirst =>
      'Add a module first before creating a session.';

  @override
  String get sessionsEmptyTitle => 'No study sessions yet';

  @override
  String get sessionsEmptySubtitle =>
      'Log your study sessions to track your revision time.';

  @override
  String get statisticsTitle => 'My Statistics';

  @override
  String get statisticsPeriod7d => '7 days';

  @override
  String get statisticsPeriod30d => '30 days';

  @override
  String get statisticsPeriod3m => '3 months';

  @override
  String get statisticsPeriodAll => 'All';

  @override
  String get statisticsNoResponse => 'No response received from server.';

  @override
  String get statisticsEmpty => 'No statistics available for this period.';

  @override
  String get recommendationsTitle => 'Pedagogical Recommendations';

  @override
  String get recommendationsPriorityHigh => 'High priority';

  @override
  String get recommendationsPriorityMedium => 'Medium priority';

  @override
  String get recommendationsPriorityLow => 'Low priority';

  @override
  String get recommendationsPriorityInfo => 'Information';

  @override
  String get recommendationsEmpty => 'No recommendations yet.';

  @override
  String get aiTitle => 'Artificial Intelligence';

  @override
  String get aiTrainButton => 'Train';

  @override
  String get aiTrainingInProgress => 'Training…';

  @override
  String get aiRecommendationsTooltip => 'Recommendations';

  @override
  String get aiNoResponse => 'No AI response received.';

  @override
  String get settingsTitle => 'Profile & Settings';

  @override
  String get settingsProfileSection => 'Student Profile';

  @override
  String get settingsPreferencesSection => 'Preferences';

  @override
  String get settingsLoadingProfile => 'Loading profile...';

  @override
  String get settingsLoadingPreferences => 'Loading preferences...';

  @override
  String get settingsNoProfileTitle => 'No student profile';

  @override
  String get settingsNoProfileDesc =>
      'Create your profile to save your personal information.';

  @override
  String get settingsCreateProfile => 'Create profile';

  @override
  String get settingsEditProfile => 'Edit profile';

  @override
  String get settingsProfileSaved => 'Profile saved.';

  @override
  String get settingsPreferencesSaved => 'Preferences saved.';

  @override
  String get settingsNoPreferencesWithoutProfile =>
      'Preferences are unavailable without a loaded profile.';

  @override
  String get settingsNoPreferencesTitle => 'No preferences configured';

  @override
  String get settingsNoPreferencesDesc =>
      'Configure theme, language, and notifications for your workspace.';

  @override
  String get settingsConfigurePreferences => 'Configure preferences';

  @override
  String get settingsEditPreferences => 'Edit preferences';

  @override
  String get settingsThemeLabel => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsLanguageLabel => 'Language';

  @override
  String get settingsLanguageFr => 'French';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageAr => 'Arabic';

  @override
  String get settingsNotificationsLabel => 'Notifications';

  @override
  String get settingsNotificationsEnabled => 'Enabled';

  @override
  String get settingsNotificationsDisabled => 'Disabled';

  @override
  String get chartDefaultTitle => 'Grade Evolution';

  @override
  String get chartDefaultSubtitle => 'Recent progress out of 20';

  @override
  String get chartEmptyMessage => 'No grades available to display the chart.';

  @override
  String chartTargetLabel(String score) {
    return 'Target $score';
  }

  @override
  String get commonRefresh => 'Refresh';

  @override
  String get commonLoadError => 'Loading error';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonSaving => 'Saving...';

  @override
  String get commonModuleLabel => 'Module';

  @override
  String get commonAssessmentsLabel => 'Assessments';

  @override
  String get commonSessionsLabel => 'Sessions';

  @override
  String get commonAllModules => 'All modules';

  @override
  String get commonFilterByModule => 'Filter by module';

  @override
  String get commonDate => 'Date';

  @override
  String get commonYes => 'Yes';

  @override
  String get commonNo => 'No';

  @override
  String get commonUnavailable => 'Unavailable';

  @override
  String commonModuleWithId(int id) {
    return 'Module $id';
  }

  @override
  String commonNavigationReady(String label) {
    return 'Navigation to “$label” is ready for the other screens.';
  }

  @override
  String get dashboardSubtitle => 'Track your results and progress';

  @override
  String get dashboardWeightedAverage => 'Weighted average';

  @override
  String get dashboardAverageFromCoefficients =>
      'Average calculated from module coefficients.';

  @override
  String get dashboardAddAssessmentForAverage =>
      'Add an assessment to calculate the average.';

  @override
  String get dashboardModulesCountTitle => 'Number of modules';

  @override
  String get dashboardModulesCountSubtitle => 'Registered modules';

  @override
  String get dashboardAssessmentsCountTitle => 'Number of assessments';

  @override
  String get dashboardAssessmentsCountSubtitle => 'Recorded grades';

  @override
  String get dashboardTotalStudyTime => 'Total study time';

  @override
  String dashboardTotalMinutes(int minutes) {
    return '$minutes minutes in total';
  }

  @override
  String get dashboardNoModuleYet => 'No module registered yet.';

  @override
  String get dashboardNoAssessmentYet => 'No assessment recorded yet.';

  @override
  String get dashboardLoading => 'Loading dashboard...';

  @override
  String get dashboardEmptyStateTitle => 'No module or result available';

  @override
  String get dashboardEmptyStateBody =>
      'Add a module, then record an assessment to display your statistics and progress.';

  @override
  String get dashboardModulesAverageSubtitle =>
      'Results calculated by the backend';

  @override
  String get dashboardLatestAssessments => 'Latest assessments';

  @override
  String get dashboardLatestAssessmentsSubtitle => 'Recently recorded grades';

  @override
  String get dashboardLoadError => 'Unable to load the dashboard.';

  @override
  String dashboardLoadModulesError(String error) {
    return 'Unable to load modules: $error';
  }

  @override
  String get assessmentAddButton => 'Add assessment';

  @override
  String get assessmentFormSubtitle =>
      'Record a new grade to update your average.';

  @override
  String get assessmentTitleLabel => 'Assessment title';

  @override
  String get assessmentTitleRequired => 'Please enter a title.';

  @override
  String get assessmentScoreLabel => 'Grade (/ 20)';

  @override
  String get assessmentScoreRange => 'Between 0 and 20';

  @override
  String get assessmentStudyMinutesLabel => 'Study duration (minutes)';

  @override
  String get assessmentNonNegativeInteger => 'Non-negative whole number';

  @override
  String get assessmentDateLabel => 'Assessment date';

  @override
  String get assessmentSaveButton => 'Save grade';

  @override
  String get assessmentAddedMessage => 'Assessment added.';

  @override
  String get assessmentUpdatedMessage => 'Assessment updated.';

  @override
  String get assessmentDeletedMessage => 'Assessment deleted.';

  @override
  String get assessmentDeleteConfirmTitle => 'Delete this assessment?';

  @override
  String assessmentDeleteConfirmBody(String title) {
    return '“$title” will be deleted.';
  }

  @override
  String get assessmentOperationFailed => 'The assessment operation failed.';

  @override
  String get assessmentActionsTooltip => 'Assessment actions';

  @override
  String get assessmentEditTitle => 'Edit assessment';

  @override
  String get assessmentTitleShortLabel => 'Title';

  @override
  String get assessmentTitleRequiredShort => 'Enter a title.';

  @override
  String get assessmentTitleTooLong =>
      'The title cannot exceed 200 characters.';

  @override
  String get assessmentScoreOutOf20Label => 'Grade out of 20';

  @override
  String get assessmentScoreRangeFull => 'The grade must be between 0 and 20.';

  @override
  String get modulesAddedSuccess => 'Module added successfully.';

  @override
  String get modulesUpdatedSuccess => 'Module updated successfully.';

  @override
  String get modulesDeleteQuestion => 'Delete the module?';

  @override
  String modulesDeleteConfirmMessage(String name) {
    return 'Are you sure you want to delete “$name”? This action is irreversible.';
  }

  @override
  String modulesDeletedMessage(String name) {
    return 'Module “$name” deleted.';
  }

  @override
  String get modulesDeleteError => 'Unable to delete this module.';

  @override
  String get modulesLoadError => 'Unable to load your modules.';

  @override
  String modulesSubtitle(int count) {
    return 'Track your $count subjects and their coefficients.';
  }

  @override
  String get modulesClearSearch => 'Clear search';

  @override
  String modulesNoResultTitle(String query) {
    return 'No results for “$query”';
  }

  @override
  String get modulesNoResultSubtitle =>
      'Try another keyword or reset the search.';

  @override
  String get modulesLoading => 'Loading modules...';

  @override
  String get modulesEmptyDescription =>
      'Add your first module with its coefficient to start tracking your averages.';

  @override
  String get modulesEditSubtitle => 'Update this subject\'s information.';

  @override
  String get modulesCreateSubtitle => 'Enter the new module\'s information.';

  @override
  String get modulesNameLabel => 'Module name';

  @override
  String get modulesNameRequired => 'Please enter the module name.';

  @override
  String get modulesNameTooLong => 'The name cannot exceed 150 characters.';

  @override
  String get modulesCodeLabel => 'Module code';

  @override
  String get modulesCodeRequired => 'Please enter the module code.';

  @override
  String get modulesCodeTooLong => 'The code cannot exceed 50 characters.';

  @override
  String get modulesCoefficientLabel => 'Coefficient';

  @override
  String get modulesCoefficientInvalid =>
      'Please enter a coefficient greater than 0.';

  @override
  String get modulesAverageLabel => 'Average';

  @override
  String get modulesViewFullDetails => 'View module details';

  @override
  String get modulesEditThis => 'Edit this module';

  @override
  String modulesLoadDetailsError(String error) {
    return 'Error loading module: $error';
  }

  @override
  String get modulesDetailsTitle => 'Module details';

  @override
  String get moduleLoadError => 'Unable to load the module.';

  @override
  String get moduleLoadErrorTitle => 'Unable to load the module';

  @override
  String get moduleNotFound => 'Module not found.';

  @override
  String get moduleRefreshAfterOperationFailed =>
      'Operation saved, but the module could not be refreshed. Try again.';

  @override
  String get moduleDetailsEvolutionTitle => 'Grade evolution';

  @override
  String get moduleDetailsEvolutionSubtitle =>
      'Chronological progress out of 20';

  @override
  String get moduleDetailsAddAnotherForTrend =>
      'Add another assessment to see a trend.';

  @override
  String get moduleDetailsHistoryTitle => 'Assessment history';

  @override
  String get moduleDetailsHistorySubtitle =>
      'Grades and dates recorded for this module';

  @override
  String moduleDetailsCoefficient(String score) {
    return 'Coefficient $score';
  }

  @override
  String get moduleDetailsAverageTitle => 'Module average';

  @override
  String get moduleDetailsBestScore => 'Best grade';

  @override
  String get moduleDetailsLastScore => 'Last grade';

  @override
  String moduleDetailsNoTrend(String date) {
    return '$date · no trend yet';
  }

  @override
  String get moduleDetailsEmptyAssessmentsTitle =>
      'No assessments for this module';

  @override
  String get moduleDetailsEmptyAssessmentsSubtitle =>
      'Add a first grade to start tracking.';

  @override
  String get moduleDetailsEmptyHistory =>
      'History will appear after an assessment is added.';

  @override
  String get sessionsRefreshTooltip => 'Refresh sessions';

  @override
  String get sessionsLoadError => 'Unable to load sessions.';

  @override
  String get sessionsAddAction => 'Add session';

  @override
  String sessionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
      zero: '0 sessions',
    );
    return '$_temp0';
  }

  @override
  String sessionsMinutesValue(int minutes) {
    return '$minutes min';
  }

  @override
  String get sessionsTotalTimeLabel => 'Total revision time';

  @override
  String get sessionsEmptyFilteredTitle => 'No sessions for this module';

  @override
  String get sessionsEmptyAddHint =>
      'Add a session to track your revision time.';

  @override
  String get sessionsEmptyNeedModule =>
      'Add a module first to associate a session.';

  @override
  String sessionsEditTooltip(String title) {
    return 'Edit $title';
  }

  @override
  String sessionsDeleteTooltip(String title) {
    return 'Delete $title';
  }

  @override
  String get sessionsLinkedFields =>
      'The linked assessment sets the date and module.';

  @override
  String get sessionsTitleLabel => 'Title';

  @override
  String get sessionsTitleRequired => 'Enter a title.';

  @override
  String get sessionsSelectModule => 'Select a module.';

  @override
  String get sessionsDurationLabel => 'Duration (minutes)';

  @override
  String get sessionsDurationInvalid =>
      'The duration must be greater than zero.';

  @override
  String get sessionsDescriptionLabel => 'Description (optional)';

  @override
  String get sessionsOperationFailed => 'The session operation failed.';

  @override
  String get sessionsRefreshAfterOperationFailed =>
      'Operation saved, but sessions could not be refreshed. Try again.';

  @override
  String get statisticsGradesProgress => 'Grade progression';

  @override
  String get statisticsAveragesByModule => 'Averages by module';

  @override
  String get statisticsModuleComparisonSubtitle =>
      'Comparison of results out of 20';

  @override
  String get statisticsModuleIndicators => 'Indicators by module';

  @override
  String get statisticsModuleIndicatorsSubtitle =>
      'Assessments and revision sessions';

  @override
  String get statisticsPeriodLabel => 'Period';

  @override
  String get statisticsNoGrades => 'No grades for this period.';

  @override
  String get statisticsNoModuleAverage => 'No module average available.';

  @override
  String get statisticsTotalStudyTime => 'Total study time';

  @override
  String get statisticsNoModuleStats => 'No module statistics available.';

  @override
  String statisticsModuleRow(int assessments, int sessions, String duration) {
    return '$assessments assessment(s) · $sessions session(s) · $duration';
  }

  @override
  String get statisticsSingleGrade =>
      'Only one assessment: no trend can be plotted.';

  @override
  String get statisticsNoActivity =>
      'No assessment or revision session for this period.';

  @override
  String get statisticsEmptyTitle => 'No statistical data available';

  @override
  String get statisticsEmptyDescription =>
      'Indicators will appear once modules, assessments, or revision sessions are recorded.';

  @override
  String get statisticsLoadErrorTitle => 'Unable to load statistics';

  @override
  String get aiServerResultsTitle => 'Server-side model results';

  @override
  String get aiServerResultsSubtitle =>
      'No automatic training. Results and their availability are read from the FastAPI API.';

  @override
  String get aiIllustrativeDisclaimer =>
      'Illustrative results · do not interpret as a diagnosis';

  @override
  String get aiModelStatusTitle => 'Actual model status';

  @override
  String get aiTrainedAvailable => 'Trained and available';

  @override
  String get aiModelNotTrained => 'Model not trained';

  @override
  String get aiTrainingSamples => 'Training samples';

  @override
  String get aiLastTraining => 'Last training';

  @override
  String get aiMethodology => 'Methodology';

  @override
  String get aiDecisionTreeSubtitle => 'Priority classification by module';

  @override
  String get aiModelLabel => 'Model';

  @override
  String get aiSamplesUsed => 'Samples used';

  @override
  String get aiLabelSource => 'Label source';

  @override
  String get aiModelUnavailable => 'Model unavailable';

  @override
  String get aiInsufficientData => 'Insufficient data';

  @override
  String get aiFeatureImportances => 'Importances returned by the model';

  @override
  String get aiRegressionSubtitle => 'Indicative estimate of the next grade';

  @override
  String get aiPredictForModule => 'Predict for a real module';

  @override
  String get aiSelectModuleHint => 'Select a module';

  @override
  String get aiInsightsResponsesTitle =>
      'Responses included in GET /ai/insights';

  @override
  String get aiNoPrediction => 'No prediction returned';

  @override
  String get aiNoPredictionMessage =>
      'The backend response contains no prediction per module.';

  @override
  String get aiKmeansSubtitle =>
      'Clusters and profiles returned by the backend';

  @override
  String get aiClusterCount => 'Number of clusters returned';

  @override
  String get aiClusterAssignments => 'Returned assignments';

  @override
  String get aiClusterProfiles => 'Returned cluster profiles';

  @override
  String aiClusterLabel(int id) {
    return 'Cluster $id';
  }

  @override
  String aiClusterAssignment(String name, int cluster) {
    return '$name · cluster $cluster';
  }

  @override
  String get aiProfileAverage => 'Profile average';

  @override
  String get aiTrend => 'Trend';

  @override
  String get aiAssessmentCount => 'Number of assessments';

  @override
  String get aiScoreStd => 'Grade standard deviation';

  @override
  String get aiTrainingResponseTitle => 'Manual training response';

  @override
  String get aiTrainedThisRun => 'Trained during this request';

  @override
  String get aiNoNewTraining => 'No new training';

  @override
  String get aiAvailableAfterRequest => 'Available after this request';

  @override
  String get aiLimitationsTitle => 'Limitations reported by the API';

  @override
  String get aiMetricOuladMae => 'Average error on OULAD';

  @override
  String get aiMetricOuladBaselineMae => 'Last grade on OULAD (baseline)';

  @override
  String get aiMetricMae => 'Average error';

  @override
  String get aiMetricRmse => 'Error that weights large misses more';

  @override
  String get aiMetricOuladBalanced => 'Balanced score on OULAD';

  @override
  String get aiMetricOuladPrecision => 'Correct alerts on OULAD';

  @override
  String get aiMetricOuladRecall => 'Fail outcomes detected on OULAD';

  @override
  String get aiMetricBaselineBalanced => 'Baseline rule: balanced score';

  @override
  String get aiMetricBaselinePrecision => 'Baseline rule: correct alerts';

  @override
  String get aiMetricBaselineRecall => 'Baseline rule: fail outcomes detected';

  @override
  String get aiMetricRuleAgreement => 'Training agreement with the rules';

  @override
  String get aiMetricAccuracy => 'Correct outcomes';

  @override
  String get aiMetricSilhouette => 'Separation between groups';

  @override
  String get aiMetricInertia => 'Spread within groups';

  @override
  String aiMetricPointsOutOf20(String value) {
    return '$value points out of 20';
  }

  @override
  String get aiOuladExternalLimit =>
      'Evaluated on OULAD; not validated at ENIAD.';

  @override
  String get aiOuladRegressionNotice =>
      'Estimate based on the module’s grades. Evaluated on OULAD; not validated at ENIAD.';

  @override
  String get aiOuladTreeSubtitle => 'Experimental study suggestion';

  @override
  String get aiOuladTreeExplanation =>
      'This signal uses the average of the first two grades. It does not determine whether you will pass or fail.';

  @override
  String get aiOuladTreeNeedGrades =>
      'Add two grades in the same module to see the study suggestion.';

  @override
  String get aiOuladReviewSuggested => 'Review suggested';

  @override
  String get aiOuladNoSignal => 'No signal';

  @override
  String get aiOuladReviewHint => 'Review may help. This is not a verdict.';

  @override
  String get aiOuladNoSignalHint => 'No signal does not guarantee a pass.';

  @override
  String get aiOuladFalseAlerts =>
      'On OULAD, more than half of the alerts were false.';

  @override
  String get aiMetricsUnavailable => 'Metrics unavailable.';

  @override
  String aiModulesLoadError(String message) {
    return 'Unable to load the module list: $message';
  }

  @override
  String aiModuleId(int id) {
    return 'Module ID $id';
  }

  @override
  String get aiLoadErrorTitle => 'Unable to load AI results';

  @override
  String get recommendationsRulesBadge =>
      'Illustrative result · Advice based on educational rules';

  @override
  String get recommendationsExplanation =>
      'Priorities, reasons, and actions come from simple pedagogical rules (average below 12/20, downward trend). They are not a diagnosis of the student\'s abilities.';

  @override
  String recommendationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recommendations',
      one: '1 recommendation',
      zero: '0 recommendations',
    );
    return '$_temp0';
  }

  @override
  String get recommendationsPriorityHighShort => 'High';

  @override
  String get recommendationsPriorityMediumShort => 'Medium';

  @override
  String get recommendationsPriorityLowShort => 'Low';

  @override
  String get recommendationsPriorityInfoShort => 'Info';

  @override
  String recommendationsAverageMetric(String score) {
    return 'Average $score / 20';
  }

  @override
  String recommendationsTrendMetric(String delta) {
    return 'Trend $delta';
  }

  @override
  String get recommendationsActionTitle => 'Action proposed by the service';

  @override
  String recommendationsGeneratedAt(String date) {
    return 'Generated on $date';
  }

  @override
  String get recommendationsViewModule => 'View module';

  @override
  String get recommendationsReasonsTitle => 'Reasons provided by the service';

  @override
  String get recommendationsCategoryPerformance => 'Performance';

  @override
  String get recommendationsCategoryDecline => 'Decline';

  @override
  String get recommendationsCategoryProgress => 'Progress';

  @override
  String get recommendationsCategoryInsufficientData => 'Insufficient data';

  @override
  String get recommendationsEmptySelectionTitle =>
      'No recommendation for this selection';

  @override
  String get recommendationsEmptySelectionBody =>
      'The service returned no recommendation for the selected data.';

  @override
  String get recommendationsLoadErrorTitle => 'Unable to load recommendations';

  @override
  String get dateRangeChoose => 'Choose dates';

  @override
  String get dateRangeClear => 'Clear date range';

  @override
  String dateRangeLabel(String start, String end) {
    return '$start to $end';
  }

  @override
  String get dashboardRecentSessions => 'Recent study sessions';

  @override
  String get dashboardRecentSessionsSubtitle =>
      'The five latest sessions by date';

  @override
  String dashboardSessionMetadata(String module, String date) {
    return '$module · $date';
  }

  @override
  String modulesDeleteImpact(int assessments, int sessions) {
    return 'Assessments to delete: $assessments. Study sessions to delete: $sessions.';
  }

  @override
  String get modulesDeleteImpactUnavailable =>
      'The assessment and study session counts are unavailable.';

  @override
  String get commonRequestFailed => 'The request failed. Try again.';

  @override
  String get recommendationTitlePerformance => 'Strengthen your understanding';

  @override
  String get recommendationTitleDecline => 'Declining grades';

  @override
  String get recommendationTitleProgress => 'Keep up the progress';

  @override
  String get recommendationTitleNoGrades => 'Not enough data';

  @override
  String get recommendationTitleOneGrade => 'More results needed';

  @override
  String get recommendationActionPerformance =>
      'Identify difficult topics and schedule focused study before your next assessment.';

  @override
  String get recommendationActionDecline =>
      'Review the topics from your latest assessments and plan a focused study session.';

  @override
  String get recommendationActionProgress =>
      'Keep your study routine and continue reinforcing your understanding.';

  @override
  String get recommendationActionNoGrades =>
      'Add your first assessment to calculate an average.';

  @override
  String get recommendationActionOneGrade =>
      'Add more assessments to track your progress.';

  @override
  String get recommendationReasonNoGrades =>
      'There are no assessments in this period.';

  @override
  String get recommendationReasonOneGrade =>
      'There is only one assessment in this period.';

  @override
  String recommendationReasonBelowTwelve(String score) {
    return 'The average of $score/20 is below 12/20.';
  }

  @override
  String recommendationReasonDecline(String points) {
    return 'The latest grade fell by $points points.';
  }

  @override
  String recommendationReasonProgress(String score) {
    return 'The average is $score/20 and the trend is stable or improving.';
  }

  @override
  String get settingsProfileEmail => 'Email';

  @override
  String get settingsStudentCode => 'Student ID';

  @override
  String get settingsProgram => 'Program';

  @override
  String get settingsAcademicYear => 'Academic year';

  @override
  String get settingsEmailInput => 'Email address';

  @override
  String get settingsStudentCodeInput => 'Student ID (optional)';

  @override
  String get settingsProgramInput => 'Program (optional)';

  @override
  String get settingsAcademicYearInput => 'Academic year (optional)';

  @override
  String get settingsChooseAvatar => 'Choose an image';

  @override
  String get settingsAvatarHint => 'PNG or JPEG, up to 5 MB.';

  @override
  String get settingsAvatarTooLarge => 'The image must be 5 MB or smaller.';

  @override
  String get settingsAvatarInvalid => 'Choose a PNG or JPEG file.';

  @override
  String get settingsAvatarPickError => 'Could not select that image.';

  @override
  String get settingsRequiredField => 'This field is required.';

  @override
  String get settingsFieldTooLong => 'Up to 255 characters.';

  @override
  String get settingsEmailInvalid => 'Enter a valid email address.';

  @override
  String get csvExport => 'Export as CSV';

  @override
  String get csvGrades => 'Export grades';

  @override
  String get csvStatistics => 'Export statistics';

  @override
  String get csvAverage => 'Average out of 20';

  @override
  String get csvStudyMinutes => 'Study time (minutes)';

  @override
  String get csvSaved => 'CSV file saved.';

  @override
  String get csvError => 'Could not save the CSV file.';

  @override
  String get statisticsSelectSeries => 'Select a module to show its grades.';

  @override
  String get offlineSnapshot =>
      'Offline · Read only. The server is required to save changes.';

  @override
  String get offlineLastSync => 'Last partial refresh';

  @override
  String get offlineUnknownSync => 'Last sync time unknown';

  @override
  String get offlineLogin =>
      'Unable to sign in. The server must be reachable to verify your credentials. Try again when connected.';

  @override
  String get weakModuleReason => 'Needs review · Average below 12/20';

  @override
  String get noPriorityTitle => 'No priority advice';

  @override
  String get noPriorityBody =>
      'Grades in this selection are stable or improving. No review threshold was reached.';

  @override
  String get remindersTitle => 'Study reminders';

  @override
  String get remindersNotification =>
      'Your study session is scheduled for now.';

  @override
  String get remindersAdd => 'Schedule a reminder';

  @override
  String get remindersCancel => 'Cancel reminder';

  @override
  String get remindersEmpty => 'No scheduled reminders.';

  @override
  String get remindersPermission =>
      'Allow app notifications in your device settings.';

  @override
  String get remindersDisabled =>
      'Turn on notifications in preferences to schedule a reminder.';

  @override
  String get remindersFutureDate => 'Choose a future date and time.';

  @override
  String get remindersError => 'Could not update reminders.';

  @override
  String dateRangeReminder(String date, String time) {
    return '$date at $time';
  }

  @override
  String get settingsProfileIntro =>
      'This page shows your saved profile and preferences.';

  @override
  String get settingsSaveProfileError => 'Could not save the profile.';

  @override
  String get settingsSavePreferencesError => 'Could not save preferences.';

  @override
  String get statisticsExport => 'Export data';

  @override
  String get statisticsPdfExport => 'Export grades and statistics as PDF';

  @override
  String get statisticsPdfSaved => 'PDF report saved.';

  @override
  String get statisticsPdfError => 'Could not save the PDF.';

  @override
  String get statisticsPdfGrades => 'Grades';

  @override
  String get statisticsCompareSelect => 'Select the modules to compare.';

  @override
  String get studentInsightsTitle => 'My smart insights';

  @override
  String get studentInsightsPriorities => 'My revision priorities';

  @override
  String get studentInsightsPerformance => 'My next results';

  @override
  String get studentInsightsProfile => 'My learning profile';

  @override
  String get studentInsightsAdvice => 'My personalised advice';

  @override
  String get studentInsightsLoadError =>
      'Your insights couldn’t be loaded right now.';

  @override
  String get studentInsightsNoModules => 'Add a module to get started.';

  @override
  String get studentInsightsNoGrades => 'No grades recorded yet.';

  @override
  String get studentInsightsNeedMoreGrades =>
      'At least two grades in a module are needed for an insight.';

  @override
  String get studentInsightsPriorityNote =>
      'Use this to plan revision, not to predict failure.';

  @override
  String get studentInsightsPriorityHigh => 'High priority';

  @override
  String get studentInsightsPriorityMedium => 'Medium priority';

  @override
  String get studentInsightsPriorityLow => 'Low priority';

  @override
  String studentInsightsCurrentAverage(String value) {
    return 'Current average: $value';
  }

  @override
  String get studentInsightsHighExplanation =>
      'Consider putting this module first in your revision plan.';

  @override
  String get studentInsightsMediumExplanation =>
      'Set aside a revision session for this module.';

  @override
  String get studentInsightsLowExplanation =>
      'You can review this module after your higher priorities.';

  @override
  String get studentInsightsHighAdvice =>
      'Revisit the topics you find hardest and redo a worked exercise.';

  @override
  String get studentInsightsMediumAdvice =>
      'Plan a short review and check your understanding with a few exercises.';

  @override
  String get studentInsightsLowAdvice =>
      'Keep what you’ve learned fresh with regular review.';

  @override
  String get studentInsightsNextGrade => 'Estimated next grade';

  @override
  String get studentInsightsEstimate => 'An estimate, not a confirmed grade.';

  @override
  String get studentInsightsPredictionError =>
      'The estimate for this module couldn’t be loaded.';

  @override
  String get studentInsightsPredictionUnavailable =>
      'No estimate is available for this module yet.';

  @override
  String get studentInsightsRecentGrades => 'Recent grades, oldest to newest';

  @override
  String get studentInsightsTrendStable => 'Your latest grade is unchanged.';

  @override
  String studentInsightsTrendUp(String value) {
    return 'Latest grade change: +$value out of 20.';
  }

  @override
  String studentInsightsTrendDown(String value) {
    return 'Latest grade change: −$value out of 20.';
  }

  @override
  String get studentInsightsSimilarModules =>
      'Your results and study patterns are too similar to form distinct groups.';

  @override
  String get studentInsightsNeedMoreModules =>
      'Record grades in several modules to compare their profiles.';

  @override
  String get studentInsightsProfileNote =>
      'Groups bring together modules with similar patterns. They don’t assess your abilities.';

  @override
  String get studentInsightsNoSessions =>
      'No study sessions recorded for these modules.';

  @override
  String get studentInsightsGroupReview => 'Results to improve';

  @override
  String get studentInsightsGroupSolid => 'Strong results';

  @override
  String get studentInsightsGroupConsolidate => 'Results to build on';

  @override
  String studentInsightsGroupAverage(String value) {
    return 'Module average: $value';
  }

  @override
  String get studentInsightsGroupLowerStudy =>
      'Less recorded study time per assessment than in the other groups.';

  @override
  String get studentInsightsGroupHigherStudy =>
      'More recorded study time per assessment than in the other groups.';

  @override
  String get studentInsightsGroupNoStudy =>
      'No study sessions recorded in this group.';

  @override
  String get studentInsightsGroupIntermediateStudy =>
      'Study time per assessment is in between the other groups.';

  @override
  String get studentInsightsGroupComparableStudy =>
      'Recorded study time per assessment is similar to the other groups.';

  @override
  String get studentInsightsGroupLowerLabel => 'Less study per assessment';

  @override
  String get studentInsightsGroupHigherLabel => 'More study per assessment';

  @override
  String get studentInsightsGroupNoStudyLabel => 'No logged sessions';

  @override
  String get studentInsightsAdviceError =>
      'Your advice couldn’t be loaded right now.';

  @override
  String get studentInsightsNoAdvice => 'No personalised advice to show yet.';

  @override
  String get revisionTitle => 'Study space';

  @override
  String get revisionDesc => 'Study plan, Pomodoro, PDF quizzes and coaching';

  @override
  String get revisionCancel => 'Cancel';

  @override
  String get revisionDelete => 'Delete';

  @override
  String get revisionRelated => 'Related scores will also be deleted.';

  @override
  String get revisionFinal => 'This cannot be undone.';

  @override
  String get revisionExam => 'Exam';

  @override
  String get revisionEnd => 'End';

  @override
  String get revisionStart => 'Start';

  @override
  String get revisionEdit => 'Edit';

  @override
  String get revisionNewExam => 'New exam';

  @override
  String get revisionNewTerm => 'New semester';

  @override
  String get revisionExamTitle => 'Exam title';

  @override
  String get revisionTermName => 'Semester name';

  @override
  String get revisionSave => 'Save';

  @override
  String get revisionAdd => 'Add';

  @override
  String get revisionAddTerm => 'Add semester';

  @override
  String get revisionNeedModule =>
      'Create a module in Modules before adding exams.';

  @override
  String get revisionAddExam => 'Add exam';

  @override
  String get revisionFree => 'Free Pomodoro';

  @override
  String get revisionResumeSession => 'Return to my session';

  @override
  String revisionBegin(int minutes) {
    return 'Start · $minutes min';
  }

  @override
  String get revisionWeek => 'Next seven days';

  @override
  String get revisionCriteria =>
      'Priorities reflect deadlines, module weights, grades, mistakes and time studied.';

  @override
  String get revisionGoal => 'Daily goal reached. Take a break.';

  @override
  String get revisionNoPlan =>
      'Add an upcoming exam in Agenda to get a study plan.';

  @override
  String get revisionGemini => 'Generate with Gemini';

  @override
  String get revisionConsent =>
      'Send excerpts from the PDF you select to Gemini for questions and explanations? Only use non-confidential material you may share.';

  @override
  String get revisionContinue => 'Continue';

  @override
  String get revisionLimit => 'Maximum PDF size is 5 MB.';

  @override
  String get revisionExercises => 'Course exercises';

  @override
  String get revisionPdfInfo =>
      'Text PDF · Up to 5 MB and 100 pages. Exercises and solutions are stored on the server. Standard imports stay local.';

  @override
  String get revisionFirst => 'Add a module first.';

  @override
  String get revisionImport => 'Import PDF';

  @override
  String get revisionDisabled => 'AI generation is disabled on the server.';

  @override
  String get revisionQuiz => 'Quiz';

  @override
  String get revisionFlash => 'Flashcards';

  @override
  String get revisionMock => 'Mock exam';

  @override
  String get revisionAdvice => 'Personal coaching';

  @override
  String get revisionSend =>
      'Send study time, attempt count, accuracy, lowest average and days until the exam to Gemini? No names or PDF content are sent.';

  @override
  String get revisionAsk => 'Ask';

  @override
  String get revisionSummary => 'Last 7 days';

  @override
  String get revisionNextAction => 'Next step';

  @override
  String get revisionNeedData =>
      'Add grades or an exam to see what to prioritize.';

  @override
  String get revisionMistakes =>
      'Review mistakes with flashcards before trying again.';

  @override
  String get revisionCoachAi => 'AI advice · Gemini';

  @override
  String get revisionResults => 'Recent results';

  @override
  String get revisionNoResults =>
      'Your quizzes and mock exams will appear here.';

  @override
  String get revisionAgenda => 'Agenda';

  @override
  String get revisionPlanning => 'Plan';

  @override
  String get revisionPdf => 'PDF courses';

  @override
  String get revisionCoach => 'Coach';

  @override
  String revisionBreak(int minutes) {
    return 'Break · $minutes min';
  }

  @override
  String revisionFocus(int minutes) {
    return 'Focus · $minutes min';
  }

  @override
  String get revisionBreakEnd => 'Break complete';

  @override
  String get revisionFocusEnd => 'Session complete';

  @override
  String get revisionPause => 'Pause';

  @override
  String get revisionResume => 'Resume';

  @override
  String get revisionNew => 'New session';

  @override
  String get revisionRetrySave => 'Retry saving';

  @override
  String get revisionStop => 'Stop timer';

  @override
  String get revisionNative =>
      'The timer continues on Android. Return to the plan to resume your session.';

  @override
  String get revisionOpen => 'Keep this screen open to finish the session.';

  @override
  String get revisionSaved => 'Score saved in Coach';

  @override
  String get revisionFinish => 'Finish';

  @override
  String get revisionRetry => 'Retry';

  @override
  String get revisionTime =>
      'Average of 1 minute per question. Answers shown at the end.';

  @override
  String get revisionFlip => 'Flip card';

  @override
  String get revisionCorrect => 'Correct!';

  @override
  String get revisionPrevious => 'Previous';

  @override
  String get revisionNext => 'Next';

  @override
  String get revisionFailure =>
      'Could not complete this action. Check your connection and input.';

  @override
  String get revisionToday => 'Pomodoros today';

  @override
  String get revisionDaily => 'min per day';

  @override
  String get revisionOn => 'exam on';

  @override
  String get revisionCards => 'cards';

  @override
  String get revisionMinutes => 'min';

  @override
  String get revisionVs => 'min vs the previous 7 days';

  @override
  String get revisionRate => 'accuracy';

  @override
  String get revisionTries => 'attempts';

  @override
  String get revisionWeak => 'Needs work';

  @override
  String get revisionReview => 'Review';

  @override
  String get revisionRecorded => 'sessions saved';

  @override
  String get revisionYour => 'Your answer';

  @override
  String get revisionSolution => 'Solution';

  @override
  String get revisionPage => 'Page';

  @override
  String get revisionExpected => 'Expected answer';

  @override
  String get workLength => 'Focus duration';

  @override
  String get breakLength => 'Break duration';

  @override
  String get reviewAgain => 'Review tomorrow';

  @override
  String get reviewKnown => 'I knew it';

  @override
  String get reviewDone => 'Review complete. Next card due';

  @override
  String get aiEstimateBasis =>
      'The model uses the last grade, prior average and assessment number. Sparse history or changes in difficulty can make the estimate unreliable.';

  @override
  String get revisionCascade =>
      'Linked exams, practice cards and scores will also be deleted.';

  @override
  String get timerRemaining => 'Time remaining';

  @override
  String revisionDeleteCounts(int exams, int decks, int attempts) {
    return 'Permanently removes $exams exam(s), $decks deck(s) and $attempts attempt(s).';
  }
}
