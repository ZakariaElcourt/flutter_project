import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In fr, this message translates to:
  /// **'AI Learning Dashboard'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navHome;

  /// No description provided for @navModules.
  ///
  /// In fr, this message translates to:
  /// **'Modules'**
  String get navModules;

  /// No description provided for @navSessions.
  ///
  /// In fr, this message translates to:
  /// **'Séances'**
  String get navSessions;

  /// No description provided for @navStatistics.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get navStatistics;

  /// No description provided for @navAi.
  ///
  /// In fr, this message translates to:
  /// **'IA'**
  String get navAi;

  /// No description provided for @navProfile.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @commonRetry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get commonEdit;

  /// No description provided for @commonAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get commonAdd;

  /// No description provided for @commonClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get commonClose;

  /// No description provided for @commonAll.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get commonAll;

  /// No description provided for @commonLoading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement...'**
  String get commonLoading;

  /// No description provided for @commonUnexpectedError.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur inattendue est survenue.'**
  String get commonUnexpectedError;

  /// No description provided for @commonLogout.
  ///
  /// In fr, this message translates to:
  /// **'Déconnexion'**
  String get commonLogout;

  /// No description provided for @authLoginTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connexion'**
  String get authLoginTitle;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Accédez à votre tableau de bord d’apprentissage.'**
  String get authLoginSubtitle;

  /// No description provided for @authRegisterTitle.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get authRegisterTitle;

  /// No description provided for @authFullNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet'**
  String get authFullNameLabel;

  /// No description provided for @authEmailLabel.
  ///
  /// In fr, this message translates to:
  /// **'Adresse Gmail'**
  String get authEmailLabel;

  /// No description provided for @authLoginEmailLabel.
  ///
  /// In fr, this message translates to:
  /// **'Adresse email'**
  String get authLoginEmailLabel;

  /// No description provided for @authPasswordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get authPasswordLabel;

  /// No description provided for @authPasswordMinLabel.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe (12 caractères min.)'**
  String get authPasswordMinLabel;

  /// No description provided for @authSignInButton.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get authSignInButton;

  /// No description provided for @authSignUpButton.
  ///
  /// In fr, this message translates to:
  /// **'S’inscrire'**
  String get authSignUpButton;

  /// No description provided for @authNoAccountButton.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get authNoAccountButton;

  /// No description provided for @authAccountCreated.
  ///
  /// In fr, this message translates to:
  /// **'Compte créé avec succès. Connectez-vous pour continuer.'**
  String get authAccountCreated;

  /// No description provided for @authSessionVerifyError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de vérifier la session.'**
  String get authSessionVerifyError;

  /// No description provided for @authFullNameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir votre nom complet.'**
  String get authFullNameRequired;

  /// No description provided for @authEmailInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir une adresse e-mail valide.'**
  String get authEmailInvalid;

  /// No description provided for @authPasswordRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir votre mot de passe.'**
  String get authPasswordRequired;

  /// No description provided for @authPasswordTooShort.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe doit contenir au moins 12 caractères.'**
  String get authPasswordTooShort;

  /// No description provided for @authPasswordTooLong.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe ne doit pas dépasser 128 caractères.'**
  String get authPasswordTooLong;

  /// No description provided for @dashboardTitle.
  ///
  /// In fr, this message translates to:
  /// **'Tableau de bord'**
  String get dashboardTitle;

  /// No description provided for @dashboardGreeting.
  ///
  /// In fr, this message translates to:
  /// **'Suivi académique'**
  String get dashboardGreeting;

  /// No description provided for @dashboardOverallAverage.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne générale'**
  String get dashboardOverallAverage;

  /// No description provided for @dashboardModulesCount.
  ///
  /// In fr, this message translates to:
  /// **'Modules'**
  String get dashboardModulesCount;

  /// No description provided for @dashboardAssessmentsCount.
  ///
  /// In fr, this message translates to:
  /// **'Évaluations'**
  String get dashboardAssessmentsCount;

  /// No description provided for @dashboardStudyTime.
  ///
  /// In fr, this message translates to:
  /// **'Temps d’étude'**
  String get dashboardStudyTime;

  /// No description provided for @dashboardRecentAssessments.
  ///
  /// In fr, this message translates to:
  /// **'Évaluations récentes'**
  String get dashboardRecentAssessments;

  /// No description provided for @dashboardModulesOverview.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu des modules'**
  String get dashboardModulesOverview;

  /// No description provided for @dashboardAddAssessment.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle évaluation'**
  String get dashboardAddAssessment;

  /// No description provided for @dashboardAssessmentAdded.
  ///
  /// In fr, this message translates to:
  /// **'Évaluation ajoutée au tableau de bord.'**
  String get dashboardAssessmentAdded;

  /// No description provided for @dashboardNoModulesFirst.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez d’abord un module depuis l’onglet Modules.'**
  String get dashboardNoModulesFirst;

  /// No description provided for @dashboardEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune donnée pour le moment'**
  String get dashboardEmptyTitle;

  /// No description provided for @dashboardEmptySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez un module et une première évaluation pour démarrer votre suivi.'**
  String get dashboardEmptySubtitle;

  /// No description provided for @modulesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mes modules'**
  String get modulesTitle;

  /// No description provided for @modulesSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Nom ou code du module'**
  String get modulesSearchHint;

  /// No description provided for @modulesAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un module'**
  String get modulesAdd;

  /// No description provided for @modulesEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le module'**
  String get modulesEdit;

  /// No description provided for @modulesDeleteConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce module ?'**
  String get modulesDeleteConfirmTitle;

  /// No description provided for @modulesDeleteConfirmBody.
  ///
  /// In fr, this message translates to:
  /// **'Le module « {name} » et ses données associées seront supprimés.'**
  String modulesDeleteConfirmBody(String name);

  /// No description provided for @modulesEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun module enregistré'**
  String get modulesEmptyTitle;

  /// No description provided for @modulesEmptySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Créez votre premier module pour organiser vos évaluations et révisions.'**
  String get modulesEmptySubtitle;

  /// No description provided for @modulesDetails.
  ///
  /// In fr, this message translates to:
  /// **'Consulter les détails'**
  String get modulesDetails;

  /// No description provided for @modulesOptions.
  ///
  /// In fr, this message translates to:
  /// **'Options du module'**
  String get modulesOptions;

  /// No description provided for @modulesCurrentAverage.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne actuelle'**
  String get modulesCurrentAverage;

  /// No description provided for @modulesAssessmentCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 évaluation} =1{1 évaluation} other{{count} évaluations}}'**
  String modulesAssessmentCount(int count);

  /// No description provided for @modulesEvolution.
  ///
  /// In fr, this message translates to:
  /// **'Évolution : {delta}'**
  String modulesEvolution(String delta);

  /// No description provided for @modulesTarget.
  ///
  /// In fr, this message translates to:
  /// **'Objectif {score}/20'**
  String modulesTarget(String score);

  /// No description provided for @modulesCoeff.
  ///
  /// In fr, this message translates to:
  /// **'Coeff. {coeff}'**
  String modulesCoeff(String coeff);

  /// No description provided for @sessionsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Séances de révision'**
  String get sessionsTitle;

  /// No description provided for @sessionsAdd.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle séance'**
  String get sessionsAdd;

  /// No description provided for @sessionsEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la séance'**
  String get sessionsEdit;

  /// No description provided for @sessionsAdded.
  ///
  /// In fr, this message translates to:
  /// **'Séance ajoutée.'**
  String get sessionsAdded;

  /// No description provided for @sessionsUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Séance modifiée.'**
  String get sessionsUpdated;

  /// No description provided for @sessionsDeleted.
  ///
  /// In fr, this message translates to:
  /// **'Séance supprimée.'**
  String get sessionsDeleted;

  /// No description provided for @sessionsDeleteConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette séance ?'**
  String get sessionsDeleteConfirmTitle;

  /// No description provided for @sessionsDeleteConfirmBody.
  ///
  /// In fr, this message translates to:
  /// **'« {title} » sera supprimée.'**
  String sessionsDeleteConfirmBody(String title);

  /// No description provided for @sessionsNeedModuleFirst.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez d’abord un module avant de créer une séance.'**
  String get sessionsNeedModuleFirst;

  /// No description provided for @sessionsEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune séance enregistrée'**
  String get sessionsEmptyTitle;

  /// No description provided for @sessionsEmptySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Planifiez ou enregistrez vos séances de travail pour suivre votre temps de révision.'**
  String get sessionsEmptySubtitle;

  /// No description provided for @statisticsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mes statistiques'**
  String get statisticsTitle;

  /// No description provided for @statisticsPeriod7d.
  ///
  /// In fr, this message translates to:
  /// **'7 jours'**
  String get statisticsPeriod7d;

  /// No description provided for @statisticsPeriod30d.
  ///
  /// In fr, this message translates to:
  /// **'30 jours'**
  String get statisticsPeriod30d;

  /// No description provided for @statisticsPeriod3m.
  ///
  /// In fr, this message translates to:
  /// **'3 mois'**
  String get statisticsPeriod3m;

  /// No description provided for @statisticsPeriodAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout'**
  String get statisticsPeriodAll;

  /// No description provided for @statisticsNoResponse.
  ///
  /// In fr, this message translates to:
  /// **'Aucune réponse reçue du serveur.'**
  String get statisticsNoResponse;

  /// No description provided for @statisticsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune statistique disponible pour cette période.'**
  String get statisticsEmpty;

  /// No description provided for @recommendationsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Recommandations pédagogiques'**
  String get recommendationsTitle;

  /// No description provided for @recommendationsPriorityHigh.
  ///
  /// In fr, this message translates to:
  /// **'Priorité élevée'**
  String get recommendationsPriorityHigh;

  /// No description provided for @recommendationsPriorityMedium.
  ///
  /// In fr, this message translates to:
  /// **'Priorité moyenne'**
  String get recommendationsPriorityMedium;

  /// No description provided for @recommendationsPriorityLow.
  ///
  /// In fr, this message translates to:
  /// **'Priorité faible'**
  String get recommendationsPriorityLow;

  /// No description provided for @recommendationsPriorityInfo.
  ///
  /// In fr, this message translates to:
  /// **'Information'**
  String get recommendationsPriorityInfo;

  /// No description provided for @recommendationsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune recommandation pour le moment.'**
  String get recommendationsEmpty;

  /// No description provided for @aiTitle.
  ///
  /// In fr, this message translates to:
  /// **'Intelligence artificielle'**
  String get aiTitle;

  /// No description provided for @aiTrainButton.
  ///
  /// In fr, this message translates to:
  /// **'Entraîner'**
  String get aiTrainButton;

  /// No description provided for @aiTrainingInProgress.
  ///
  /// In fr, this message translates to:
  /// **'Entraînement…'**
  String get aiTrainingInProgress;

  /// No description provided for @aiRecommendationsTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Recommandations'**
  String get aiRecommendationsTooltip;

  /// No description provided for @aiNoResponse.
  ///
  /// In fr, this message translates to:
  /// **'Aucune réponse IA n’a été reçue.'**
  String get aiNoResponse;

  /// No description provided for @settingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Profil et paramètres'**
  String get settingsTitle;

  /// No description provided for @settingsProfileSection.
  ///
  /// In fr, this message translates to:
  /// **'Profil étudiant'**
  String get settingsProfileSection;

  /// No description provided for @settingsPreferencesSection.
  ///
  /// In fr, this message translates to:
  /// **'Préférences'**
  String get settingsPreferencesSection;

  /// No description provided for @settingsLoadingProfile.
  ///
  /// In fr, this message translates to:
  /// **'Chargement du profil...'**
  String get settingsLoadingProfile;

  /// No description provided for @settingsLoadingPreferences.
  ///
  /// In fr, this message translates to:
  /// **'Chargement des préférences...'**
  String get settingsLoadingPreferences;

  /// No description provided for @settingsNoProfileTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun profil étudiant'**
  String get settingsNoProfileTitle;

  /// No description provided for @settingsNoProfileDesc.
  ///
  /// In fr, this message translates to:
  /// **'Créez votre profil pour enregistrer vos informations personnelles.'**
  String get settingsNoProfileDesc;

  /// No description provided for @settingsCreateProfile.
  ///
  /// In fr, this message translates to:
  /// **'Créer le profil'**
  String get settingsCreateProfile;

  /// No description provided for @settingsEditProfile.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le profil'**
  String get settingsEditProfile;

  /// No description provided for @settingsProfileSaved.
  ///
  /// In fr, this message translates to:
  /// **'Profil enregistré.'**
  String get settingsProfileSaved;

  /// No description provided for @settingsPreferencesSaved.
  ///
  /// In fr, this message translates to:
  /// **'Préférences enregistrées.'**
  String get settingsPreferencesSaved;

  /// No description provided for @settingsNoPreferencesWithoutProfile.
  ///
  /// In fr, this message translates to:
  /// **'Les préférences ne sont pas disponibles sans profil chargé.'**
  String get settingsNoPreferencesWithoutProfile;

  /// No description provided for @settingsNoPreferencesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune préférence configurée'**
  String get settingsNoPreferencesTitle;

  /// No description provided for @settingsNoPreferencesDesc.
  ///
  /// In fr, this message translates to:
  /// **'Configurez le thème, la langue et les notifications de votre espace.'**
  String get settingsNoPreferencesDesc;

  /// No description provided for @settingsConfigurePreferences.
  ///
  /// In fr, this message translates to:
  /// **'Configurer les préférences'**
  String get settingsConfigurePreferences;

  /// No description provided for @settingsEditPreferences.
  ///
  /// In fr, this message translates to:
  /// **'Modifier les préférences'**
  String get settingsEditPreferences;

  /// No description provided for @settingsThemeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Thème'**
  String get settingsThemeLabel;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get settingsThemeDark;

  /// No description provided for @settingsLanguageLabel.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get settingsLanguageLabel;

  /// No description provided for @settingsLanguageFr.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get settingsLanguageFr;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In fr, this message translates to:
  /// **'Anglais'**
  String get settingsLanguageEn;

  /// No description provided for @settingsLanguageAr.
  ///
  /// In fr, this message translates to:
  /// **'Arabe'**
  String get settingsLanguageAr;

  /// No description provided for @settingsNotificationsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get settingsNotificationsLabel;

  /// No description provided for @settingsNotificationsEnabled.
  ///
  /// In fr, this message translates to:
  /// **'Activées'**
  String get settingsNotificationsEnabled;

  /// No description provided for @settingsNotificationsDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Désactivées'**
  String get settingsNotificationsDisabled;

  /// No description provided for @chartDefaultTitle.
  ///
  /// In fr, this message translates to:
  /// **'Évolution des notes'**
  String get chartDefaultTitle;

  /// No description provided for @chartDefaultSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Progression récente sur 20'**
  String get chartDefaultSubtitle;

  /// No description provided for @chartEmptyMessage.
  ///
  /// In fr, this message translates to:
  /// **'Aucune note disponible pour afficher le graphique.'**
  String get chartEmptyMessage;

  /// No description provided for @chartTargetLabel.
  ///
  /// In fr, this message translates to:
  /// **'Objectif {score}'**
  String chartTargetLabel(String score);

  /// No description provided for @commonRefresh.
  ///
  /// In fr, this message translates to:
  /// **'Actualiser'**
  String get commonRefresh;

  /// No description provided for @commonLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur de chargement'**
  String get commonLoadError;

  /// No description provided for @commonConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get commonConfirm;

  /// No description provided for @commonSaving.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement...'**
  String get commonSaving;

  /// No description provided for @commonModuleLabel.
  ///
  /// In fr, this message translates to:
  /// **'Module'**
  String get commonModuleLabel;

  /// No description provided for @commonAssessmentsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Évaluations'**
  String get commonAssessmentsLabel;

  /// No description provided for @commonSessionsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Séances'**
  String get commonSessionsLabel;

  /// No description provided for @commonAllModules.
  ///
  /// In fr, this message translates to:
  /// **'Tous les modules'**
  String get commonAllModules;

  /// No description provided for @commonFilterByModule.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer par module'**
  String get commonFilterByModule;

  /// No description provided for @commonDate.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get commonDate;

  /// No description provided for @commonYes.
  ///
  /// In fr, this message translates to:
  /// **'Oui'**
  String get commonYes;

  /// No description provided for @commonNo.
  ///
  /// In fr, this message translates to:
  /// **'Non'**
  String get commonNo;

  /// No description provided for @commonUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Indisponible'**
  String get commonUnavailable;

  /// No description provided for @commonModuleWithId.
  ///
  /// In fr, this message translates to:
  /// **'Module {id}'**
  String commonModuleWithId(int id);

  /// No description provided for @commonNavigationReady.
  ///
  /// In fr, this message translates to:
  /// **'Navigation vers « {label} » prête pour les autres écrans.'**
  String commonNavigationReady(String label);

  /// No description provided for @dashboardSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Suivi de vos résultats et de votre progression'**
  String get dashboardSubtitle;

  /// No description provided for @dashboardWeightedAverage.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne pondérée'**
  String get dashboardWeightedAverage;

  /// No description provided for @dashboardAverageFromCoefficients.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne calculée à partir des coefficients des modules.'**
  String get dashboardAverageFromCoefficients;

  /// No description provided for @dashboardAddAssessmentForAverage.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez une évaluation pour calculer la moyenne.'**
  String get dashboardAddAssessmentForAverage;

  /// No description provided for @dashboardModulesCountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nombre de modules'**
  String get dashboardModulesCountTitle;

  /// No description provided for @dashboardModulesCountSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Modules enregistrés'**
  String get dashboardModulesCountSubtitle;

  /// No description provided for @dashboardAssessmentsCountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nombre d\'évaluations'**
  String get dashboardAssessmentsCountTitle;

  /// No description provided for @dashboardAssessmentsCountSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Notes enregistrées'**
  String get dashboardAssessmentsCountSubtitle;

  /// No description provided for @dashboardTotalStudyTime.
  ///
  /// In fr, this message translates to:
  /// **'Temps total d\'étude'**
  String get dashboardTotalStudyTime;

  /// No description provided for @dashboardTotalMinutes.
  ///
  /// In fr, this message translates to:
  /// **'{minutes} minutes au total'**
  String dashboardTotalMinutes(int minutes);

  /// No description provided for @dashboardNoModuleYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucun module enregistré pour le moment.'**
  String get dashboardNoModuleYet;

  /// No description provided for @dashboardNoAssessmentYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucune évaluation enregistrée pour le moment.'**
  String get dashboardNoAssessmentYet;

  /// No description provided for @dashboardLoading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement du tableau de bord...'**
  String get dashboardLoading;

  /// No description provided for @dashboardEmptyStateTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun module ou résultat disponible'**
  String get dashboardEmptyStateTitle;

  /// No description provided for @dashboardEmptyStateBody.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez un module, puis enregistrez une évaluation pour afficher vos statistiques et votre progression.'**
  String get dashboardEmptyStateBody;

  /// No description provided for @dashboardModulesAverageSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Résultats calculés par le backend'**
  String get dashboardModulesAverageSubtitle;

  /// No description provided for @dashboardLatestAssessments.
  ///
  /// In fr, this message translates to:
  /// **'Dernières évaluations'**
  String get dashboardLatestAssessments;

  /// No description provided for @dashboardLatestAssessmentsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Notes récemment enregistrées'**
  String get dashboardLatestAssessmentsSubtitle;

  /// No description provided for @dashboardLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger le tableau de bord.'**
  String get dashboardLoadError;

  /// No description provided for @dashboardLoadModulesError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les modules : {error}'**
  String dashboardLoadModulesError(String error);

  /// No description provided for @assessmentAddButton.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une évaluation'**
  String get assessmentAddButton;

  /// No description provided for @assessmentFormSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrez une nouvelle note pour mettre à jour votre moyenne.'**
  String get assessmentFormSubtitle;

  /// No description provided for @assessmentTitleLabel.
  ///
  /// In fr, this message translates to:
  /// **'Intitulé de l\'évaluation'**
  String get assessmentTitleLabel;

  /// No description provided for @assessmentTitleRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir un intitulé.'**
  String get assessmentTitleRequired;

  /// No description provided for @assessmentScoreLabel.
  ///
  /// In fr, this message translates to:
  /// **'Note (/ 20)'**
  String get assessmentScoreLabel;

  /// No description provided for @assessmentScoreRange.
  ///
  /// In fr, this message translates to:
  /// **'Entre 0 et 20'**
  String get assessmentScoreRange;

  /// No description provided for @assessmentStudyMinutesLabel.
  ///
  /// In fr, this message translates to:
  /// **'Durée d\'étude (minutes)'**
  String get assessmentStudyMinutesLabel;

  /// No description provided for @assessmentNonNegativeInteger.
  ///
  /// In fr, this message translates to:
  /// **'Entier positif ou nul'**
  String get assessmentNonNegativeInteger;

  /// No description provided for @assessmentDateLabel.
  ///
  /// In fr, this message translates to:
  /// **'Date de l\'évaluation'**
  String get assessmentDateLabel;

  /// No description provided for @assessmentSaveButton.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer la note'**
  String get assessmentSaveButton;

  /// No description provided for @assessmentAddedMessage.
  ///
  /// In fr, this message translates to:
  /// **'Évaluation ajoutée.'**
  String get assessmentAddedMessage;

  /// No description provided for @assessmentUpdatedMessage.
  ///
  /// In fr, this message translates to:
  /// **'Évaluation modifiée.'**
  String get assessmentUpdatedMessage;

  /// No description provided for @assessmentDeletedMessage.
  ///
  /// In fr, this message translates to:
  /// **'Évaluation supprimée.'**
  String get assessmentDeletedMessage;

  /// No description provided for @assessmentDeleteConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette évaluation ?'**
  String get assessmentDeleteConfirmTitle;

  /// No description provided for @assessmentDeleteConfirmBody.
  ///
  /// In fr, this message translates to:
  /// **'« {title} » sera supprimée.'**
  String assessmentDeleteConfirmBody(String title);

  /// No description provided for @assessmentOperationFailed.
  ///
  /// In fr, this message translates to:
  /// **'L\'opération sur l\'évaluation a échoué.'**
  String get assessmentOperationFailed;

  /// No description provided for @assessmentActionsTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Actions sur l\'évaluation'**
  String get assessmentActionsTooltip;

  /// No description provided for @assessmentEditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l\'évaluation'**
  String get assessmentEditTitle;

  /// No description provided for @assessmentTitleShortLabel.
  ///
  /// In fr, this message translates to:
  /// **'Intitulé'**
  String get assessmentTitleShortLabel;

  /// No description provided for @assessmentTitleRequiredShort.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un intitulé.'**
  String get assessmentTitleRequiredShort;

  /// No description provided for @assessmentTitleTooLong.
  ///
  /// In fr, this message translates to:
  /// **'L\'intitulé ne peut pas dépasser 200 caractères.'**
  String get assessmentTitleTooLong;

  /// No description provided for @assessmentScoreOutOf20Label.
  ///
  /// In fr, this message translates to:
  /// **'Note sur 20'**
  String get assessmentScoreOutOf20Label;

  /// No description provided for @assessmentScoreRangeFull.
  ///
  /// In fr, this message translates to:
  /// **'La note doit être comprise entre 0 et 20.'**
  String get assessmentScoreRangeFull;

  /// No description provided for @modulesAddedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Module ajouté avec succès.'**
  String get modulesAddedSuccess;

  /// No description provided for @modulesUpdatedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Module mis à jour avec succès.'**
  String get modulesUpdatedSuccess;

  /// No description provided for @modulesDeleteQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le module ?'**
  String get modulesDeleteQuestion;

  /// No description provided for @modulesDeleteConfirmMessage.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous vraiment supprimer « {name} » ? Cette action est irréversible.'**
  String modulesDeleteConfirmMessage(String name);

  /// No description provided for @modulesDeletedMessage.
  ///
  /// In fr, this message translates to:
  /// **'Module « {name} » supprimé.'**
  String modulesDeletedMessage(String name);

  /// No description provided for @modulesDeleteError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de supprimer ce module.'**
  String get modulesDeleteError;

  /// No description provided for @modulesLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger vos modules.'**
  String get modulesLoadError;

  /// No description provided for @modulesSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Suivez vos {count} matières et leurs coefficients.'**
  String modulesSubtitle(int count);

  /// No description provided for @modulesClearSearch.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la recherche'**
  String get modulesClearSearch;

  /// No description provided for @modulesNoResultTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat pour « {query} »'**
  String modulesNoResultTitle(String query);

  /// No description provided for @modulesNoResultSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Essayez un autre mot-clé ou réinitialisez la recherche.'**
  String get modulesNoResultSubtitle;

  /// No description provided for @modulesLoading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement des modules...'**
  String get modulesLoading;

  /// No description provided for @modulesEmptyDescription.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez votre premier module avec son coefficient pour commencer à suivre vos moyennes.'**
  String get modulesEmptyDescription;

  /// No description provided for @modulesEditSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Mettez à jour les informations de cette matière.'**
  String get modulesEditSubtitle;

  /// No description provided for @modulesCreateSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Renseignez les informations du nouveau module.'**
  String get modulesCreateSubtitle;

  /// No description provided for @modulesNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom du module'**
  String get modulesNameLabel;

  /// No description provided for @modulesNameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir le nom du module.'**
  String get modulesNameRequired;

  /// No description provided for @modulesNameTooLong.
  ///
  /// In fr, this message translates to:
  /// **'Le nom ne peut pas dépasser 150 caractères.'**
  String get modulesNameTooLong;

  /// No description provided for @modulesCodeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Code du module'**
  String get modulesCodeLabel;

  /// No description provided for @modulesCodeRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir le code du module.'**
  String get modulesCodeRequired;

  /// No description provided for @modulesCodeTooLong.
  ///
  /// In fr, this message translates to:
  /// **'Le code ne peut pas dépasser 50 caractères.'**
  String get modulesCodeTooLong;

  /// No description provided for @modulesCoefficientLabel.
  ///
  /// In fr, this message translates to:
  /// **'Coefficient'**
  String get modulesCoefficientLabel;

  /// No description provided for @modulesCoefficientInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir un coefficient supérieur à 0.'**
  String get modulesCoefficientInvalid;

  /// No description provided for @modulesAverageLabel.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne'**
  String get modulesAverageLabel;

  /// No description provided for @modulesViewFullDetails.
  ///
  /// In fr, this message translates to:
  /// **'Voir le détail du module'**
  String get modulesViewFullDetails;

  /// No description provided for @modulesEditThis.
  ///
  /// In fr, this message translates to:
  /// **'Modifier ce module'**
  String get modulesEditThis;

  /// No description provided for @modulesLoadDetailsError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur lors du chargement du module : {error}'**
  String modulesLoadDetailsError(String error);

  /// No description provided for @modulesDetailsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Détails du module'**
  String get modulesDetailsTitle;

  /// No description provided for @moduleLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger le module.'**
  String get moduleLoadError;

  /// No description provided for @moduleLoadErrorTitle.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger le module'**
  String get moduleLoadErrorTitle;

  /// No description provided for @moduleNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Module introuvable.'**
  String get moduleNotFound;

  /// No description provided for @moduleRefreshAfterOperationFailed.
  ///
  /// In fr, this message translates to:
  /// **'Opération enregistrée, mais impossible d\'actualiser le module. Réessayez.'**
  String get moduleRefreshAfterOperationFailed;

  /// No description provided for @moduleDetailsEvolutionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Évolution des notes'**
  String get moduleDetailsEvolutionTitle;

  /// No description provided for @moduleDetailsEvolutionSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Progression chronologique sur 20'**
  String get moduleDetailsEvolutionSubtitle;

  /// No description provided for @moduleDetailsAddAnotherForTrend.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez une autre évaluation pour voir une tendance.'**
  String get moduleDetailsAddAnotherForTrend;

  /// No description provided for @moduleDetailsHistoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Historique des évaluations'**
  String get moduleDetailsHistoryTitle;

  /// No description provided for @moduleDetailsHistorySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Notes et dates enregistrées pour ce module'**
  String get moduleDetailsHistorySubtitle;

  /// No description provided for @moduleDetailsCoefficient.
  ///
  /// In fr, this message translates to:
  /// **'Coefficient {score}'**
  String moduleDetailsCoefficient(String score);

  /// No description provided for @moduleDetailsAverageTitle.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne du module'**
  String get moduleDetailsAverageTitle;

  /// No description provided for @moduleDetailsBestScore.
  ///
  /// In fr, this message translates to:
  /// **'Meilleure note'**
  String get moduleDetailsBestScore;

  /// No description provided for @moduleDetailsLastScore.
  ///
  /// In fr, this message translates to:
  /// **'Dernière note'**
  String get moduleDetailsLastScore;

  /// No description provided for @moduleDetailsNoTrend.
  ///
  /// In fr, this message translates to:
  /// **'{date} · pas encore de tendance'**
  String moduleDetailsNoTrend(String date);

  /// No description provided for @moduleDetailsEmptyAssessmentsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune évaluation pour ce module'**
  String get moduleDetailsEmptyAssessmentsTitle;

  /// No description provided for @moduleDetailsEmptyAssessmentsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez une première note pour commencer le suivi.'**
  String get moduleDetailsEmptyAssessmentsSubtitle;

  /// No description provided for @moduleDetailsEmptyHistory.
  ///
  /// In fr, this message translates to:
  /// **'L\'historique apparaîtra après l\'ajout d\'une évaluation.'**
  String get moduleDetailsEmptyHistory;

  /// No description provided for @sessionsRefreshTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Actualiser les séances'**
  String get sessionsRefreshTooltip;

  /// No description provided for @sessionsLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les séances.'**
  String get sessionsLoadError;

  /// No description provided for @sessionsAddAction.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une séance'**
  String get sessionsAddAction;

  /// No description provided for @sessionsCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 séances} =1{1 séance} other{{count} séances}}'**
  String sessionsCount(int count);

  /// No description provided for @sessionsMinutesValue.
  ///
  /// In fr, this message translates to:
  /// **'{minutes} min'**
  String sessionsMinutesValue(int minutes);

  /// No description provided for @sessionsTotalTimeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Temps total de révision'**
  String get sessionsTotalTimeLabel;

  /// No description provided for @sessionsEmptyFilteredTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune séance pour ce module'**
  String get sessionsEmptyFilteredTitle;

  /// No description provided for @sessionsEmptyAddHint.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez une séance pour suivre votre temps de révision.'**
  String get sessionsEmptyAddHint;

  /// No description provided for @sessionsEmptyNeedModule.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez d\'abord un module pour pouvoir associer une séance.'**
  String get sessionsEmptyNeedModule;

  /// No description provided for @sessionsEditTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Modifier {title}'**
  String sessionsEditTooltip(String title);

  /// No description provided for @sessionsDeleteTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer {title}'**
  String sessionsDeleteTooltip(String title);

  /// No description provided for @sessionsLinkedFields.
  ///
  /// In fr, this message translates to:
  /// **'La date et le module sont définis par l’évaluation liée.'**
  String get sessionsLinkedFields;

  /// No description provided for @sessionsTitleLabel.
  ///
  /// In fr, this message translates to:
  /// **'Titre'**
  String get sessionsTitleLabel;

  /// No description provided for @sessionsTitleRequired.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un titre.'**
  String get sessionsTitleRequired;

  /// No description provided for @sessionsSelectModule.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez un module.'**
  String get sessionsSelectModule;

  /// No description provided for @sessionsDurationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Durée (minutes)'**
  String get sessionsDurationLabel;

  /// No description provided for @sessionsDurationInvalid.
  ///
  /// In fr, this message translates to:
  /// **'La durée doit être supérieure à zéro.'**
  String get sessionsDurationInvalid;

  /// No description provided for @sessionsDescriptionLabel.
  ///
  /// In fr, this message translates to:
  /// **'Description (facultative)'**
  String get sessionsDescriptionLabel;

  /// No description provided for @sessionsOperationFailed.
  ///
  /// In fr, this message translates to:
  /// **'L\'opération sur la séance a échoué.'**
  String get sessionsOperationFailed;

  /// No description provided for @sessionsRefreshAfterOperationFailed.
  ///
  /// In fr, this message translates to:
  /// **'Opération enregistrée, mais impossible d\'actualiser les séances. Réessayez.'**
  String get sessionsRefreshAfterOperationFailed;

  /// No description provided for @statisticsGradesProgress.
  ///
  /// In fr, this message translates to:
  /// **'Progression des notes'**
  String get statisticsGradesProgress;

  /// No description provided for @statisticsAveragesByModule.
  ///
  /// In fr, this message translates to:
  /// **'Moyennes par module'**
  String get statisticsAveragesByModule;

  /// No description provided for @statisticsModuleComparisonSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Comparaison des résultats sur 20'**
  String get statisticsModuleComparisonSubtitle;

  /// No description provided for @statisticsModuleIndicators.
  ///
  /// In fr, this message translates to:
  /// **'Indicateurs par module'**
  String get statisticsModuleIndicators;

  /// No description provided for @statisticsModuleIndicatorsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Évaluations et séances de révision'**
  String get statisticsModuleIndicatorsSubtitle;

  /// No description provided for @statisticsPeriodLabel.
  ///
  /// In fr, this message translates to:
  /// **'Période'**
  String get statisticsPeriodLabel;

  /// No description provided for @statisticsNoGrades.
  ///
  /// In fr, this message translates to:
  /// **'Aucune note pour cette période.'**
  String get statisticsNoGrades;

  /// No description provided for @statisticsNoModuleAverage.
  ///
  /// In fr, this message translates to:
  /// **'Aucune moyenne de module disponible.'**
  String get statisticsNoModuleAverage;

  /// No description provided for @statisticsTotalStudyTime.
  ///
  /// In fr, this message translates to:
  /// **'Temps total d\'étude'**
  String get statisticsTotalStudyTime;

  /// No description provided for @statisticsNoModuleStats.
  ///
  /// In fr, this message translates to:
  /// **'Aucune statistique de module disponible.'**
  String get statisticsNoModuleStats;

  /// No description provided for @statisticsModuleRow.
  ///
  /// In fr, this message translates to:
  /// **'{assessments} évaluation(s) · {sessions} séance(s) · {duration}'**
  String statisticsModuleRow(int assessments, int sessions, String duration);

  /// No description provided for @statisticsSingleGrade.
  ///
  /// In fr, this message translates to:
  /// **'Une seule évaluation : aucune tendance ne peut être tracée.'**
  String get statisticsSingleGrade;

  /// No description provided for @statisticsNoActivity.
  ///
  /// In fr, this message translates to:
  /// **'Aucune évaluation ou séance de révision pour cette période.'**
  String get statisticsNoActivity;

  /// No description provided for @statisticsEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune donnée statistique disponible'**
  String get statisticsEmptyTitle;

  /// No description provided for @statisticsEmptyDescription.
  ///
  /// In fr, this message translates to:
  /// **'Les indicateurs apparaîtront lorsque des modules, des évaluations ou des séances de révision seront enregistrés.'**
  String get statisticsEmptyDescription;

  /// No description provided for @statisticsLoadErrorTitle.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les statistiques'**
  String get statisticsLoadErrorTitle;

  /// No description provided for @aiServerResultsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Résultats des modèles côté serveur'**
  String get aiServerResultsTitle;

  /// No description provided for @aiServerResultsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun entraînement automatique. Les résultats et leur disponibilité sont lus depuis l\'API FastAPI.'**
  String get aiServerResultsSubtitle;

  /// No description provided for @aiIllustrativeDisclaimer.
  ///
  /// In fr, this message translates to:
  /// **'Résultats illustratifs · ne pas interpréter comme un diagnostic'**
  String get aiIllustrativeDisclaimer;

  /// No description provided for @aiModelStatusTitle.
  ///
  /// In fr, this message translates to:
  /// **'Statut réel des modèles'**
  String get aiModelStatusTitle;

  /// No description provided for @aiTrainedAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Entraîné et disponible'**
  String get aiTrainedAvailable;

  /// No description provided for @aiModelNotTrained.
  ///
  /// In fr, this message translates to:
  /// **'Modèle non entraîné'**
  String get aiModelNotTrained;

  /// No description provided for @aiTrainingSamples.
  ///
  /// In fr, this message translates to:
  /// **'Échantillons d\'entraînement'**
  String get aiTrainingSamples;

  /// No description provided for @aiLastTraining.
  ///
  /// In fr, this message translates to:
  /// **'Dernier entraînement'**
  String get aiLastTraining;

  /// No description provided for @aiMethodology.
  ///
  /// In fr, this message translates to:
  /// **'Méthodologie'**
  String get aiMethodology;

  /// No description provided for @aiDecisionTreeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Classification de la priorité par module'**
  String get aiDecisionTreeSubtitle;

  /// No description provided for @aiModelLabel.
  ///
  /// In fr, this message translates to:
  /// **'Modèle'**
  String get aiModelLabel;

  /// No description provided for @aiSamplesUsed.
  ///
  /// In fr, this message translates to:
  /// **'Échantillons utilisés'**
  String get aiSamplesUsed;

  /// No description provided for @aiLabelSource.
  ///
  /// In fr, this message translates to:
  /// **'Source des labels'**
  String get aiLabelSource;

  /// No description provided for @aiModelUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Modèle indisponible'**
  String get aiModelUnavailable;

  /// No description provided for @aiInsufficientData.
  ///
  /// In fr, this message translates to:
  /// **'Données insuffisantes'**
  String get aiInsufficientData;

  /// No description provided for @aiFeatureImportances.
  ///
  /// In fr, this message translates to:
  /// **'Importances retournées par le modèle'**
  String get aiFeatureImportances;

  /// No description provided for @aiRegressionSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Estimation indicative de la prochaine note'**
  String get aiRegressionSubtitle;

  /// No description provided for @aiPredictForModule.
  ///
  /// In fr, this message translates to:
  /// **'Prédire pour un module réel'**
  String get aiPredictForModule;

  /// No description provided for @aiSelectModuleHint.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner un module'**
  String get aiSelectModuleHint;

  /// No description provided for @aiInsightsResponsesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réponses incluses dans GET /ai/insights'**
  String get aiInsightsResponsesTitle;

  /// No description provided for @aiNoPrediction.
  ///
  /// In fr, this message translates to:
  /// **'Aucune prédiction retournée'**
  String get aiNoPrediction;

  /// No description provided for @aiNoPredictionMessage.
  ///
  /// In fr, this message translates to:
  /// **'La réponse du backend ne contient aucune prédiction par module.'**
  String get aiNoPredictionMessage;

  /// No description provided for @aiKmeansSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Clusters et profils renvoyés par le backend'**
  String get aiKmeansSubtitle;

  /// No description provided for @aiClusterCount.
  ///
  /// In fr, this message translates to:
  /// **'Nombre de clusters retourné'**
  String get aiClusterCount;

  /// No description provided for @aiClusterAssignments.
  ///
  /// In fr, this message translates to:
  /// **'Affectations retournées'**
  String get aiClusterAssignments;

  /// No description provided for @aiClusterProfiles.
  ///
  /// In fr, this message translates to:
  /// **'Profils de clusters retournés'**
  String get aiClusterProfiles;

  /// No description provided for @aiClusterLabel.
  ///
  /// In fr, this message translates to:
  /// **'Cluster {id}'**
  String aiClusterLabel(int id);

  /// No description provided for @aiClusterAssignment.
  ///
  /// In fr, this message translates to:
  /// **'{name} · cluster {cluster}'**
  String aiClusterAssignment(String name, int cluster);

  /// No description provided for @aiProfileAverage.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne du profil'**
  String get aiProfileAverage;

  /// No description provided for @aiTrend.
  ///
  /// In fr, this message translates to:
  /// **'Tendance'**
  String get aiTrend;

  /// No description provided for @aiAssessmentCount.
  ///
  /// In fr, this message translates to:
  /// **'Nombre d\'évaluations'**
  String get aiAssessmentCount;

  /// No description provided for @aiScoreStd.
  ///
  /// In fr, this message translates to:
  /// **'Écart-type des notes'**
  String get aiScoreStd;

  /// No description provided for @aiTrainingResponseTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réponse de l\'entraînement manuel'**
  String get aiTrainingResponseTitle;

  /// No description provided for @aiTrainedThisRun.
  ///
  /// In fr, this message translates to:
  /// **'Entraîné pendant cette demande'**
  String get aiTrainedThisRun;

  /// No description provided for @aiNoNewTraining.
  ///
  /// In fr, this message translates to:
  /// **'Aucun nouvel entraînement'**
  String get aiNoNewTraining;

  /// No description provided for @aiAvailableAfterRequest.
  ///
  /// In fr, this message translates to:
  /// **'Disponible après cette demande'**
  String get aiAvailableAfterRequest;

  /// No description provided for @aiLimitationsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Limites communiquées par l\'API'**
  String get aiLimitationsTitle;

  /// No description provided for @aiMetricOuladMae.
  ///
  /// In fr, this message translates to:
  /// **'Erreur moyenne sur OULAD'**
  String get aiMetricOuladMae;

  /// No description provided for @aiMetricOuladBaselineMae.
  ///
  /// In fr, this message translates to:
  /// **'Dernière note sur OULAD (référence)'**
  String get aiMetricOuladBaselineMae;

  /// No description provided for @aiMetricMae.
  ///
  /// In fr, this message translates to:
  /// **'Erreur moyenne'**
  String get aiMetricMae;

  /// No description provided for @aiMetricRmse.
  ///
  /// In fr, this message translates to:
  /// **'Erreur avec poids accru pour les grands écarts'**
  String get aiMetricRmse;

  /// No description provided for @aiMetricOuladBalanced.
  ///
  /// In fr, this message translates to:
  /// **'Score équilibré sur OULAD'**
  String get aiMetricOuladBalanced;

  /// No description provided for @aiMetricOuladPrecision.
  ///
  /// In fr, this message translates to:
  /// **'Alertes correctes sur OULAD'**
  String get aiMetricOuladPrecision;

  /// No description provided for @aiMetricOuladRecall.
  ///
  /// In fr, this message translates to:
  /// **'Échecs détectés sur OULAD'**
  String get aiMetricOuladRecall;

  /// No description provided for @aiMetricBaselineBalanced.
  ///
  /// In fr, this message translates to:
  /// **'Score équilibré de la règle de référence'**
  String get aiMetricBaselineBalanced;

  /// No description provided for @aiMetricBaselinePrecision.
  ///
  /// In fr, this message translates to:
  /// **'Alertes correctes de la règle de référence'**
  String get aiMetricBaselinePrecision;

  /// No description provided for @aiMetricBaselineRecall.
  ///
  /// In fr, this message translates to:
  /// **'Échecs détectés par la règle de référence'**
  String get aiMetricBaselineRecall;

  /// No description provided for @aiMetricRuleAgreement.
  ///
  /// In fr, this message translates to:
  /// **'Accord avec les règles à l’entraînement'**
  String get aiMetricRuleAgreement;

  /// No description provided for @aiMetricAccuracy.
  ///
  /// In fr, this message translates to:
  /// **'Réponses correctes'**
  String get aiMetricAccuracy;

  /// No description provided for @aiMetricSilhouette.
  ///
  /// In fr, this message translates to:
  /// **'Séparation des groupes'**
  String get aiMetricSilhouette;

  /// No description provided for @aiMetricInertia.
  ///
  /// In fr, this message translates to:
  /// **'Dispersion à l’intérieur des groupes'**
  String get aiMetricInertia;

  /// No description provided for @aiMetricPointsOutOf20.
  ///
  /// In fr, this message translates to:
  /// **'{value} points sur 20'**
  String aiMetricPointsOutOf20(String value);

  /// No description provided for @aiOuladExternalLimit.
  ///
  /// In fr, this message translates to:
  /// **'Évalué sur OULAD, pas validé à l’ENIAD.'**
  String get aiOuladExternalLimit;

  /// No description provided for @aiOuladRegressionNotice.
  ///
  /// In fr, this message translates to:
  /// **'Estimation construite à partir des notes du module. Évaluée sur OULAD, pas validée à l’ENIAD.'**
  String get aiOuladRegressionNotice;

  /// No description provided for @aiOuladTreeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Signal de révision expérimental'**
  String get aiOuladTreeSubtitle;

  /// No description provided for @aiOuladTreeExplanation.
  ///
  /// In fr, this message translates to:
  /// **'Ce signal se base sur la moyenne des deux premières notes. Il ne prédit pas ta réussite ou ton échec.'**
  String get aiOuladTreeExplanation;

  /// No description provided for @aiOuladTreeNeedGrades.
  ///
  /// In fr, this message translates to:
  /// **'Ajoute deux notes dans un même module pour afficher le signal de révision.'**
  String get aiOuladTreeNeedGrades;

  /// No description provided for @aiOuladReviewSuggested.
  ///
  /// In fr, this message translates to:
  /// **'Révision suggérée'**
  String get aiOuladReviewSuggested;

  /// No description provided for @aiOuladNoSignal.
  ///
  /// In fr, this message translates to:
  /// **'Pas de signal'**
  String get aiOuladNoSignal;

  /// No description provided for @aiOuladReviewHint.
  ///
  /// In fr, this message translates to:
  /// **'Une révision peut être utile. Ce n’est pas un verdict.'**
  String get aiOuladReviewHint;

  /// No description provided for @aiOuladNoSignalHint.
  ///
  /// In fr, this message translates to:
  /// **'L’absence de signal ne garantit pas la réussite.'**
  String get aiOuladNoSignalHint;

  /// No description provided for @aiOuladFalseAlerts.
  ///
  /// In fr, this message translates to:
  /// **'Sur OULAD, plus de la moitié des alertes étaient fausses.'**
  String get aiOuladFalseAlerts;

  /// No description provided for @aiMetricsUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Métriques non disponibles.'**
  String get aiMetricsUnavailable;

  /// No description provided for @aiModulesLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger la liste des modules : {message}'**
  String aiModulesLoadError(String message);

  /// No description provided for @aiModuleId.
  ///
  /// In fr, this message translates to:
  /// **'ID du module {id}'**
  String aiModuleId(int id);

  /// No description provided for @aiLoadErrorTitle.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les résultats IA'**
  String get aiLoadErrorTitle;

  /// No description provided for @recommendationsRulesBadge.
  ///
  /// In fr, this message translates to:
  /// **'Résultat illustratif · Conseil fondé sur des règles pédagogiques'**
  String get recommendationsRulesBadge;

  /// No description provided for @recommendationsExplanation.
  ///
  /// In fr, this message translates to:
  /// **'Les priorités, motifs et actions proviennent de règles pédagogiques simples (moyenne sous 12/20, tendance en baisse). Ils ne constituent pas un diagnostic des capacités de l\'étudiant.'**
  String get recommendationsExplanation;

  /// No description provided for @recommendationsCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} recommandation(s)'**
  String recommendationsCount(int count);

  /// No description provided for @recommendationsPriorityHighShort.
  ///
  /// In fr, this message translates to:
  /// **'Élevée'**
  String get recommendationsPriorityHighShort;

  /// No description provided for @recommendationsPriorityMediumShort.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne'**
  String get recommendationsPriorityMediumShort;

  /// No description provided for @recommendationsPriorityLowShort.
  ///
  /// In fr, this message translates to:
  /// **'Faible'**
  String get recommendationsPriorityLowShort;

  /// No description provided for @recommendationsPriorityInfoShort.
  ///
  /// In fr, this message translates to:
  /// **'Info'**
  String get recommendationsPriorityInfoShort;

  /// No description provided for @recommendationsAverageMetric.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne {score} / 20'**
  String recommendationsAverageMetric(String score);

  /// No description provided for @recommendationsTrendMetric.
  ///
  /// In fr, this message translates to:
  /// **'Tendance {delta}'**
  String recommendationsTrendMetric(String delta);

  /// No description provided for @recommendationsActionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Action proposée par le service'**
  String get recommendationsActionTitle;

  /// No description provided for @recommendationsGeneratedAt.
  ///
  /// In fr, this message translates to:
  /// **'Générée le {date}'**
  String recommendationsGeneratedAt(String date);

  /// No description provided for @recommendationsViewModule.
  ///
  /// In fr, this message translates to:
  /// **'Voir le module'**
  String get recommendationsViewModule;

  /// No description provided for @recommendationsReasonsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Motifs fournis par le service'**
  String get recommendationsReasonsTitle;

  /// No description provided for @recommendationsCategoryPerformance.
  ///
  /// In fr, this message translates to:
  /// **'Performance'**
  String get recommendationsCategoryPerformance;

  /// No description provided for @recommendationsCategoryDecline.
  ///
  /// In fr, this message translates to:
  /// **'Baisse'**
  String get recommendationsCategoryDecline;

  /// No description provided for @recommendationsCategoryProgress.
  ///
  /// In fr, this message translates to:
  /// **'Progression'**
  String get recommendationsCategoryProgress;

  /// No description provided for @recommendationsCategoryInsufficientData.
  ///
  /// In fr, this message translates to:
  /// **'Données insuffisantes'**
  String get recommendationsCategoryInsufficientData;

  /// No description provided for @recommendationsEmptySelectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune recommandation pour cette sélection'**
  String get recommendationsEmptySelectionTitle;

  /// No description provided for @recommendationsEmptySelectionBody.
  ///
  /// In fr, this message translates to:
  /// **'Le service n\'a renvoyé aucune recommandation pour les données sélectionnées.'**
  String get recommendationsEmptySelectionBody;

  /// No description provided for @recommendationsLoadErrorTitle.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les recommandations'**
  String get recommendationsLoadErrorTitle;

  /// No description provided for @dateRangeChoose.
  ///
  /// In fr, this message translates to:
  /// **'Choisir les dates'**
  String get dateRangeChoose;

  /// No description provided for @dateRangeClear.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la plage de dates'**
  String get dateRangeClear;

  /// No description provided for @dateRangeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Du {start} au {end}'**
  String dateRangeLabel(String start, String end);

  /// No description provided for @dashboardRecentSessions.
  ///
  /// In fr, this message translates to:
  /// **'Séances récentes'**
  String get dashboardRecentSessions;

  /// No description provided for @dashboardRecentSessionsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Les cinq dernières séances par date'**
  String get dashboardRecentSessionsSubtitle;

  /// No description provided for @dashboardSessionMetadata.
  ///
  /// In fr, this message translates to:
  /// **'{module} · {date}'**
  String dashboardSessionMetadata(String module, String date);

  /// No description provided for @modulesDeleteImpact.
  ///
  /// In fr, this message translates to:
  /// **'Évaluations supprimées : {assessments}. Séances supprimées : {sessions}.'**
  String modulesDeleteImpact(int assessments, int sessions);

  /// No description provided for @modulesDeleteImpactUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Le nombre d’évaluations et de séances est indisponible.'**
  String get modulesDeleteImpactUnavailable;

  /// No description provided for @commonRequestFailed.
  ///
  /// In fr, this message translates to:
  /// **'La demande a échoué. Réessayez.'**
  String get commonRequestFailed;

  /// No description provided for @recommendationTitlePerformance.
  ///
  /// In fr, this message translates to:
  /// **'Renforcer les acquis'**
  String get recommendationTitlePerformance;

  /// No description provided for @recommendationTitleDecline.
  ///
  /// In fr, this message translates to:
  /// **'Baisse des résultats'**
  String get recommendationTitleDecline;

  /// No description provided for @recommendationTitleProgress.
  ///
  /// In fr, this message translates to:
  /// **'Poursuivre les efforts'**
  String get recommendationTitleProgress;

  /// No description provided for @recommendationTitleNoGrades.
  ///
  /// In fr, this message translates to:
  /// **'Données insuffisantes'**
  String get recommendationTitleNoGrades;

  /// No description provided for @recommendationTitleOneGrade.
  ///
  /// In fr, this message translates to:
  /// **'Évolution à confirmer'**
  String get recommendationTitleOneGrade;

  /// No description provided for @recommendationActionPerformance.
  ///
  /// In fr, this message translates to:
  /// **'Identifiez les notions difficiles et répartissez vos révisions avant la prochaine évaluation.'**
  String get recommendationActionPerformance;

  /// No description provided for @recommendationActionDecline.
  ///
  /// In fr, this message translates to:
  /// **'Revoyez les notions des dernières évaluations et planifiez une révision ciblée.'**
  String get recommendationActionDecline;

  /// No description provided for @recommendationActionProgress.
  ///
  /// In fr, this message translates to:
  /// **'Maintenez votre rythme et continuez à consolider les acquis.'**
  String get recommendationActionProgress;

  /// No description provided for @recommendationActionNoGrades.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez une première évaluation pour établir une moyenne.'**
  String get recommendationActionNoGrades;

  /// No description provided for @recommendationActionOneGrade.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez d’autres évaluations pour suivre votre progression.'**
  String get recommendationActionOneGrade;

  /// No description provided for @recommendationReasonNoGrades.
  ///
  /// In fr, this message translates to:
  /// **'Aucune évaluation dans la période.'**
  String get recommendationReasonNoGrades;

  /// No description provided for @recommendationReasonOneGrade.
  ///
  /// In fr, this message translates to:
  /// **'Une seule évaluation dans la période.'**
  String get recommendationReasonOneGrade;

  /// No description provided for @recommendationReasonBelowTwelve.
  ///
  /// In fr, this message translates to:
  /// **'La moyenne de {score}/20 est inférieure à 12/20.'**
  String recommendationReasonBelowTwelve(String score);

  /// No description provided for @recommendationReasonDecline.
  ///
  /// In fr, this message translates to:
  /// **'La dernière note a baissé de {points} points.'**
  String recommendationReasonDecline(String points);

  /// No description provided for @recommendationReasonProgress.
  ///
  /// In fr, this message translates to:
  /// **'La moyenne est de {score}/20 et la tendance est stable ou positive.'**
  String recommendationReasonProgress(String score);

  /// No description provided for @settingsProfileEmail.
  ///
  /// In fr, this message translates to:
  /// **'Email'**
  String get settingsProfileEmail;

  /// No description provided for @settingsStudentCode.
  ///
  /// In fr, this message translates to:
  /// **'Code étudiant'**
  String get settingsStudentCode;

  /// No description provided for @settingsProgram.
  ///
  /// In fr, this message translates to:
  /// **'Filière'**
  String get settingsProgram;

  /// No description provided for @settingsAcademicYear.
  ///
  /// In fr, this message translates to:
  /// **'Année universitaire'**
  String get settingsAcademicYear;

  /// No description provided for @settingsEmailInput.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail'**
  String get settingsEmailInput;

  /// No description provided for @settingsStudentCodeInput.
  ///
  /// In fr, this message translates to:
  /// **'Code étudiant (facultatif)'**
  String get settingsStudentCodeInput;

  /// No description provided for @settingsProgramInput.
  ///
  /// In fr, this message translates to:
  /// **'Filière (facultative)'**
  String get settingsProgramInput;

  /// No description provided for @settingsAcademicYearInput.
  ///
  /// In fr, this message translates to:
  /// **'Année universitaire (facultative)'**
  String get settingsAcademicYearInput;

  /// No description provided for @settingsChooseAvatar.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une image'**
  String get settingsChooseAvatar;

  /// No description provided for @settingsAvatarHint.
  ///
  /// In fr, this message translates to:
  /// **'Fichier PNG ou JPEG, 5 Mo maximum.'**
  String get settingsAvatarHint;

  /// No description provided for @settingsAvatarTooLarge.
  ///
  /// In fr, this message translates to:
  /// **'L’image ne doit pas dépasser 5 Mo.'**
  String get settingsAvatarTooLarge;

  /// No description provided for @settingsAvatarInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un fichier PNG ou JPEG.'**
  String get settingsAvatarInvalid;

  /// No description provided for @settingsAvatarPickError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de sélectionner cette image.'**
  String get settingsAvatarPickError;

  /// No description provided for @settingsRequiredField.
  ///
  /// In fr, this message translates to:
  /// **'Ce champ est obligatoire.'**
  String get settingsRequiredField;

  /// No description provided for @settingsFieldTooLong.
  ///
  /// In fr, this message translates to:
  /// **'Maximum 255 caractères.'**
  String get settingsFieldTooLong;

  /// No description provided for @settingsEmailInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez une adresse e-mail valide.'**
  String get settingsEmailInvalid;

  /// No description provided for @csvExport.
  ///
  /// In fr, this message translates to:
  /// **'Exporter au format CSV'**
  String get csvExport;

  /// No description provided for @csvGrades.
  ///
  /// In fr, this message translates to:
  /// **'Exporter les notes'**
  String get csvGrades;

  /// No description provided for @csvStatistics.
  ///
  /// In fr, this message translates to:
  /// **'Exporter les statistiques'**
  String get csvStatistics;

  /// No description provided for @csvAverage.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne sur 20'**
  String get csvAverage;

  /// No description provided for @csvStudyMinutes.
  ///
  /// In fr, this message translates to:
  /// **'Temps de révision (minutes)'**
  String get csvStudyMinutes;

  /// No description provided for @csvSaved.
  ///
  /// In fr, this message translates to:
  /// **'Fichier CSV enregistré.'**
  String get csvSaved;

  /// No description provided for @csvError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’enregistrer le fichier CSV.'**
  String get csvError;

  /// No description provided for @statisticsSelectSeries.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez un module pour afficher ses notes.'**
  String get statisticsSelectSeries;

  /// No description provided for @offlineSnapshot.
  ///
  /// In fr, this message translates to:
  /// **'Hors connexion · Lecture seule. Le serveur est nécessaire pour enregistrer les modifications.'**
  String get offlineSnapshot;

  /// No description provided for @offlineLastSync.
  ///
  /// In fr, this message translates to:
  /// **'Dernière actualisation partielle'**
  String get offlineLastSync;

  /// No description provided for @offlineUnknownSync.
  ///
  /// In fr, this message translates to:
  /// **'Date de synchronisation inconnue'**
  String get offlineUnknownSync;

  /// No description provided for @offlineLogin.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de se connecter. Le serveur doit être accessible pour vérifier vos identifiants. Réessayez lorsque la connexion est rétablie.'**
  String get offlineLogin;

  /// No description provided for @weakModuleReason.
  ///
  /// In fr, this message translates to:
  /// **'À retravailler · Moyenne inférieure à 12/20'**
  String get weakModuleReason;

  /// No description provided for @noPriorityTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun conseil prioritaire'**
  String get noPriorityTitle;

  /// No description provided for @noPriorityBody.
  ///
  /// In fr, this message translates to:
  /// **'Les notes de cette sélection sont stables ou en hausse. Aucun seuil de révision n’est atteint.'**
  String get noPriorityBody;

  /// No description provided for @remindersTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rappels de révision'**
  String get remindersTitle;

  /// No description provided for @remindersNotification.
  ///
  /// In fr, this message translates to:
  /// **'Votre séance de révision est prévue maintenant.'**
  String get remindersNotification;

  /// No description provided for @remindersAdd.
  ///
  /// In fr, this message translates to:
  /// **'Planifier un rappel'**
  String get remindersAdd;

  /// No description provided for @remindersCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler le rappel'**
  String get remindersCancel;

  /// No description provided for @remindersEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun rappel planifié.'**
  String get remindersEmpty;

  /// No description provided for @remindersPermission.
  ///
  /// In fr, this message translates to:
  /// **'Autorisez les notifications de l’application dans les réglages de l’appareil.'**
  String get remindersPermission;

  /// No description provided for @remindersDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Activez les notifications dans les préférences pour planifier un rappel.'**
  String get remindersDisabled;

  /// No description provided for @remindersFutureDate.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez une date et une heure à venir.'**
  String get remindersFutureDate;

  /// No description provided for @remindersError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de modifier les rappels.'**
  String get remindersError;

  /// No description provided for @dateRangeReminder.
  ///
  /// In fr, this message translates to:
  /// **'{date} à {time}'**
  String dateRangeReminder(String date, String time);

  /// No description provided for @settingsProfileIntro.
  ///
  /// In fr, this message translates to:
  /// **'Les informations affichées ici proviennent de votre profil et de vos préférences enregistrés.'**
  String get settingsProfileIntro;

  /// No description provided for @settingsSaveProfileError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’enregistrer le profil.'**
  String get settingsSaveProfileError;

  /// No description provided for @settingsSavePreferencesError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’enregistrer les préférences.'**
  String get settingsSavePreferencesError;

  /// No description provided for @statisticsExport.
  ///
  /// In fr, this message translates to:
  /// **'Exporter les données'**
  String get statisticsExport;

  /// No description provided for @statisticsPdfExport.
  ///
  /// In fr, this message translates to:
  /// **'Exporter les notes et statistiques en PDF'**
  String get statisticsPdfExport;

  /// No description provided for @statisticsPdfSaved.
  ///
  /// In fr, this message translates to:
  /// **'Rapport PDF enregistré.'**
  String get statisticsPdfSaved;

  /// No description provided for @statisticsPdfError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’enregistrer le PDF.'**
  String get statisticsPdfError;

  /// No description provided for @statisticsPdfGrades.
  ///
  /// In fr, this message translates to:
  /// **'Notes'**
  String get statisticsPdfGrades;

  /// No description provided for @statisticsCompareSelect.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez les modules à comparer.'**
  String get statisticsCompareSelect;

  /// No description provided for @studentInsightsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mes analyses intelligentes'**
  String get studentInsightsTitle;

  /// No description provided for @studentInsightsPriorities.
  ///
  /// In fr, this message translates to:
  /// **'Mes priorités de révision'**
  String get studentInsightsPriorities;

  /// No description provided for @studentInsightsPerformance.
  ///
  /// In fr, this message translates to:
  /// **'Mes prochaines performances'**
  String get studentInsightsPerformance;

  /// No description provided for @studentInsightsProfile.
  ///
  /// In fr, this message translates to:
  /// **'Mon profil d’apprentissage'**
  String get studentInsightsProfile;

  /// No description provided for @studentInsightsAdvice.
  ///
  /// In fr, this message translates to:
  /// **'Mes conseils personnalisés'**
  String get studentInsightsAdvice;

  /// No description provided for @studentInsightsLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger tes analyses pour le moment.'**
  String get studentInsightsLoadError;

  /// No description provided for @studentInsightsNoModules.
  ///
  /// In fr, this message translates to:
  /// **'Ajoute un module pour commencer.'**
  String get studentInsightsNoModules;

  /// No description provided for @studentInsightsNoGrades.
  ///
  /// In fr, this message translates to:
  /// **'Aucune note enregistrée pour le moment.'**
  String get studentInsightsNoGrades;

  /// No description provided for @studentInsightsNeedMoreGrades.
  ///
  /// In fr, this message translates to:
  /// **'Il faut au moins deux notes dans un module pour en tirer une indication.'**
  String get studentInsightsNeedMoreGrades;

  /// No description provided for @studentInsightsPriorityNote.
  ///
  /// In fr, this message translates to:
  /// **'Un repère pour organiser tes révisions, pas une prédiction d’échec.'**
  String get studentInsightsPriorityNote;

  /// No description provided for @studentInsightsPriorityHigh.
  ///
  /// In fr, this message translates to:
  /// **'Priorité élevée'**
  String get studentInsightsPriorityHigh;

  /// No description provided for @studentInsightsPriorityMedium.
  ///
  /// In fr, this message translates to:
  /// **'Priorité moyenne'**
  String get studentInsightsPriorityMedium;

  /// No description provided for @studentInsightsPriorityLow.
  ///
  /// In fr, this message translates to:
  /// **'Priorité faible'**
  String get studentInsightsPriorityLow;

  /// No description provided for @studentInsightsCurrentAverage.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne actuelle : {value}'**
  String studentInsightsCurrentAverage(String value);

  /// No description provided for @studentInsightsHighExplanation.
  ///
  /// In fr, this message translates to:
  /// **'Ce module mérite de passer en premier dans ton planning.'**
  String get studentInsightsHighExplanation;

  /// No description provided for @studentInsightsMediumExplanation.
  ///
  /// In fr, this message translates to:
  /// **'Ce module mérite un créneau de révision dans ton planning.'**
  String get studentInsightsMediumExplanation;

  /// No description provided for @studentInsightsLowExplanation.
  ///
  /// In fr, this message translates to:
  /// **'Ce module peut passer après tes autres priorités.'**
  String get studentInsightsLowExplanation;

  /// No description provided for @studentInsightsHighAdvice.
  ///
  /// In fr, this message translates to:
  /// **'Reprends les notions les moins maîtrisées et refais un exercice corrigé.'**
  String get studentInsightsHighAdvice;

  /// No description provided for @studentInsightsMediumAdvice.
  ///
  /// In fr, this message translates to:
  /// **'Prévois une séance courte et vérifie tes acquis avec quelques exercices.'**
  String get studentInsightsMediumAdvice;

  /// No description provided for @studentInsightsLowAdvice.
  ///
  /// In fr, this message translates to:
  /// **'Entretiens tes acquis avec un rappel régulier.'**
  String get studentInsightsLowAdvice;

  /// No description provided for @studentInsightsNextGrade.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine note estimée'**
  String get studentInsightsNextGrade;

  /// No description provided for @studentInsightsEstimate.
  ///
  /// In fr, this message translates to:
  /// **'Une estimation, pas une note acquise.'**
  String get studentInsightsEstimate;

  /// No description provided for @studentInsightsPredictionError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger l’estimation pour ce module.'**
  String get studentInsightsPredictionError;

  /// No description provided for @studentInsightsPredictionUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Aucune estimation disponible pour ce module.'**
  String get studentInsightsPredictionUnavailable;

  /// No description provided for @studentInsightsRecentGrades.
  ///
  /// In fr, this message translates to:
  /// **'Dernières notes, de la plus ancienne à la plus récente'**
  String get studentInsightsRecentGrades;

  /// No description provided for @studentInsightsTrendStable.
  ///
  /// In fr, this message translates to:
  /// **'La dernière note est stable.'**
  String get studentInsightsTrendStable;

  /// No description provided for @studentInsightsTrendUp.
  ///
  /// In fr, this message translates to:
  /// **'Évolution de la dernière note : +{value} sur 20.'**
  String studentInsightsTrendUp(String value);

  /// No description provided for @studentInsightsTrendDown.
  ///
  /// In fr, this message translates to:
  /// **'Évolution de la dernière note : −{value} sur 20.'**
  String studentInsightsTrendDown(String value);

  /// No description provided for @studentInsightsSimilarModules.
  ///
  /// In fr, this message translates to:
  /// **'Tes résultats et ton rythme sont trop proches pour former des groupes distincts.'**
  String get studentInsightsSimilarModules;

  /// No description provided for @studentInsightsNeedMoreModules.
  ///
  /// In fr, this message translates to:
  /// **'Renseigne des notes dans plusieurs modules pour comparer leurs profils.'**
  String get studentInsightsNeedMoreModules;

  /// No description provided for @studentInsightsProfileNote.
  ///
  /// In fr, this message translates to:
  /// **'Les groupes rapprochent les modules au profil similaire. Ils ne jugent pas tes capacités.'**
  String get studentInsightsProfileNote;

  /// No description provided for @studentInsightsNoSessions.
  ///
  /// In fr, this message translates to:
  /// **'Aucune séance d’étude enregistrée pour ces modules.'**
  String get studentInsightsNoSessions;

  /// No description provided for @studentInsightsGroupReview.
  ///
  /// In fr, this message translates to:
  /// **'Résultats à renforcer'**
  String get studentInsightsGroupReview;

  /// No description provided for @studentInsightsGroupSolid.
  ///
  /// In fr, this message translates to:
  /// **'Résultats solides'**
  String get studentInsightsGroupSolid;

  /// No description provided for @studentInsightsGroupConsolidate.
  ///
  /// In fr, this message translates to:
  /// **'Résultats à consolider'**
  String get studentInsightsGroupConsolidate;

  /// No description provided for @studentInsightsGroupAverage.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne des modules : {value}'**
  String studentInsightsGroupAverage(String value);

  /// No description provided for @studentInsightsGroupLowerStudy.
  ///
  /// In fr, this message translates to:
  /// **'Moins de temps d’étude par évaluation que dans les autres groupes.'**
  String get studentInsightsGroupLowerStudy;

  /// No description provided for @studentInsightsGroupHigherStudy.
  ///
  /// In fr, this message translates to:
  /// **'Plus de temps d’étude par évaluation que dans les autres groupes.'**
  String get studentInsightsGroupHigherStudy;

  /// No description provided for @studentInsightsGroupNoStudy.
  ///
  /// In fr, this message translates to:
  /// **'Aucune séance enregistrée dans ce groupe.'**
  String get studentInsightsGroupNoStudy;

  /// No description provided for @studentInsightsGroupIntermediateStudy.
  ///
  /// In fr, this message translates to:
  /// **'Le temps d’étude par évaluation se situe entre celui des autres groupes.'**
  String get studentInsightsGroupIntermediateStudy;

  /// No description provided for @studentInsightsGroupComparableStudy.
  ///
  /// In fr, this message translates to:
  /// **'Le temps d’étude par évaluation est proche de celui des autres groupes.'**
  String get studentInsightsGroupComparableStudy;

  /// No description provided for @studentInsightsGroupLowerLabel.
  ///
  /// In fr, this message translates to:
  /// **'Moins d’étude par évaluation'**
  String get studentInsightsGroupLowerLabel;

  /// No description provided for @studentInsightsGroupHigherLabel.
  ///
  /// In fr, this message translates to:
  /// **'Plus d’étude par évaluation'**
  String get studentInsightsGroupHigherLabel;

  /// No description provided for @studentInsightsGroupNoStudyLabel.
  ///
  /// In fr, this message translates to:
  /// **'Sans séance enregistrée'**
  String get studentInsightsGroupNoStudyLabel;

  /// No description provided for @studentInsightsAdviceError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger tes conseils pour le moment.'**
  String get studentInsightsAdviceError;

  /// No description provided for @studentInsightsNoAdvice.
  ///
  /// In fr, this message translates to:
  /// **'Aucun conseil personnalisé à afficher pour le moment.'**
  String get studentInsightsNoAdvice;

  /// No description provided for @revisionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mes révisions'**
  String get revisionTitle;

  /// No description provided for @revisionDesc.
  ///
  /// In fr, this message translates to:
  /// **'Planning, Pomodoro, quiz PDF et coach'**
  String get revisionDesc;

  /// No description provided for @revisionCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get revisionCancel;

  /// No description provided for @revisionDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get revisionDelete;

  /// No description provided for @revisionRelated.
  ///
  /// In fr, this message translates to:
  /// **'Les résultats associés seront aussi supprimés.'**
  String get revisionRelated;

  /// No description provided for @revisionFinal.
  ///
  /// In fr, this message translates to:
  /// **'Cette action est définitive.'**
  String get revisionFinal;

  /// No description provided for @revisionExam.
  ///
  /// In fr, this message translates to:
  /// **'Examen'**
  String get revisionExam;

  /// No description provided for @revisionEnd.
  ///
  /// In fr, this message translates to:
  /// **'Fin'**
  String get revisionEnd;

  /// No description provided for @revisionStart.
  ///
  /// In fr, this message translates to:
  /// **'Début'**
  String get revisionStart;

  /// No description provided for @revisionEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get revisionEdit;

  /// No description provided for @revisionNewExam.
  ///
  /// In fr, this message translates to:
  /// **'Nouvel examen'**
  String get revisionNewExam;

  /// No description provided for @revisionNewTerm.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau semestre'**
  String get revisionNewTerm;

  /// No description provided for @revisionExamTitle.
  ///
  /// In fr, this message translates to:
  /// **'Intitulé de l’examen'**
  String get revisionExamTitle;

  /// No description provided for @revisionTermName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du semestre'**
  String get revisionTermName;

  /// No description provided for @revisionSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get revisionSave;

  /// No description provided for @revisionAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get revisionAdd;

  /// No description provided for @revisionAddTerm.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un semestre'**
  String get revisionAddTerm;

  /// No description provided for @revisionNeedModule.
  ///
  /// In fr, this message translates to:
  /// **'Crée un module dans l’onglet Modules pour ajouter des examens.'**
  String get revisionNeedModule;

  /// No description provided for @revisionAddExam.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un examen'**
  String get revisionAddExam;

  /// No description provided for @revisionFree.
  ///
  /// In fr, this message translates to:
  /// **'Pomodoro libre'**
  String get revisionFree;

  /// No description provided for @revisionResumeSession.
  ///
  /// In fr, this message translates to:
  /// **'Retrouver ma séance'**
  String get revisionResumeSession;

  /// No description provided for @revisionBegin.
  ///
  /// In fr, this message translates to:
  /// **'Démarrer · {minutes} min'**
  String revisionBegin(int minutes);

  /// No description provided for @revisionWeek.
  ///
  /// In fr, this message translates to:
  /// **'Les sept prochains jours'**
  String get revisionWeek;

  /// No description provided for @revisionCriteria.
  ///
  /// In fr, this message translates to:
  /// **'Priorités selon les échéances, les coefficients, les notes, les erreurs et le temps déjà étudié.'**
  String get revisionCriteria;

  /// No description provided for @revisionGoal.
  ///
  /// In fr, this message translates to:
  /// **'Objectif du jour atteint. Pense à faire une pause.'**
  String get revisionGoal;

  /// No description provided for @revisionNoPlan.
  ///
  /// In fr, this message translates to:
  /// **'Ajoute un examen à venir dans Agenda pour obtenir un planning.'**
  String get revisionNoPlan;

  /// No description provided for @revisionGemini.
  ///
  /// In fr, this message translates to:
  /// **'Exercices avec Gemini'**
  String get revisionGemini;

  /// No description provided for @revisionConsent.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer des extraits de ce PDF à Gemini pour créer des questions et des explications ? Utilise uniquement un document autorisé et non confidentiel.'**
  String get revisionConsent;

  /// No description provided for @revisionContinue.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get revisionContinue;

  /// No description provided for @revisionLimit.
  ///
  /// In fr, this message translates to:
  /// **'PDF de 5 Mo maximum.'**
  String get revisionLimit;

  /// No description provided for @revisionExercises.
  ///
  /// In fr, this message translates to:
  /// **'Exercices à partir du cours'**
  String get revisionExercises;

  /// No description provided for @revisionPdfInfo.
  ///
  /// In fr, this message translates to:
  /// **'PDF texte · 5 Mo et 100 pages maximum. Le serveur conserve les exercices et leurs corrigés. L’import standard reste local.'**
  String get revisionPdfInfo;

  /// No description provided for @revisionFirst.
  ///
  /// In fr, this message translates to:
  /// **'Ajoute d’abord un module.'**
  String get revisionFirst;

  /// No description provided for @revisionImport.
  ///
  /// In fr, this message translates to:
  /// **'Importer un PDF'**
  String get revisionImport;

  /// No description provided for @revisionDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Mode IA désactivé sur le serveur.'**
  String get revisionDisabled;

  /// No description provided for @revisionQuiz.
  ///
  /// In fr, this message translates to:
  /// **'Quiz'**
  String get revisionQuiz;

  /// No description provided for @revisionFlash.
  ///
  /// In fr, this message translates to:
  /// **'Flashcards'**
  String get revisionFlash;

  /// No description provided for @revisionMock.
  ///
  /// In fr, this message translates to:
  /// **'Examen blanc'**
  String get revisionMock;

  /// No description provided for @revisionAdvice.
  ///
  /// In fr, this message translates to:
  /// **'Conseil personnalisé'**
  String get revisionAdvice;

  /// No description provided for @revisionSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer à Gemini les temps de travail, le nombre de tentatives, le taux de réussite, la moyenne la plus faible et le délai avant examen ? Aucun nom ni contenu du PDF ne sera envoyé.'**
  String get revisionSend;

  /// No description provided for @revisionAsk.
  ///
  /// In fr, this message translates to:
  /// **'Demander'**
  String get revisionAsk;

  /// No description provided for @revisionSummary.
  ///
  /// In fr, this message translates to:
  /// **'Bilan des 7 derniers jours'**
  String get revisionSummary;

  /// No description provided for @revisionNextAction.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine action'**
  String get revisionNextAction;

  /// No description provided for @revisionNeedData.
  ///
  /// In fr, this message translates to:
  /// **'Ajoute des notes ou un examen pour obtenir une priorité.'**
  String get revisionNeedData;

  /// No description provided for @revisionMistakes.
  ///
  /// In fr, this message translates to:
  /// **'Reprends tes erreurs avec les flashcards avant un nouvel essai.'**
  String get revisionMistakes;

  /// No description provided for @revisionCoachAi.
  ///
  /// In fr, this message translates to:
  /// **'Conseil IA · Gemini'**
  String get revisionCoachAi;

  /// No description provided for @revisionResults.
  ///
  /// In fr, this message translates to:
  /// **'Derniers résultats'**
  String get revisionResults;

  /// No description provided for @revisionNoResults.
  ///
  /// In fr, this message translates to:
  /// **'Tes quiz et examens blancs apparaîtront ici.'**
  String get revisionNoResults;

  /// No description provided for @revisionAgenda.
  ///
  /// In fr, this message translates to:
  /// **'Agenda'**
  String get revisionAgenda;

  /// No description provided for @revisionPlanning.
  ///
  /// In fr, this message translates to:
  /// **'Planning'**
  String get revisionPlanning;

  /// No description provided for @revisionPdf.
  ///
  /// In fr, this message translates to:
  /// **'Cours PDF'**
  String get revisionPdf;

  /// No description provided for @revisionCoach.
  ///
  /// In fr, this message translates to:
  /// **'Coach'**
  String get revisionCoach;

  /// No description provided for @revisionBreak.
  ///
  /// In fr, this message translates to:
  /// **'Pause · {minutes} min'**
  String revisionBreak(int minutes);

  /// No description provided for @revisionFocus.
  ///
  /// In fr, this message translates to:
  /// **'Concentration · {minutes} min'**
  String revisionFocus(int minutes);

  /// No description provided for @revisionBreakEnd.
  ///
  /// In fr, this message translates to:
  /// **'Pause terminée'**
  String get revisionBreakEnd;

  /// No description provided for @revisionFocusEnd.
  ///
  /// In fr, this message translates to:
  /// **'Séance terminée'**
  String get revisionFocusEnd;

  /// No description provided for @revisionPause.
  ///
  /// In fr, this message translates to:
  /// **'Suspendre'**
  String get revisionPause;

  /// No description provided for @revisionResume.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre'**
  String get revisionResume;

  /// No description provided for @revisionNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle séance'**
  String get revisionNew;

  /// No description provided for @revisionRetrySave.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer l’enregistrement'**
  String get revisionRetrySave;

  /// No description provided for @revisionStop.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter le cycle'**
  String get revisionStop;

  /// No description provided for @revisionNative.
  ///
  /// In fr, this message translates to:
  /// **'Le minuteur continue sur Android. Rouvre le planning pour retrouver ta séance.'**
  String get revisionNative;

  /// No description provided for @revisionOpen.
  ///
  /// In fr, this message translates to:
  /// **'Garde cet écran ouvert pour terminer la séance.'**
  String get revisionOpen;

  /// No description provided for @revisionSaved.
  ///
  /// In fr, this message translates to:
  /// **'Résultat enregistré dans le coach'**
  String get revisionSaved;

  /// No description provided for @revisionFinish.
  ///
  /// In fr, this message translates to:
  /// **'Terminer'**
  String get revisionFinish;

  /// No description provided for @revisionRetry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get revisionRetry;

  /// No description provided for @revisionTime.
  ///
  /// In fr, this message translates to:
  /// **'1 min par question en moyenne. Correction à la fin.'**
  String get revisionTime;

  /// No description provided for @revisionFlip.
  ///
  /// In fr, this message translates to:
  /// **'Retourner la carte'**
  String get revisionFlip;

  /// No description provided for @revisionCorrect.
  ///
  /// In fr, this message translates to:
  /// **'Bonne réponse !'**
  String get revisionCorrect;

  /// No description provided for @revisionPrevious.
  ///
  /// In fr, this message translates to:
  /// **'Précédente'**
  String get revisionPrevious;

  /// No description provided for @revisionNext.
  ///
  /// In fr, this message translates to:
  /// **'Suivante'**
  String get revisionNext;

  /// No description provided for @revisionFailure.
  ///
  /// In fr, this message translates to:
  /// **'Action impossible. Vérifie la connexion et les données saisies.'**
  String get revisionFailure;

  /// No description provided for @revisionToday.
  ///
  /// In fr, this message translates to:
  /// **'Pomodoros réalisés aujourd’hui'**
  String get revisionToday;

  /// No description provided for @revisionDaily.
  ///
  /// In fr, this message translates to:
  /// **'min par jour'**
  String get revisionDaily;

  /// No description provided for @revisionOn.
  ///
  /// In fr, this message translates to:
  /// **'examen le'**
  String get revisionOn;

  /// No description provided for @revisionCards.
  ///
  /// In fr, this message translates to:
  /// **'fiches'**
  String get revisionCards;

  /// No description provided for @revisionMinutes.
  ///
  /// In fr, this message translates to:
  /// **'min'**
  String get revisionMinutes;

  /// No description provided for @revisionVs.
  ///
  /// In fr, this message translates to:
  /// **'min par rapport aux 7 jours précédents'**
  String get revisionVs;

  /// No description provided for @revisionRate.
  ///
  /// In fr, this message translates to:
  /// **'de réussite'**
  String get revisionRate;

  /// No description provided for @revisionTries.
  ///
  /// In fr, this message translates to:
  /// **'essais'**
  String get revisionTries;

  /// No description provided for @revisionWeak.
  ///
  /// In fr, this message translates to:
  /// **'À renforcer'**
  String get revisionWeak;

  /// No description provided for @revisionReview.
  ///
  /// In fr, this message translates to:
  /// **'Revoir'**
  String get revisionReview;

  /// No description provided for @revisionRecorded.
  ///
  /// In fr, this message translates to:
  /// **'séance(s) enregistrée(s)'**
  String get revisionRecorded;

  /// No description provided for @revisionYour.
  ///
  /// In fr, this message translates to:
  /// **'Ta réponse'**
  String get revisionYour;

  /// No description provided for @revisionSolution.
  ///
  /// In fr, this message translates to:
  /// **'Correction'**
  String get revisionSolution;

  /// No description provided for @revisionPage.
  ///
  /// In fr, this message translates to:
  /// **'Page'**
  String get revisionPage;

  /// No description provided for @revisionExpected.
  ///
  /// In fr, this message translates to:
  /// **'Réponse attendue'**
  String get revisionExpected;

  /// No description provided for @workLength.
  ///
  /// In fr, this message translates to:
  /// **'Durée de concentration'**
  String get workLength;

  /// No description provided for @breakLength.
  ///
  /// In fr, this message translates to:
  /// **'Durée de pause'**
  String get breakLength;

  /// No description provided for @reviewAgain.
  ///
  /// In fr, this message translates to:
  /// **'À revoir demain'**
  String get reviewAgain;

  /// No description provided for @reviewKnown.
  ///
  /// In fr, this message translates to:
  /// **'Je savais'**
  String get reviewKnown;

  /// No description provided for @reviewDone.
  ///
  /// In fr, this message translates to:
  /// **'Révision terminée. Prochaine fiche le'**
  String get reviewDone;

  /// No description provided for @aiEstimateBasis.
  ///
  /// In fr, this message translates to:
  /// **'Le modèle utilise la dernière note, la moyenne précédente et le rang de l’évaluation. Avec peu de notes ou un changement de difficulté, l’estimation peut être peu fiable.'**
  String get aiEstimateBasis;

  /// No description provided for @revisionCascade.
  ///
  /// In fr, this message translates to:
  /// **'Les examens, fiches et résultats d’entraînement associés seront aussi supprimés.'**
  String get revisionCascade;

  /// No description provided for @timerRemaining.
  ///
  /// In fr, this message translates to:
  /// **'Temps restant'**
  String get timerRemaining;

  /// No description provided for @revisionDeleteCounts.
  ///
  /// In fr, this message translates to:
  /// **'Suppression définitive de {exams} examen(s), {decks} paquet(s) de fiches et {attempts} tentative(s).'**
  String revisionDeleteCounts(int exams, int decks, int attempts);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
