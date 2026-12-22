// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'AI Learning Dashboard';

  @override
  String get navHome => 'Accueil';

  @override
  String get navModules => 'Modules';

  @override
  String get navSessions => 'Séances';

  @override
  String get navStatistics => 'Statistiques';

  @override
  String get navAi => 'IA';

  @override
  String get navProfile => 'Profil';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String get commonDelete => 'Supprimer';

  @override
  String get commonEdit => 'Modifier';

  @override
  String get commonAdd => 'Ajouter';

  @override
  String get commonClose => 'Fermer';

  @override
  String get commonAll => 'Tous';

  @override
  String get commonLoading => 'Chargement...';

  @override
  String get commonUnexpectedError => 'Une erreur inattendue est survenue.';

  @override
  String get commonLogout => 'Déconnexion';

  @override
  String get authLoginTitle => 'Connexion';

  @override
  String get authLoginSubtitle =>
      'Accédez à votre tableau de bord d’apprentissage.';

  @override
  String get authRegisterTitle => 'Créer un compte';

  @override
  String get authFullNameLabel => 'Nom complet';

  @override
  String get authEmailLabel => 'Adresse Gmail';

  @override
  String get authLoginEmailLabel => 'Adresse email';

  @override
  String get authPasswordLabel => 'Mot de passe';

  @override
  String get authPasswordMinLabel => 'Mot de passe (12 caractères min.)';

  @override
  String get authSignInButton => 'Se connecter';

  @override
  String get authSignUpButton => 'S’inscrire';

  @override
  String get authNoAccountButton => 'Créer un compte';

  @override
  String get authAccountCreated =>
      'Compte créé avec succès. Connectez-vous pour continuer.';

  @override
  String get authSessionVerifyError => 'Impossible de vérifier la session.';

  @override
  String get authFullNameRequired => 'Veuillez saisir votre nom complet.';

  @override
  String get authEmailInvalid => 'Veuillez saisir une adresse e-mail valide.';

  @override
  String get authPasswordRequired => 'Veuillez saisir votre mot de passe.';

  @override
  String get authPasswordTooShort =>
      'Le mot de passe doit contenir au moins 12 caractères.';

  @override
  String get authPasswordTooLong =>
      'Le mot de passe ne doit pas dépasser 128 caractères.';

  @override
  String get dashboardTitle => 'Tableau de bord';

  @override
  String get dashboardGreeting => 'Suivi académique';

  @override
  String get dashboardOverallAverage => 'Moyenne générale';

  @override
  String get dashboardModulesCount => 'Modules';

  @override
  String get dashboardAssessmentsCount => 'Évaluations';

  @override
  String get dashboardStudyTime => 'Temps d’étude';

  @override
  String get dashboardRecentAssessments => 'Évaluations récentes';

  @override
  String get dashboardModulesOverview => 'Aperçu des modules';

  @override
  String get dashboardAddAssessment => 'Nouvelle évaluation';

  @override
  String get dashboardAssessmentAdded =>
      'Évaluation ajoutée au tableau de bord.';

  @override
  String get dashboardNoModulesFirst =>
      'Ajoutez d’abord un module depuis l’onglet Modules.';

  @override
  String get dashboardEmptyTitle => 'Aucune donnée pour le moment';

  @override
  String get dashboardEmptySubtitle =>
      'Ajoutez un module et une première évaluation pour démarrer votre suivi.';

  @override
  String get modulesTitle => 'Mes modules';

  @override
  String get modulesSearchHint => 'Nom ou code du module';

  @override
  String get modulesAdd => 'Ajouter un module';

  @override
  String get modulesEdit => 'Modifier le module';

  @override
  String get modulesDeleteConfirmTitle => 'Supprimer ce module ?';

  @override
  String modulesDeleteConfirmBody(String name) {
    return 'Le module « $name » et ses données associées seront supprimés.';
  }

  @override
  String get modulesEmptyTitle => 'Aucun module enregistré';

  @override
  String get modulesEmptySubtitle =>
      'Créez votre premier module pour organiser vos évaluations et révisions.';

  @override
  String get modulesDetails => 'Consulter les détails';

  @override
  String get modulesOptions => 'Options du module';

  @override
  String get modulesCurrentAverage => 'Moyenne actuelle';

  @override
  String modulesAssessmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count évaluations',
      one: '1 évaluation',
      zero: '0 évaluation',
    );
    return '$_temp0';
  }

  @override
  String modulesEvolution(String delta) {
    return 'Évolution : $delta';
  }

  @override
  String modulesTarget(String score) {
    return 'Objectif $score/20';
  }

  @override
  String modulesCoeff(String coeff) {
    return 'Coeff. $coeff';
  }

  @override
  String get sessionsTitle => 'Séances de révision';

  @override
  String get sessionsAdd => 'Nouvelle séance';

  @override
  String get sessionsEdit => 'Modifier la séance';

  @override
  String get sessionsAdded => 'Séance ajoutée.';

  @override
  String get sessionsUpdated => 'Séance modifiée.';

  @override
  String get sessionsDeleted => 'Séance supprimée.';

  @override
  String get sessionsDeleteConfirmTitle => 'Supprimer cette séance ?';

  @override
  String sessionsDeleteConfirmBody(String title) {
    return '« $title » sera supprimée.';
  }

  @override
  String get sessionsNeedModuleFirst =>
      'Ajoutez d’abord un module avant de créer une séance.';

  @override
  String get sessionsEmptyTitle => 'Aucune séance enregistrée';

  @override
  String get sessionsEmptySubtitle =>
      'Planifiez ou enregistrez vos séances de travail pour suivre votre temps de révision.';

  @override
  String get statisticsTitle => 'Mes statistiques';

  @override
  String get statisticsPeriod7d => '7 jours';

  @override
  String get statisticsPeriod30d => '30 jours';

  @override
  String get statisticsPeriod3m => '3 mois';

  @override
  String get statisticsPeriodAll => 'Tout';

  @override
  String get statisticsNoResponse => 'Aucune réponse reçue du serveur.';

  @override
  String get statisticsEmpty =>
      'Aucune statistique disponible pour cette période.';

  @override
  String get recommendationsTitle => 'Recommandations pédagogiques';

  @override
  String get recommendationsPriorityHigh => 'Priorité élevée';

  @override
  String get recommendationsPriorityMedium => 'Priorité moyenne';

  @override
  String get recommendationsPriorityLow => 'Priorité faible';

  @override
  String get recommendationsPriorityInfo => 'Information';

  @override
  String get recommendationsEmpty => 'Aucune recommandation pour le moment.';

  @override
  String get aiTitle => 'Intelligence artificielle';

  @override
  String get aiTrainButton => 'Entraîner';

  @override
  String get aiTrainingInProgress => 'Entraînement…';

  @override
  String get aiRecommendationsTooltip => 'Recommandations';

  @override
  String get aiNoResponse => 'Aucune réponse IA n’a été reçue.';

  @override
  String get settingsTitle => 'Profil et paramètres';

  @override
  String get settingsProfileSection => 'Profil étudiant';

  @override
  String get settingsPreferencesSection => 'Préférences';

  @override
  String get settingsLoadingProfile => 'Chargement du profil...';

  @override
  String get settingsLoadingPreferences => 'Chargement des préférences...';

  @override
  String get settingsNoProfileTitle => 'Aucun profil étudiant';

  @override
  String get settingsNoProfileDesc =>
      'Créez votre profil pour enregistrer vos informations personnelles.';

  @override
  String get settingsCreateProfile => 'Créer le profil';

  @override
  String get settingsEditProfile => 'Modifier le profil';

  @override
  String get settingsProfileSaved => 'Profil enregistré.';

  @override
  String get settingsPreferencesSaved => 'Préférences enregistrées.';

  @override
  String get settingsNoPreferencesWithoutProfile =>
      'Les préférences ne sont pas disponibles sans profil chargé.';

  @override
  String get settingsNoPreferencesTitle => 'Aucune préférence configurée';

  @override
  String get settingsNoPreferencesDesc =>
      'Configurez le thème, la langue et les notifications de votre espace.';

  @override
  String get settingsConfigurePreferences => 'Configurer les préférences';

  @override
  String get settingsEditPreferences => 'Modifier les préférences';

  @override
  String get settingsThemeLabel => 'Thème';

  @override
  String get settingsThemeSystem => 'Système';

  @override
  String get settingsThemeLight => 'Clair';

  @override
  String get settingsThemeDark => 'Sombre';

  @override
  String get settingsLanguageLabel => 'Langue';

  @override
  String get settingsLanguageFr => 'Français';

  @override
  String get settingsLanguageEn => 'Anglais';

  @override
  String get settingsLanguageAr => 'Arabe';

  @override
  String get settingsNotificationsLabel => 'Notifications';

  @override
  String get settingsNotificationsEnabled => 'Activées';

  @override
  String get settingsNotificationsDisabled => 'Désactivées';

  @override
  String get chartDefaultTitle => 'Évolution des notes';

  @override
  String get chartDefaultSubtitle => 'Progression récente sur 20';

  @override
  String get chartEmptyMessage =>
      'Aucune note disponible pour afficher le graphique.';

  @override
  String chartTargetLabel(String score) {
    return 'Objectif $score';
  }

  @override
  String get commonRefresh => 'Actualiser';

  @override
  String get commonLoadError => 'Erreur de chargement';

  @override
  String get commonConfirm => 'Valider';

  @override
  String get commonSaving => 'Enregistrement...';

  @override
  String get commonModuleLabel => 'Module';

  @override
  String get commonAssessmentsLabel => 'Évaluations';

  @override
  String get commonSessionsLabel => 'Séances';

  @override
  String get commonAllModules => 'Tous les modules';

  @override
  String get commonFilterByModule => 'Filtrer par module';

  @override
  String get commonDate => 'Date';

  @override
  String get commonYes => 'Oui';

  @override
  String get commonNo => 'Non';

  @override
  String get commonUnavailable => 'Indisponible';

  @override
  String commonModuleWithId(int id) {
    return 'Module $id';
  }

  @override
  String commonNavigationReady(String label) {
    return 'Navigation vers « $label » prête pour les autres écrans.';
  }

  @override
  String get dashboardSubtitle =>
      'Suivi de vos résultats et de votre progression';

  @override
  String get dashboardWeightedAverage => 'Moyenne pondérée';

  @override
  String get dashboardAverageFromCoefficients =>
      'Moyenne calculée à partir des coefficients des modules.';

  @override
  String get dashboardAddAssessmentForAverage =>
      'Ajoutez une évaluation pour calculer la moyenne.';

  @override
  String get dashboardModulesCountTitle => 'Nombre de modules';

  @override
  String get dashboardModulesCountSubtitle => 'Modules enregistrés';

  @override
  String get dashboardAssessmentsCountTitle => 'Nombre d\'évaluations';

  @override
  String get dashboardAssessmentsCountSubtitle => 'Notes enregistrées';

  @override
  String get dashboardTotalStudyTime => 'Temps total d\'étude';

  @override
  String dashboardTotalMinutes(int minutes) {
    return '$minutes minutes au total';
  }

  @override
  String get dashboardNoModuleYet => 'Aucun module enregistré pour le moment.';

  @override
  String get dashboardNoAssessmentYet =>
      'Aucune évaluation enregistrée pour le moment.';

  @override
  String get dashboardLoading => 'Chargement du tableau de bord...';

  @override
  String get dashboardEmptyStateTitle => 'Aucun module ou résultat disponible';

  @override
  String get dashboardEmptyStateBody =>
      'Ajoutez un module, puis enregistrez une évaluation pour afficher vos statistiques et votre progression.';

  @override
  String get dashboardModulesAverageSubtitle =>
      'Résultats calculés par le backend';

  @override
  String get dashboardLatestAssessments => 'Dernières évaluations';

  @override
  String get dashboardLatestAssessmentsSubtitle =>
      'Notes récemment enregistrées';

  @override
  String get dashboardLoadError => 'Impossible de charger le tableau de bord.';

  @override
  String dashboardLoadModulesError(String error) {
    return 'Impossible de charger les modules : $error';
  }

  @override
  String get assessmentAddButton => 'Ajouter une évaluation';

  @override
  String get assessmentFormSubtitle =>
      'Enregistrez une nouvelle note pour mettre à jour votre moyenne.';

  @override
  String get assessmentTitleLabel => 'Intitulé de l\'évaluation';

  @override
  String get assessmentTitleRequired => 'Veuillez saisir un intitulé.';

  @override
  String get assessmentScoreLabel => 'Note (/ 20)';

  @override
  String get assessmentScoreRange => 'Entre 0 et 20';

  @override
  String get assessmentStudyMinutesLabel => 'Durée d\'étude (minutes)';

  @override
  String get assessmentNonNegativeInteger => 'Entier positif ou nul';

  @override
  String get assessmentDateLabel => 'Date de l\'évaluation';

  @override
  String get assessmentSaveButton => 'Enregistrer la note';

  @override
  String get assessmentAddedMessage => 'Évaluation ajoutée.';

  @override
  String get assessmentUpdatedMessage => 'Évaluation modifiée.';

  @override
  String get assessmentDeletedMessage => 'Évaluation supprimée.';

  @override
  String get assessmentDeleteConfirmTitle => 'Supprimer cette évaluation ?';

  @override
  String assessmentDeleteConfirmBody(String title) {
    return '« $title » sera supprimée.';
  }

  @override
  String get assessmentOperationFailed =>
      'L\'opération sur l\'évaluation a échoué.';

  @override
  String get assessmentActionsTooltip => 'Actions sur l\'évaluation';

  @override
  String get assessmentEditTitle => 'Modifier l\'évaluation';

  @override
  String get assessmentTitleShortLabel => 'Intitulé';

  @override
  String get assessmentTitleRequiredShort => 'Saisissez un intitulé.';

  @override
  String get assessmentTitleTooLong =>
      'L\'intitulé ne peut pas dépasser 200 caractères.';

  @override
  String get assessmentScoreOutOf20Label => 'Note sur 20';

  @override
  String get assessmentScoreRangeFull =>
      'La note doit être comprise entre 0 et 20.';

  @override
  String get modulesAddedSuccess => 'Module ajouté avec succès.';

  @override
  String get modulesUpdatedSuccess => 'Module mis à jour avec succès.';

  @override
  String get modulesDeleteQuestion => 'Supprimer le module ?';

  @override
  String modulesDeleteConfirmMessage(String name) {
    return 'Voulez-vous vraiment supprimer « $name » ? Cette action est irréversible.';
  }

  @override
  String modulesDeletedMessage(String name) {
    return 'Module « $name » supprimé.';
  }

  @override
  String get modulesDeleteError => 'Impossible de supprimer ce module.';

  @override
  String get modulesLoadError => 'Impossible de charger vos modules.';

  @override
  String modulesSubtitle(int count) {
    return 'Suivez vos $count matières et leurs coefficients.';
  }

  @override
  String get modulesClearSearch => 'Effacer la recherche';

  @override
  String modulesNoResultTitle(String query) {
    return 'Aucun résultat pour « $query »';
  }

  @override
  String get modulesNoResultSubtitle =>
      'Essayez un autre mot-clé ou réinitialisez la recherche.';

  @override
  String get modulesLoading => 'Chargement des modules...';

  @override
  String get modulesEmptyDescription =>
      'Ajoutez votre premier module avec son coefficient pour commencer à suivre vos moyennes.';

  @override
  String get modulesEditSubtitle =>
      'Mettez à jour les informations de cette matière.';

  @override
  String get modulesCreateSubtitle =>
      'Renseignez les informations du nouveau module.';

  @override
  String get modulesNameLabel => 'Nom du module';

  @override
  String get modulesNameRequired => 'Veuillez saisir le nom du module.';

  @override
  String get modulesNameTooLong =>
      'Le nom ne peut pas dépasser 150 caractères.';

  @override
  String get modulesCodeLabel => 'Code du module';

  @override
  String get modulesCodeRequired => 'Veuillez saisir le code du module.';

  @override
  String get modulesCodeTooLong =>
      'Le code ne peut pas dépasser 50 caractères.';

  @override
  String get modulesCoefficientLabel => 'Coefficient';

  @override
  String get modulesCoefficientInvalid =>
      'Veuillez saisir un coefficient supérieur à 0.';

  @override
  String get modulesAverageLabel => 'Moyenne';

  @override
  String get modulesViewFullDetails => 'Voir le détail du module';

  @override
  String get modulesEditThis => 'Modifier ce module';

  @override
  String modulesLoadDetailsError(String error) {
    return 'Erreur lors du chargement du module : $error';
  }

  @override
  String get modulesDetailsTitle => 'Détails du module';

  @override
  String get moduleLoadError => 'Impossible de charger le module.';

  @override
  String get moduleLoadErrorTitle => 'Impossible de charger le module';

  @override
  String get moduleNotFound => 'Module introuvable.';

  @override
  String get moduleRefreshAfterOperationFailed =>
      'Opération enregistrée, mais impossible d\'actualiser le module. Réessayez.';

  @override
  String get moduleDetailsEvolutionTitle => 'Évolution des notes';

  @override
  String get moduleDetailsEvolutionSubtitle =>
      'Progression chronologique sur 20';

  @override
  String get moduleDetailsAddAnotherForTrend =>
      'Ajoutez une autre évaluation pour voir une tendance.';

  @override
  String get moduleDetailsHistoryTitle => 'Historique des évaluations';

  @override
  String get moduleDetailsHistorySubtitle =>
      'Notes et dates enregistrées pour ce module';

  @override
  String moduleDetailsCoefficient(String score) {
    return 'Coefficient $score';
  }

  @override
  String get moduleDetailsAverageTitle => 'Moyenne du module';

  @override
  String get moduleDetailsBestScore => 'Meilleure note';

  @override
  String get moduleDetailsLastScore => 'Dernière note';

  @override
  String moduleDetailsNoTrend(String date) {
    return '$date · pas encore de tendance';
  }

  @override
  String get moduleDetailsEmptyAssessmentsTitle =>
      'Aucune évaluation pour ce module';

  @override
  String get moduleDetailsEmptyAssessmentsSubtitle =>
      'Ajoutez une première note pour commencer le suivi.';

  @override
  String get moduleDetailsEmptyHistory =>
      'L\'historique apparaîtra après l\'ajout d\'une évaluation.';

  @override
  String get sessionsRefreshTooltip => 'Actualiser les séances';

  @override
  String get sessionsLoadError => 'Impossible de charger les séances.';

  @override
  String get sessionsAddAction => 'Ajouter une séance';

  @override
  String sessionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count séances',
      one: '1 séance',
      zero: '0 séances',
    );
    return '$_temp0';
  }

  @override
  String sessionsMinutesValue(int minutes) {
    return '$minutes min';
  }

  @override
  String get sessionsTotalTimeLabel => 'Temps total de révision';

  @override
  String get sessionsEmptyFilteredTitle => 'Aucune séance pour ce module';

  @override
  String get sessionsEmptyAddHint =>
      'Ajoutez une séance pour suivre votre temps de révision.';

  @override
  String get sessionsEmptyNeedModule =>
      'Ajoutez d\'abord un module pour pouvoir associer une séance.';

  @override
  String sessionsEditTooltip(String title) {
    return 'Modifier $title';
  }

  @override
  String sessionsDeleteTooltip(String title) {
    return 'Supprimer $title';
  }

  @override
  String get sessionsLinkedFields =>
      'La date et le module sont définis par l’évaluation liée.';

  @override
  String get sessionsTitleLabel => 'Titre';

  @override
  String get sessionsTitleRequired => 'Saisissez un titre.';

  @override
  String get sessionsSelectModule => 'Sélectionnez un module.';

  @override
  String get sessionsDurationLabel => 'Durée (minutes)';

  @override
  String get sessionsDurationInvalid => 'La durée doit être supérieure à zéro.';

  @override
  String get sessionsDescriptionLabel => 'Description (facultative)';

  @override
  String get sessionsOperationFailed => 'L\'opération sur la séance a échoué.';

  @override
  String get sessionsRefreshAfterOperationFailed =>
      'Opération enregistrée, mais impossible d\'actualiser les séances. Réessayez.';

  @override
  String get statisticsGradesProgress => 'Progression des notes';

  @override
  String get statisticsAveragesByModule => 'Moyennes par module';

  @override
  String get statisticsModuleComparisonSubtitle =>
      'Comparaison des résultats sur 20';

  @override
  String get statisticsModuleIndicators => 'Indicateurs par module';

  @override
  String get statisticsModuleIndicatorsSubtitle =>
      'Évaluations et séances de révision';

  @override
  String get statisticsPeriodLabel => 'Période';

  @override
  String get statisticsNoGrades => 'Aucune note pour cette période.';

  @override
  String get statisticsNoModuleAverage =>
      'Aucune moyenne de module disponible.';

  @override
  String get statisticsTotalStudyTime => 'Temps total d\'étude';

  @override
  String get statisticsNoModuleStats =>
      'Aucune statistique de module disponible.';

  @override
  String statisticsModuleRow(int assessments, int sessions, String duration) {
    return '$assessments évaluation(s) · $sessions séance(s) · $duration';
  }

  @override
  String get statisticsSingleGrade =>
      'Une seule évaluation : aucune tendance ne peut être tracée.';

  @override
  String get statisticsNoActivity =>
      'Aucune évaluation ou séance de révision pour cette période.';

  @override
  String get statisticsEmptyTitle => 'Aucune donnée statistique disponible';

  @override
  String get statisticsEmptyDescription =>
      'Les indicateurs apparaîtront lorsque des modules, des évaluations ou des séances de révision seront enregistrés.';

  @override
  String get statisticsLoadErrorTitle =>
      'Impossible de charger les statistiques';

  @override
  String get aiServerResultsTitle => 'Résultats des modèles côté serveur';

  @override
  String get aiServerResultsSubtitle =>
      'Aucun entraînement automatique. Les résultats et leur disponibilité sont lus depuis l\'API FastAPI.';

  @override
  String get aiIllustrativeDisclaimer =>
      'Résultats illustratifs · ne pas interpréter comme un diagnostic';

  @override
  String get aiModelStatusTitle => 'Statut réel des modèles';

  @override
  String get aiTrainedAvailable => 'Entraîné et disponible';

  @override
  String get aiModelNotTrained => 'Modèle non entraîné';

  @override
  String get aiTrainingSamples => 'Échantillons d\'entraînement';

  @override
  String get aiLastTraining => 'Dernier entraînement';

  @override
  String get aiMethodology => 'Méthodologie';

  @override
  String get aiDecisionTreeSubtitle =>
      'Classification de la priorité par module';

  @override
  String get aiModelLabel => 'Modèle';

  @override
  String get aiSamplesUsed => 'Échantillons utilisés';

  @override
  String get aiLabelSource => 'Source des labels';

  @override
  String get aiModelUnavailable => 'Modèle indisponible';

  @override
  String get aiInsufficientData => 'Données insuffisantes';

  @override
  String get aiFeatureImportances => 'Importances retournées par le modèle';

  @override
  String get aiRegressionSubtitle =>
      'Estimation indicative de la prochaine note';

  @override
  String get aiPredictForModule => 'Prédire pour un module réel';

  @override
  String get aiSelectModuleHint => 'Sélectionner un module';

  @override
  String get aiInsightsResponsesTitle =>
      'Réponses incluses dans GET /ai/insights';

  @override
  String get aiNoPrediction => 'Aucune prédiction retournée';

  @override
  String get aiNoPredictionMessage =>
      'La réponse du backend ne contient aucune prédiction par module.';

  @override
  String get aiKmeansSubtitle => 'Clusters et profils renvoyés par le backend';

  @override
  String get aiClusterCount => 'Nombre de clusters retourné';

  @override
  String get aiClusterAssignments => 'Affectations retournées';

  @override
  String get aiClusterProfiles => 'Profils de clusters retournés';

  @override
  String aiClusterLabel(int id) {
    return 'Cluster $id';
  }

  @override
  String aiClusterAssignment(String name, int cluster) {
    return '$name · cluster $cluster';
  }

  @override
  String get aiProfileAverage => 'Moyenne du profil';

  @override
  String get aiTrend => 'Tendance';

  @override
  String get aiAssessmentCount => 'Nombre d\'évaluations';

  @override
  String get aiScoreStd => 'Écart-type des notes';

  @override
  String get aiTrainingResponseTitle => 'Réponse de l\'entraînement manuel';

  @override
  String get aiTrainedThisRun => 'Entraîné pendant cette demande';

  @override
  String get aiNoNewTraining => 'Aucun nouvel entraînement';

  @override
  String get aiAvailableAfterRequest => 'Disponible après cette demande';

  @override
  String get aiLimitationsTitle => 'Limites communiquées par l\'API';

  @override
  String get aiMetricOuladMae => 'Erreur moyenne sur OULAD';

  @override
  String get aiMetricOuladBaselineMae => 'Dernière note sur OULAD (référence)';

  @override
  String get aiMetricMae => 'Erreur moyenne';

  @override
  String get aiMetricRmse => 'Erreur avec poids accru pour les grands écarts';

  @override
  String get aiMetricOuladBalanced => 'Score équilibré sur OULAD';

  @override
  String get aiMetricOuladPrecision => 'Alertes correctes sur OULAD';

  @override
  String get aiMetricOuladRecall => 'Échecs détectés sur OULAD';

  @override
  String get aiMetricBaselineBalanced =>
      'Score équilibré de la règle de référence';

  @override
  String get aiMetricBaselinePrecision =>
      'Alertes correctes de la règle de référence';

  @override
  String get aiMetricBaselineRecall =>
      'Échecs détectés par la règle de référence';

  @override
  String get aiMetricRuleAgreement => 'Accord avec les règles à l’entraînement';

  @override
  String get aiMetricAccuracy => 'Réponses correctes';

  @override
  String get aiMetricSilhouette => 'Séparation des groupes';

  @override
  String get aiMetricInertia => 'Dispersion à l’intérieur des groupes';

  @override
  String aiMetricPointsOutOf20(String value) {
    return '$value points sur 20';
  }

  @override
  String get aiOuladExternalLimit => 'Évalué sur OULAD, pas validé à l’ENIAD.';

  @override
  String get aiOuladRegressionNotice =>
      'Estimation construite à partir des notes du module. Évaluée sur OULAD, pas validée à l’ENIAD.';

  @override
  String get aiOuladTreeSubtitle => 'Signal de révision expérimental';

  @override
  String get aiOuladTreeExplanation =>
      'Ce signal se base sur la moyenne des deux premières notes. Il ne prédit pas ta réussite ou ton échec.';

  @override
  String get aiOuladTreeNeedGrades =>
      'Ajoute deux notes dans un même module pour afficher le signal de révision.';

  @override
  String get aiOuladReviewSuggested => 'Révision suggérée';

  @override
  String get aiOuladNoSignal => 'Pas de signal';

  @override
  String get aiOuladReviewHint =>
      'Une révision peut être utile. Ce n’est pas un verdict.';

  @override
  String get aiOuladNoSignalHint =>
      'L’absence de signal ne garantit pas la réussite.';

  @override
  String get aiOuladFalseAlerts =>
      'Sur OULAD, plus de la moitié des alertes étaient fausses.';

  @override
  String get aiMetricsUnavailable => 'Métriques non disponibles.';

  @override
  String aiModulesLoadError(String message) {
    return 'Impossible de charger la liste des modules : $message';
  }

  @override
  String aiModuleId(int id) {
    return 'ID du module $id';
  }

  @override
  String get aiLoadErrorTitle => 'Impossible de charger les résultats IA';

  @override
  String get recommendationsRulesBadge =>
      'Résultat illustratif · Conseil fondé sur des règles pédagogiques';

  @override
  String get recommendationsExplanation =>
      'Les priorités, motifs et actions proviennent de règles pédagogiques simples (moyenne sous 12/20, tendance en baisse). Ils ne constituent pas un diagnostic des capacités de l\'étudiant.';

  @override
  String recommendationsCount(int count) {
    return '$count recommandation(s)';
  }

  @override
  String get recommendationsPriorityHighShort => 'Élevée';

  @override
  String get recommendationsPriorityMediumShort => 'Moyenne';

  @override
  String get recommendationsPriorityLowShort => 'Faible';

  @override
  String get recommendationsPriorityInfoShort => 'Info';

  @override
  String recommendationsAverageMetric(String score) {
    return 'Moyenne $score / 20';
  }

  @override
  String recommendationsTrendMetric(String delta) {
    return 'Tendance $delta';
  }

  @override
  String get recommendationsActionTitle => 'Action proposée par le service';

  @override
  String recommendationsGeneratedAt(String date) {
    return 'Générée le $date';
  }

  @override
  String get recommendationsViewModule => 'Voir le module';

  @override
  String get recommendationsReasonsTitle => 'Motifs fournis par le service';

  @override
  String get recommendationsCategoryPerformance => 'Performance';

  @override
  String get recommendationsCategoryDecline => 'Baisse';

  @override
  String get recommendationsCategoryProgress => 'Progression';

  @override
  String get recommendationsCategoryInsufficientData => 'Données insuffisantes';

  @override
  String get recommendationsEmptySelectionTitle =>
      'Aucune recommandation pour cette sélection';

  @override
  String get recommendationsEmptySelectionBody =>
      'Le service n\'a renvoyé aucune recommandation pour les données sélectionnées.';

  @override
  String get recommendationsLoadErrorTitle =>
      'Impossible de charger les recommandations';

  @override
  String get dateRangeChoose => 'Choisir les dates';

  @override
  String get dateRangeClear => 'Effacer la plage de dates';

  @override
  String dateRangeLabel(String start, String end) {
    return 'Du $start au $end';
  }

  @override
  String get dashboardRecentSessions => 'Séances récentes';

  @override
  String get dashboardRecentSessionsSubtitle =>
      'Les cinq dernières séances par date';

  @override
  String dashboardSessionMetadata(String module, String date) {
    return '$module · $date';
  }

  @override
  String modulesDeleteImpact(int assessments, int sessions) {
    return 'Évaluations supprimées : $assessments. Séances supprimées : $sessions.';
  }

  @override
  String get modulesDeleteImpactUnavailable =>
      'Le nombre d’évaluations et de séances est indisponible.';

  @override
  String get commonRequestFailed => 'La demande a échoué. Réessayez.';

  @override
  String get recommendationTitlePerformance => 'Renforcer les acquis';

  @override
  String get recommendationTitleDecline => 'Baisse des résultats';

  @override
  String get recommendationTitleProgress => 'Poursuivre les efforts';

  @override
  String get recommendationTitleNoGrades => 'Données insuffisantes';

  @override
  String get recommendationTitleOneGrade => 'Évolution à confirmer';

  @override
  String get recommendationActionPerformance =>
      'Identifiez les notions difficiles et répartissez vos révisions avant la prochaine évaluation.';

  @override
  String get recommendationActionDecline =>
      'Revoyez les notions des dernières évaluations et planifiez une révision ciblée.';

  @override
  String get recommendationActionProgress =>
      'Maintenez votre rythme et continuez à consolider les acquis.';

  @override
  String get recommendationActionNoGrades =>
      'Ajoutez une première évaluation pour établir une moyenne.';

  @override
  String get recommendationActionOneGrade =>
      'Ajoutez d’autres évaluations pour suivre votre progression.';

  @override
  String get recommendationReasonNoGrades =>
      'Aucune évaluation dans la période.';

  @override
  String get recommendationReasonOneGrade =>
      'Une seule évaluation dans la période.';

  @override
  String recommendationReasonBelowTwelve(String score) {
    return 'La moyenne de $score/20 est inférieure à 12/20.';
  }

  @override
  String recommendationReasonDecline(String points) {
    return 'La dernière note a baissé de $points points.';
  }

  @override
  String recommendationReasonProgress(String score) {
    return 'La moyenne est de $score/20 et la tendance est stable ou positive.';
  }

  @override
  String get settingsProfileEmail => 'Email';

  @override
  String get settingsStudentCode => 'Code étudiant';

  @override
  String get settingsProgram => 'Filière';

  @override
  String get settingsAcademicYear => 'Année universitaire';

  @override
  String get settingsEmailInput => 'Adresse e-mail';

  @override
  String get settingsStudentCodeInput => 'Code étudiant (facultatif)';

  @override
  String get settingsProgramInput => 'Filière (facultative)';

  @override
  String get settingsAcademicYearInput => 'Année universitaire (facultative)';

  @override
  String get settingsChooseAvatar => 'Choisir une image';

  @override
  String get settingsAvatarHint => 'Fichier PNG ou JPEG, 5 Mo maximum.';

  @override
  String get settingsAvatarTooLarge => 'L’image ne doit pas dépasser 5 Mo.';

  @override
  String get settingsAvatarInvalid => 'Choisissez un fichier PNG ou JPEG.';

  @override
  String get settingsAvatarPickError =>
      'Impossible de sélectionner cette image.';

  @override
  String get settingsRequiredField => 'Ce champ est obligatoire.';

  @override
  String get settingsFieldTooLong => 'Maximum 255 caractères.';

  @override
  String get settingsEmailInvalid => 'Saisissez une adresse e-mail valide.';

  @override
  String get csvExport => 'Exporter au format CSV';

  @override
  String get csvGrades => 'Exporter les notes';

  @override
  String get csvStatistics => 'Exporter les statistiques';

  @override
  String get csvAverage => 'Moyenne sur 20';

  @override
  String get csvStudyMinutes => 'Temps de révision (minutes)';

  @override
  String get csvSaved => 'Fichier CSV enregistré.';

  @override
  String get csvError => 'Impossible d’enregistrer le fichier CSV.';

  @override
  String get statisticsSelectSeries =>
      'Sélectionnez un module pour afficher ses notes.';

  @override
  String get offlineSnapshot =>
      'Hors connexion · Lecture seule. Le serveur est nécessaire pour enregistrer les modifications.';

  @override
  String get offlineLastSync => 'Dernière actualisation partielle';

  @override
  String get offlineUnknownSync => 'Date de synchronisation inconnue';

  @override
  String get offlineLogin =>
      'Impossible de se connecter. Le serveur doit être accessible pour vérifier vos identifiants. Réessayez lorsque la connexion est rétablie.';

  @override
  String get weakModuleReason => 'À retravailler · Moyenne inférieure à 12/20';

  @override
  String get noPriorityTitle => 'Aucun conseil prioritaire';

  @override
  String get noPriorityBody =>
      'Les notes de cette sélection sont stables ou en hausse. Aucun seuil de révision n’est atteint.';

  @override
  String get remindersTitle => 'Rappels de révision';

  @override
  String get remindersNotification =>
      'Votre séance de révision est prévue maintenant.';

  @override
  String get remindersAdd => 'Planifier un rappel';

  @override
  String get remindersCancel => 'Annuler le rappel';

  @override
  String get remindersEmpty => 'Aucun rappel planifié.';

  @override
  String get remindersPermission =>
      'Autorisez les notifications de l’application dans les réglages de l’appareil.';

  @override
  String get remindersDisabled =>
      'Activez les notifications dans les préférences pour planifier un rappel.';

  @override
  String get remindersFutureDate => 'Choisissez une date et une heure à venir.';

  @override
  String get remindersError => 'Impossible de modifier les rappels.';

  @override
  String dateRangeReminder(String date, String time) {
    return '$date à $time';
  }

  @override
  String get settingsProfileIntro =>
      'Les informations affichées ici proviennent de votre profil et de vos préférences enregistrés.';

  @override
  String get settingsSaveProfileError => 'Impossible d’enregistrer le profil.';

  @override
  String get settingsSavePreferencesError =>
      'Impossible d’enregistrer les préférences.';

  @override
  String get statisticsExport => 'Exporter les données';

  @override
  String get statisticsPdfExport => 'Exporter les notes et statistiques en PDF';

  @override
  String get statisticsPdfSaved => 'Rapport PDF enregistré.';

  @override
  String get statisticsPdfError => 'Impossible d’enregistrer le PDF.';

  @override
  String get statisticsPdfGrades => 'Notes';

  @override
  String get statisticsCompareSelect => 'Sélectionnez les modules à comparer.';

  @override
  String get studentInsightsTitle => 'Mes analyses intelligentes';

  @override
  String get studentInsightsPriorities => 'Mes priorités de révision';

  @override
  String get studentInsightsPerformance => 'Mes prochaines performances';

  @override
  String get studentInsightsProfile => 'Mon profil d’apprentissage';

  @override
  String get studentInsightsAdvice => 'Mes conseils personnalisés';

  @override
  String get studentInsightsLoadError =>
      'Impossible de charger tes analyses pour le moment.';

  @override
  String get studentInsightsNoModules => 'Ajoute un module pour commencer.';

  @override
  String get studentInsightsNoGrades =>
      'Aucune note enregistrée pour le moment.';

  @override
  String get studentInsightsNeedMoreGrades =>
      'Il faut au moins deux notes dans un module pour en tirer une indication.';

  @override
  String get studentInsightsPriorityNote =>
      'Un repère pour organiser tes révisions, pas une prédiction d’échec.';

  @override
  String get studentInsightsPriorityHigh => 'Priorité élevée';

  @override
  String get studentInsightsPriorityMedium => 'Priorité moyenne';

  @override
  String get studentInsightsPriorityLow => 'Priorité faible';

  @override
  String studentInsightsCurrentAverage(String value) {
    return 'Moyenne actuelle : $value';
  }

  @override
  String get studentInsightsHighExplanation =>
      'Ce module mérite de passer en premier dans ton planning.';

  @override
  String get studentInsightsMediumExplanation =>
      'Ce module mérite un créneau de révision dans ton planning.';

  @override
  String get studentInsightsLowExplanation =>
      'Ce module peut passer après tes autres priorités.';

  @override
  String get studentInsightsHighAdvice =>
      'Reprends les notions les moins maîtrisées et refais un exercice corrigé.';

  @override
  String get studentInsightsMediumAdvice =>
      'Prévois une séance courte et vérifie tes acquis avec quelques exercices.';

  @override
  String get studentInsightsLowAdvice =>
      'Entretiens tes acquis avec un rappel régulier.';

  @override
  String get studentInsightsNextGrade => 'Prochaine note estimée';

  @override
  String get studentInsightsEstimate => 'Une estimation, pas une note acquise.';

  @override
  String get studentInsightsPredictionError =>
      'Impossible de charger l’estimation pour ce module.';

  @override
  String get studentInsightsPredictionUnavailable =>
      'Aucune estimation disponible pour ce module.';

  @override
  String get studentInsightsRecentGrades =>
      'Dernières notes, de la plus ancienne à la plus récente';

  @override
  String get studentInsightsTrendStable => 'La dernière note est stable.';

  @override
  String studentInsightsTrendUp(String value) {
    return 'Évolution de la dernière note : +$value sur 20.';
  }

  @override
  String studentInsightsTrendDown(String value) {
    return 'Évolution de la dernière note : −$value sur 20.';
  }

  @override
  String get studentInsightsSimilarModules =>
      'Tes résultats et ton rythme sont trop proches pour former des groupes distincts.';

  @override
  String get studentInsightsNeedMoreModules =>
      'Renseigne des notes dans plusieurs modules pour comparer leurs profils.';

  @override
  String get studentInsightsProfileNote =>
      'Les groupes rapprochent les modules au profil similaire. Ils ne jugent pas tes capacités.';

  @override
  String get studentInsightsNoSessions =>
      'Aucune séance d’étude enregistrée pour ces modules.';

  @override
  String get studentInsightsGroupReview => 'Résultats à renforcer';

  @override
  String get studentInsightsGroupSolid => 'Résultats solides';

  @override
  String get studentInsightsGroupConsolidate => 'Résultats à consolider';

  @override
  String studentInsightsGroupAverage(String value) {
    return 'Moyenne des modules : $value';
  }

  @override
  String get studentInsightsGroupLowerStudy =>
      'Moins de temps d’étude par évaluation que dans les autres groupes.';

  @override
  String get studentInsightsGroupHigherStudy =>
      'Plus de temps d’étude par évaluation que dans les autres groupes.';

  @override
  String get studentInsightsGroupNoStudy =>
      'Aucune séance enregistrée dans ce groupe.';

  @override
  String get studentInsightsGroupIntermediateStudy =>
      'Le temps d’étude par évaluation se situe entre celui des autres groupes.';

  @override
  String get studentInsightsGroupComparableStudy =>
      'Le temps d’étude par évaluation est proche de celui des autres groupes.';

  @override
  String get studentInsightsGroupLowerLabel => 'Moins d’étude par évaluation';

  @override
  String get studentInsightsGroupHigherLabel => 'Plus d’étude par évaluation';

  @override
  String get studentInsightsGroupNoStudyLabel => 'Sans séance enregistrée';

  @override
  String get studentInsightsAdviceError =>
      'Impossible de charger tes conseils pour le moment.';

  @override
  String get studentInsightsNoAdvice =>
      'Aucun conseil personnalisé à afficher pour le moment.';

  @override
  String get revisionTitle => 'Mes révisions';

  @override
  String get revisionDesc => 'Planning, Pomodoro, quiz PDF et coach';

  @override
  String get revisionCancel => 'Annuler';

  @override
  String get revisionDelete => 'Supprimer';

  @override
  String get revisionRelated =>
      'Les résultats associés seront aussi supprimés.';

  @override
  String get revisionFinal => 'Cette action est définitive.';

  @override
  String get revisionExam => 'Examen';

  @override
  String get revisionEnd => 'Fin';

  @override
  String get revisionStart => 'Début';

  @override
  String get revisionEdit => 'Modifier';

  @override
  String get revisionNewExam => 'Nouvel examen';

  @override
  String get revisionNewTerm => 'Nouveau semestre';

  @override
  String get revisionExamTitle => 'Intitulé de l’examen';

  @override
  String get revisionTermName => 'Nom du semestre';

  @override
  String get revisionSave => 'Enregistrer';

  @override
  String get revisionAdd => 'Ajouter';

  @override
  String get revisionAddTerm => 'Ajouter un semestre';

  @override
  String get revisionNeedModule =>
      'Crée un module dans l’onglet Modules pour ajouter des examens.';

  @override
  String get revisionAddExam => 'Ajouter un examen';

  @override
  String get revisionFree => 'Pomodoro libre';

  @override
  String get revisionResumeSession => 'Retrouver ma séance';

  @override
  String revisionBegin(int minutes) {
    return 'Démarrer · $minutes min';
  }

  @override
  String get revisionWeek => 'Les sept prochains jours';

  @override
  String get revisionCriteria =>
      'Priorités selon les échéances, les coefficients, les notes, les erreurs et le temps déjà étudié.';

  @override
  String get revisionGoal =>
      'Objectif du jour atteint. Pense à faire une pause.';

  @override
  String get revisionNoPlan =>
      'Ajoute un examen à venir dans Agenda pour obtenir un planning.';

  @override
  String get revisionGemini => 'Exercices avec Gemini';

  @override
  String get revisionConsent =>
      'Envoyer des extraits de ce PDF à Gemini pour créer des questions et des explications ? Utilise uniquement un document autorisé et non confidentiel.';

  @override
  String get revisionContinue => 'Continuer';

  @override
  String get revisionLimit => 'PDF de 5 Mo maximum.';

  @override
  String get revisionExercises => 'Exercices à partir du cours';

  @override
  String get revisionPdfInfo =>
      'PDF texte · 5 Mo et 100 pages maximum. Le serveur conserve les exercices et leurs corrigés. L’import standard reste local.';

  @override
  String get revisionFirst => 'Ajoute d’abord un module.';

  @override
  String get revisionImport => 'Importer un PDF';

  @override
  String get revisionDisabled => 'Mode IA désactivé sur le serveur.';

  @override
  String get revisionQuiz => 'Quiz';

  @override
  String get revisionFlash => 'Flashcards';

  @override
  String get revisionMock => 'Examen blanc';

  @override
  String get revisionAdvice => 'Conseil personnalisé';

  @override
  String get revisionSend =>
      'Envoyer à Gemini les temps de travail, le nombre de tentatives, le taux de réussite, la moyenne la plus faible et le délai avant examen ? Aucun nom ni contenu du PDF ne sera envoyé.';

  @override
  String get revisionAsk => 'Demander';

  @override
  String get revisionSummary => 'Bilan des 7 derniers jours';

  @override
  String get revisionNextAction => 'Prochaine action';

  @override
  String get revisionNeedData =>
      'Ajoute des notes ou un examen pour obtenir une priorité.';

  @override
  String get revisionMistakes =>
      'Reprends tes erreurs avec les flashcards avant un nouvel essai.';

  @override
  String get revisionCoachAi => 'Conseil IA · Gemini';

  @override
  String get revisionResults => 'Derniers résultats';

  @override
  String get revisionNoResults =>
      'Tes quiz et examens blancs apparaîtront ici.';

  @override
  String get revisionAgenda => 'Agenda';

  @override
  String get revisionPlanning => 'Planning';

  @override
  String get revisionPdf => 'Cours PDF';

  @override
  String get revisionCoach => 'Coach';

  @override
  String revisionBreak(int minutes) {
    return 'Pause · $minutes min';
  }

  @override
  String revisionFocus(int minutes) {
    return 'Concentration · $minutes min';
  }

  @override
  String get revisionBreakEnd => 'Pause terminée';

  @override
  String get revisionFocusEnd => 'Séance terminée';

  @override
  String get revisionPause => 'Suspendre';

  @override
  String get revisionResume => 'Reprendre';

  @override
  String get revisionNew => 'Nouvelle séance';

  @override
  String get revisionRetrySave => 'Réessayer l’enregistrement';

  @override
  String get revisionStop => 'Arrêter le cycle';

  @override
  String get revisionNative =>
      'Le minuteur continue sur Android. Rouvre le planning pour retrouver ta séance.';

  @override
  String get revisionOpen => 'Garde cet écran ouvert pour terminer la séance.';

  @override
  String get revisionSaved => 'Résultat enregistré dans le coach';

  @override
  String get revisionFinish => 'Terminer';

  @override
  String get revisionRetry => 'Réessayer';

  @override
  String get revisionTime =>
      '1 min par question en moyenne. Correction à la fin.';

  @override
  String get revisionFlip => 'Retourner la carte';

  @override
  String get revisionCorrect => 'Bonne réponse !';

  @override
  String get revisionPrevious => 'Précédente';

  @override
  String get revisionNext => 'Suivante';

  @override
  String get revisionFailure =>
      'Action impossible. Vérifie la connexion et les données saisies.';

  @override
  String get revisionToday => 'Pomodoros réalisés aujourd’hui';

  @override
  String get revisionDaily => 'min par jour';

  @override
  String get revisionOn => 'examen le';

  @override
  String get revisionCards => 'fiches';

  @override
  String get revisionMinutes => 'min';

  @override
  String get revisionVs => 'min par rapport aux 7 jours précédents';

  @override
  String get revisionRate => 'de réussite';

  @override
  String get revisionTries => 'essais';

  @override
  String get revisionWeak => 'À renforcer';

  @override
  String get revisionReview => 'Revoir';

  @override
  String get revisionRecorded => 'séance(s) enregistrée(s)';

  @override
  String get revisionYour => 'Ta réponse';

  @override
  String get revisionSolution => 'Correction';

  @override
  String get revisionPage => 'Page';

  @override
  String get revisionExpected => 'Réponse attendue';

  @override
  String get workLength => 'Durée de concentration';

  @override
  String get breakLength => 'Durée de pause';

  @override
  String get reviewAgain => 'À revoir demain';

  @override
  String get reviewKnown => 'Je savais';

  @override
  String get reviewDone => 'Révision terminée. Prochaine fiche le';

  @override
  String get aiEstimateBasis =>
      'Le modèle utilise la dernière note, la moyenne précédente et le rang de l’évaluation. Avec peu de notes ou un changement de difficulté, l’estimation peut être peu fiable.';

  @override
  String get revisionCascade =>
      'Les examens, fiches et résultats d’entraînement associés seront aussi supprimés.';

  @override
  String get timerRemaining => 'Temps restant';

  @override
  String revisionDeleteCounts(int exams, int decks, int attempts) {
    return 'Suppression définitive de $exams examen(s), $decks paquet(s) de fiches et $attempts tentative(s).';
  }
}
