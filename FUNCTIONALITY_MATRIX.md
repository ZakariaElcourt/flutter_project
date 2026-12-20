# Matrice fonctionnelle · 13 décembre 2026

COMPLETE désigne le périmètre indiqué vérifié par test, éventuellement séparé entre widget et API. PARTIAL indique une portion manquante, BUGGY une anomalie observée, MOCK des données fictives, MISSING une absence et UNTESTED une exécution non établie. Le détail par méthode et code figure dans [TEST_REPORT](TEST_REPORT.md). P0 bloque la diffusion, P1 fiabilise le cœur, P2 améliore les parcours, P3 concerne les extensions, P4 la livraison.

Chemins relatifs à frontend/ai_learning_dashboard/lib et backend/app. Dans la colonne backend, le premier nom désigne api/<nom>.py. CRUD signifie GET liste et détail, POST collection, PUT et DELETE détail. A = modules, assessments et study_sessions filtrés par utilisateur. Les références de tests abrégées désignent test/*_test.dart et tests/test_*.py.

|Fonctionnalité et fonctionnement|Frontend|Backend|Database|Tests|Statut|Problèmes et suite|Priorité|
|---|---|---|---|---|---|---|---|
|Créer son compte et recevoir un jeton|register_screen, AuthService|auth POST /auth/register|users, student_profile|auth_registration, chaîne réelle|COMPLETE|Ajouter confirmation d'adresse si ouverture publique|P1|
|Connexion et identité courante|login_screen, auth_controller|auth POST /auth/login, GET /auth/me|users|auth_navigation, sondes A/B|COMPLETE|Tester aussi expiration sur appareil|P1|
|Déconnexion, restauration et invalidation|SecureTokenStorage, ApiClient|auth /auth/me, révocation absente|stockage local, users|auth, auth_navigation|PARTIAL|Effacement local, jeton encore valide côté serveur jusqu'à expiration|P1|
|Consulter et modifier son profil|settings_screen, settings_repository|profile GET POST PUT /profile/|student_profile|profile, settings_screen|COMPLETE|Différencier identité de connexion et contact|P2|
|Choisir une photo|avatar_picker_field, avatar_image|profile POST /profile/avatar|student_profile et uploads|profile, settings_avatar, avatar_image|PARTIAL|Visibilité du média et sélecteur natif à valider|P1|
|Synthèse, progression, dernières notes|dashboard_screen, DashboardController|dashboard GET /dashboard/, modules GET /modules/|A|dashboard, widget, dashboard_responsive|COMPLETE|Dater les valeurs hors ligne|P1|
|Gérer les modules et coefficients|modules_screen, modules_repository|modules CRUD /modules/|modules|modules, modules_screen, chaîne création/lecture|COMPLETE|Clarifier les suppressions en cascade|P2|
|Consulter détail et historique|module_details_screen, module_details_repository|modules GET /modules/{id}, assessments GET /assessments/|A|module_details_screen, module_details_repository|COMPLETE|Réduire les lectures successives|P2|
|Saisir et corriger une note sur 20|module_details_controller, AssessmentApiService|assessments CRUD /assessments/|assessments, study_sessions|assessments, schemas|COMPLETE|Prévenir la double soumission manuelle|P2|
|Pondérer les moyennes par module|dashboard_models, statistics_model|dashboard et statistics, calculation_service|modules, assessments|calculations, statistics|COMPLETE|Afficher dénominateur et arrondi|P2|
|Chronométrie déclarative et séances liées|study_sessions_screen, study_sessions_controller|study_sessions CRUD /study-sessions/|A|study_sessions, calculations, study_sessions_screen|COMPLETE|Distinguer durée saisie et minuteur en direct|P2|
|Statistiques par période et module|statistics_screen, fast_api_statistics_repository|statistics GET /statistics/, /statistics/modules et /statistics/modules/{id}|A|statistics, statistics_screen|COMPLETE|Deux à trois lectures successives|P2|
|Graphiques et agrandissement|progress_chart, statistics_chart_zoom|dashboard, statistics|A|dashboard_responsive, statistics_screen|PARTIAL|Lecture vocale et gros volumes non établis|P2|
|Exporter les résultats|statistics_csv, statistics_pdf|local après lecture statistics|données chargées|statistics_csv, statistics_pdf|COMPLETE|Génération testée, ouverture native à vérifier|P2|
|Conseils selon niveau et tendance|recommendations_screen, fast_api_recommendations_repository|recommendations GET /recommendations/ et /recommendations/{id}|A|recommendations, recommendations_screen|COMPLETE|Conseils à règles, aucun apprentissage du retour|P3|
|Accéder aux outils IA|ai_home, main, ai_insights_screen|ai GET /ai/status et /ai/insights|A, artefacts|ai, ai_insights_repository|PARTIAL|Parcours complet de l'écran IA non validé sur appareil|P1|
|Entraîner par compte|ai_insights_controller, AiApiService|ai POST /ai/train|A, joblib|ai|COMPLETE|Exécution testée sur données isolées, pas de preuve de fraîcheur des fichiers réels|P2|
|Classifier un besoin de révision|fast_api_ai_insights_repository|ai GET /ai/decision-tree|A, arbre local ou OULAD|ai|PARTIAL|Accord avec règles et risque pédagogique à distinguer|P1|
|Prédire la prochaine note|AiApiService.predictNextScore|ai GET /ai/predict/{id}|assessments, modèles|ai|PARTIAL|Validité locale et incertitude à quantifier|P1|
|Regrouper les modules|AiApiService.getClusters|ai GET /ai/clusters|A, K-Means|ai|COMPLETE|Calcul vérifié, stabilité à étudier|P3|
|Historique et gestion des fils|assistant_chat_sheet, chat_repository|chat GET POST /chat/conversations, GET PUT PATCH DELETE /{key} sous cette collection|conversation, message|chat, assistant_chat, sondes|COMPLETE|Historique borné à 120 messages par fil|P2|
|Renommage web via PATCH|chat_repository, variante de contrat|chat PATCH /chat/conversations/{key}|conversation|OPTIONS 400, PATCH direct 200|BUGGY|Aligner CORS, PUT disponible|P2|
|Réponses académiques privées|assistant_chat_sheet|chat POST /chat/conversations/{key}/messages, chat_academic|A, message|chat, sonde étudiant|COMPLETE|Routage linguistique à étendre|P2|
|Dialogue général distant|assistant_markdown, chat_repository|chat même POST, chat_provider|message|chat_provider, panne 503|UNTESTED|Génération distante réelle et coût inconnus|P1|
|Importer, indexer, supprimer|assistant_chat_sheet|chat POST /chat/conversations/{key}/documents et DELETE sous /{document_id}|document, passage|chat, PDF 201, bin 422|PARTIAL|PDF texte vérifié, Office et scans non validés sur appareil|P2|
|Retrouver des extraits et consulter les références|assistant_markdown, assistant_chat_sheet|chat POST messages, chat_documents|passage, message|chat, assistant_chat, sonde PDF|COMPLETE|Recherche lexicale sensible aux paraphrases|P3|
|Synthèse et réponse générée sur document|chat_repository|chat POST messages, chat_provider|passage, message|résumé local une source|PARTIAL|Extraits locaux vérifiés, génération externe à qualifier|P3|
|Thème, langue, affichage et préférences|app_preferences_controller, display_preferences_storage, app_theme|preferences GET POST PUT /preferences/|user_preferences, stockage local|preferences, localization, theme_preferences, display_preferences|COMPLETE|Contrastes et RTL réels à mesurer|P2|
|Programmer et annuler un rappel|study_reminders_screen, study_reminder_service|planification locale|plugin Android, préférence distante|aucune livraison réelle|UNTESTED|Permissions, reprise et changement d'heure à tester|P1|
|Relire des réponses hors connexion|ApiClient, SessionReadCache|GET admissibles|cache sécurisé local|api_client, appareil absent|PARTIAL|Aucune file de synchronisation, fraîcheur non garantie|P1|
|Planifier et simuler des objectifs|aucun parcours identifié|aucun contrat identifié|absent|—|MISSING|Voir feuille de route|P2|

Aucun parcours principal classé MOCK sur les preuves disponibles. Les fixtures de test, le champ isDemoData de dashboard_models.dart et les paramètres préentraînés ne prouvent pas l'affichage de données fictives. L'origine humaine ou synthétique des lignes historiques demeure inconnue.
