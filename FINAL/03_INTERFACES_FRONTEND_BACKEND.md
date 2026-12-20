# 03 · Les 13 interfaces de AI Learning Dashboard

**Fiche de révision pour la soutenance ENIAD** · 12 écrans et une fenêtre de conversation, Orion. Les formulaires ouverts dans un écran sont inclus dans celui-ci.

**Frontend** — Flutter affiche les écrans, recueille les actions et actualise les données.  
**Backend** — FastAPI vérifie le compte, applique les règles, interroge SQLite et renvoie les résultats en JSON.

La [navigation dans main.dart](../frontend/ai_learning_dashboard/lib/main.dart) relie les six onglets principaux aux écrans secondaires. Les liens Flutter et FastAPI ci-dessous ouvrent le code correspondant.

## Accès au compte

### 1. Connexion

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/login_screen.dart) — `_submit()` valide les identifiants. `AuthController.login()` enregistre le jeton reçu et la navigation affiche le Dashboard.
- [FastAPI](../backend/app/api/auth.py) — `POST /auth/login` vérifie le mot de passe et renvoie un JWT. À la réouverture, `GET /auth/me` vérifie la session.

### 2. Inscription

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/register_screen.dart) — `_submit()` transmet le nom, l’e-mail et le mot de passe. Après confirmation, Flutter revient à la connexion.
- [FastAPI](../backend/app/api/auth.py) — `POST /auth/register` contrôle l’adresse, hache le mot de passe et crée le compte, le profil et les préférences. Une adresse déjà utilisée donne une erreur 409.

## Les six onglets principaux

### 3. Tableau de bord

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/dashboard_screen.dart) — `loadDashboard()` charge la synthèse. Les cartes affichent les moyennes, le temps et les séances récentes. Un formulaire permet d’ajouter une note.
- [FastAPI](../backend/app/api/dashboard.py) — `GET /dashboard/` calcule la moyenne pondérée des modules notés et additionne les durées des séances. `POST /assessments/` enregistre une nouvelle évaluation.

### 4. Mes modules

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/modules_screen.dart) — `loadModules()` récupère la liste et `updateSearchQuery()` la filtre à la saisie. Des formulaires permettent d’ajouter ou de modifier une matière.
- [FastAPI](../backend/app/api/modules.py) — `GET` et `POST /modules/` listent et créent les modules. `PUT` et `DELETE /modules/{id}` les modifient ou les suppriment. Le service vérifie les doublons de nom ou de code par compte.

### 5. Séances de révision

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/study_sessions_screen.dart) — L’écran affiche les séances et leur durée. L’étudiant peut enregistrer du temps de travail et ouvrir les rappels.
- [FastAPI](../backend/app/api/study_sessions.py) — `/study-sessions/` et `/study-sessions/{id}` gèrent les séances du compte. Une séance peut être indépendante ou liée à une évaluation.

### 6. Statistiques

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/statistics_screen.dart) — `fetchStatistics()` applique les filtres de dates et de module. Flutter trace les graphiques et prépare les exports PDF et CSV.
- [FastAPI](../backend/app/api/statistics.py) — `GET /statistics/` fournit la synthèse filtrée. `/statistics/modules` et `/statistics/modules/{id}` donnent les résultats par matière.

### 7. Accueil Intelligence artificielle

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/ai_home.dart) — Les boutons `onChat`, `onRecommendations` et `onInsights` ouvrent Orion, les conseils ou les analyses.
- Aucune route dédiée — Cet écran sert à naviguer. Chaque destination charge ses propres données.

### 8. Profil et paramètres

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/settings_screen.dart) — `SettingsController.load()` récupère les informations du compte. L’étudiant peut modifier son profil, sa photo, la langue, le thème et les notifications.
- [FastAPI](../backend/app/api/profile.py) — `/profile/` gère le profil, `POST /profile/avatar` reçoit la photo et [`/preferences/`](../backend/app/api/preferences.py) conserve les préférences.

## Les cinq interfaces secondaires

### 9. Détails d’un module

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/module_details_screen.dart) — `loadModule()` affiche l’historique et la courbe. `createAssessment()`, `updateAssessment()` et `deleteAssessment()` déclenchent un rechargement après succès.
- [FastAPI](../backend/app/api/assessments.py) — `GET /modules/{id}` et `GET /assessments/?module_id={id}` alimentent l’écran. Les écritures sur les évaluations synchronisent la séance liée sans doubler les minutes.

### 10. Recommandations pédagogiques

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/recommendations_screen.dart) — `load()` récupère les conseils. `selectModule()` et `selectDateRange()` changent la sélection. Chaque carte indique la priorité, les motifs et l’action proposée.
- [FastAPI](../backend/app/api/recommendations.py) — `GET /recommendations/` ou `/recommendations/{id}` applique les règles. Une moyenne sous 12/20 entraîne une priorité forte. Une baisse peut aussi déclencher un conseil.

### 11. Mes analyses intelligentes

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/ai_insights_screen.dart) — `fetchInsights()` charge les analyses. `selectModule()` permet de consulter l’estimation d’une matière et l’écran indique si les données sont insuffisantes.
- [FastAPI](../backend/app/api/ai.py) — `GET /ai/insights` regroupe les observations, les classifications, les estimations et les groupes K-Means. `GET /ai/predict/{id}` estime la prochaine note.

### 12. Assistant Orion

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/assistant_chat_sheet.dart) — Une fenêtre de conversation permet d’écrire une question, de choisir un mode et de joindre des documents. `ChatRepository.send()` transmet le message.
- [FastAPI](../backend/app/api/chat.py) — `POST /chat/conversations/{id}/messages` traite la question selon le mode. Le serveur peut consulter les données du compte, rechercher des extraits documentaires avec le RAG ou interroger Gemini.

### 13. Rappels de révision

- [Flutter](../frontend/ai_learning_dashboard/lib/screens/study_reminders_screen.dart) — `_add()` demande une date et une heure. Le [service de rappels](../frontend/ai_learning_dashboard/lib/services/study_reminder_service.dart) programme, liste et annule les notifications avec `schedule()`, `pending()` et `cancel()`.
- Aucune route dédiée — Android ou iOS gère la notification sur le téléphone. Un rappel programmé peut se déclencher sans FastAPI et n’ajoute aucune minute au temps étudié.

## Exemple à présenter au jury

> « Quand je corrige une note de Dart de 8 à 17, Flutter envoie la modification à FastAPI. Le serveur valide la note et l’enregistre. Les détails se rechargent, puis le Dashboard et les recommandations se mettent à jour quand je les consulte. Avec les notes 14, 11 et 17, la moyenne passe de 11 à 14 et la tendance de −3 à +6. La durée reste identique puisque je n’ai changé que la note. »

**Pour approfondir** — [Authentification Flutter](01_LOGIN_INSCRIPTION_FRONTEND.md) · [Authentification FastAPI](02_LOGIN_INSCRIPTION_BACKEND.md) · [Guide IA et Orion](../GUIDE_PRESENTATION_IA.md).
