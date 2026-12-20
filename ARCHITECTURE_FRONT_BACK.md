# AI Learning Dashboard — Architecture et communication entre Flutter et FastAPI

**Comment une action sur le téléphone devient-elle une donnée enregistrée ?** Flutter transforme la saisie en requête HTTP. FastAPI identifie l’étudiant, valide la demande et appelle le code métier. Pour les données scolaires, SQLAlchemy traduit les opérations Python en SQL et SQLite les exécute. La réponse revient en JSON et Flutter met à jour l’écran.

Ce document suit le code du dépôt. Les identifiants, dates et valeurs JSON des exemples sont fictifs. Les schémas Mermaid se lisent dans un aperçu Markdown compatible.

[Vue générale](#1-vue-générale) · [Flutter](#2-flutter) · [FastAPI](#3-fastapi) · [Connexion](#4-connexion) · [Séances](#5-séances) · [Dashboard](#6-dashboard) · [IA](#7-ia) · [Stockage](#8-stockage) · [Routes](#9-routes) · [Diagnostic](#10-diagnostic)

## 1. Vue générale

```mermaid
flowchart TB
  subgraph Client["Téléphone, navigateur ou ordinateur"]
    UI["Écrans et widgets Flutter"] <--> State["Contrôleurs ou état du widget"]
    State <--> Repo["Repositories Dart"]
    Repo <--> API["Services API Dart"]
    API <--> HTTP["ApiClient"]
    Repo <-->|ChatRepository| HTTP
    HTTP <--> Cache["Cache de lecture sécurisé"]
    Auth["AuthController"] <--> Token["Jeton JWT sécurisé"]
    Auth --> HTTP
  end
  HTTP <-->|"HTTP • JSON ou multipart"| Routes
  subgraph Server["Serveur Python"]
    Routes["Routes FastAPI"] --> Guard["Validation Pydantic et identité"]
    Guard --> Biz["Services métier"]
    Guard --> ML["Prédictions ML"]
    Guard --> Chat["Orchestration du chat"]
    Biz <--> ORM["Session SQLAlchemy"]
    ML <--> ORM
    Chat --> Academic["Questions scolaires"]
    Academic --> ORM
    ORM <--> DB[("learning.db")]
    Chat <--> History[("learning.chat.sqlite3")]
  end
  Chat <-->|"Selon le mode et la configuration"| Gemini["Gemini"]
```

Les flèches représentent les principales dépendances. Une réponse HTTP revient toujours au client qui a lancé la requête. Les écrans ne manipulent aucun fichier SQLite du serveur.

**Deux sens du mot service.** Dans Flutter, `StudySessionApiService` prépare un appel HTTP. Dans Python, `study_session_service.py` décide si l’opération est permise et modifie les enregistrements. Le contrat commun est la méthode HTTP, l’URL, les champs échangés et le code de réponse.

## 2. Flutter

Le point d’entrée [main.dart](frontend/ai_learning_dashboard/lib/main.dart) assemble les dépendances. `AiLearningDashboardApp` gère l’accès à l’application. `_AppNavigationShell` organise six destinations dans un `MotionIndexedStack`. Sur écran étroit, la navigation est en bas. Sur grand écran, elle passe dans une barre latérale.

| Composant dans [lib](frontend/ai_learning_dashboard/lib) | Responsabilité | Exemple |
|---|---|---|
| `screens/` et `widgets/` | Afficher les données, collecter les actions et présenter les erreurs | `StudySessionsScreen`, `AppBottomNav` |
| `controllers/` | Gérer l’état, lancer les opérations et avertir les widgets avec `notifyListeners()` | `DashboardController`, `StudySessionsController` |
| `services/` | Fournir aux écrans une interface de données et coordonner les appels | `DashboardRepository` et son implémentation `FastApiDashboardRepository` |
| `data/services/` | Choisir le chemin HTTP et convertir le JSON reçu | `DashboardApiService`, `ModuleApiService` |
| `models/api/` | Définir les objets Dart qui correspondent aux réponses réseau | `DashboardModel`, `StudySessionModel` |
| `models/` | Regrouper les données utiles à un écran | `AiInsightsSnapshot` |
| `core/network/` | Centraliser les en-têtes, délais, erreurs et lectures en cache | `ApiClient`, `SessionReadCache` |
| `theme/` et `l10n/` | Fournir les styles, couleurs et traductions | `AppTheme` et ressources FR, EN, AR |

**Exemple de mise à jour.** Le contrôleur des séances charge les modules et les séances avec `Future.wait`. Il avertit l’interface au début et à la fin du chargement. Un identifiant de requête permet d’écarter une ancienne réponse si une nouvelle lecture a entre-temps été lancée. Après une écriture réussie, il recharge la liste avec le filtre courant.

**Variantes.** Le chat gère son état dans `AssistantChatSheet`. Son `ChatRepository` appelle directement `ApiClient` et traite des listes et dictionnaires JSON. Les statistiques passent par `FastApiStatisticsRepository`, qui demande les indicateurs globaux, les modules disponibles et, selon la sélection, le détail d’un module.

### Adresse du serveur

[ApiConfig](frontend/ai_learning_dashboard/lib/core/config/api_config.dart) résout l’adresse dans cet ordre.

| Environnement | Adresse |
|---|---|
| `API_BASE_URL` fourni à la compilation | La valeur fournie est prioritaire |
| Android sans surcharge | `http://10.0.2.2:8000`, prévu pour joindre le PC depuis l’émulateur Android |
| Web et autres plateformes sans surcharge | `http://127.0.0.1:8000`, sur la machine où le client s’exécute |

Sur un téléphone physique, utiliser l’adresse réseau du PC qui héberge FastAPI. Exemple depuis `frontend/ai_learning_dashboard/` avec une adresse fictive à remplacer.

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000
```

Le serveur doit être joignable depuis le téléphone. Ces adresses HTTP servent au développement local. Utiliser HTTPS pour un déploiement qui transporte les jetons et les données personnelles.

## 3. FastAPI

Au démarrage, [main.py](backend/app/main.py) appelle `init_db()` dans le cycle de vie de FastAPI. Il monte les routeurs et déclare des gestionnaires d’exceptions. Chaque route indique ses paramètres et les dépendances nécessaires.

| Composant dans [app](backend/app) | Question traitée | Exemple |
|---|---|---|
| `api/` | Quelle fonction reçoit cette méthode et cette URL ? | `api/study_sessions.py` |
| `core/` | Qui est connecté et quelle configuration utiliser ? | `security.py`, `config.py` |
| `schemas/` | Quels champs sont valides en entrée et renvoyés en sortie ? | `StudySessionCreate`, `StudySessionResponse` |
| `services/` | Quelles règles appliquer et quelles données lire ou écrire ? | `study_session_service.py` |
| `models/` | À quelles colonnes, tables et relations correspondent les objets Python ? | `StudySession`, `Module`, `Assessment` |
| `database/` | Comment initialiser la base et obtenir une session SQLAlchemy ? | `init_db.py`, `connection.py` |
| `ml/prediction/` | Comment charger, entraîner ou appliquer les modèles ? | `ml_service.py` |

**Trois objets pour une même séance.** Le modèle Dart transporte les valeurs côté client. Le schéma Pydantic vérifie les données à la frontière HTTP. La classe ORM SQLAlchemy représente une ligne de `study_sessions`. SQLite conserve cette ligne sur le disque du serveur. Cette séparation permet notamment de ne jamais demander à Flutter de fournir le propriétaire de la séance.

`Depends(get_current_user)` résout l’utilisateur à partir du jeton. `Depends(get_db)` fournit la session de base de données de la requête. La session SQLAlchemy est une unité de travail pour les requêtes SQL. La session de connexion de l’étudiant peut durer de nombreuses requêtes HTTP.

## 4. Connexion

```mermaid
sequenceDiagram
  actor E as Étudiant
  participant F as Flutter / AuthController
  participant S as Stockage sécurisé
  participant A as FastAPI / auth
  participant B as Base scolaire
  E->>F: Saisir e-mail et mot de passe
  F->>A: POST /auth/login
  A->>B: Rechercher le compte
  B-->>A: Compte et empreinte du mot de passe
  A->>A: Vérifier les identifiants et signer le JWT
  A-->>F: access_token, token_type, expires_in, user
  F->>S: Sauvegarder le jeton et mettre le profil en cache
  F->>A: GET /dashboard/ avec Bearer JWT
  A->>A: Vérifier le JWT et identifier le compte
  A->>B: Lire les données de cet utilisateur
  B-->>A: Résultats
  A-->>F: DashboardResponse en JSON
```

- **Inscription.** `POST /auth/register` reçoit `full_name`, `email` et `password`. La connexion utilise `email` et `password`.
- **Appels suivants.** Le client ajoute `Authorization: Bearer <jeton>` aux requêtes authentifiées. Le serveur résout `user.id`. Les services vérifient aussi l’appartenance des ressources demandées.
- **Redémarrage.** [AuthController](frontend/ai_learning_dashboard/lib/controllers/auth_controller.dart) relit le jeton et interroge `GET /auth/me`. En cas de panne réseau, une réponse en cache peut être utilisée. Elle ne constitue pas une nouvelle validation du jeton par le serveur.
- **Fin de session.** Le client traite un `401` pour le jeton encore actif. La déconnexion nettoie le jeton et le cache associé.

Code à suivre dans [AuthService](frontend/ai_learning_dashboard/lib/data/services/auth_service.dart), [ApiClient](frontend/ai_learning_dashboard/lib/core/network/api_client.dart), [les routes d’authentification](backend/app/api/auth.py) et [security.py](backend/app/core/security.py).

## 5. Séances

### Créer une révision de 90 minutes

```mermaid
sequenceDiagram
  actor E as Étudiant
  participant V as StudySessionsScreen
  participant C as StudySessionsController
  participant R as FastApiStudySessionsRepository
  participant H as StudySessionApiService et ApiClient
  participant A as FastAPI
  participant S as study_session_service
  participant D as SQLAlchemy et SQLite
  E->>V: Valider la séance
  V->>C: Transmettre le formulaire
  C->>R: Créer la séance
  R->>H: createStudySession(input)
  H->>A: POST /study-sessions/ avec JWT et JSON
  A->>A: Résoudre le compte et valider StudySessionCreate
  A->>S: create_study_session(db, session_data, user.id)
  S->>D: Chercher le module par id et user_id
  alt Module accessible
    S->>D: add, commit, refresh
    D-->>S: Séance enregistrée avec id
    S-->>A: Objet StudySession
    A-->>H: 201 et StudySessionResponse
    H-->>R: StudySessionModel.fromJson
    R-->>C: Création réussie
    C->>R: Recharger les séances du filtre courant
    R->>H: GET /study-sessions/
    H->>A: Lecture avec module_id si sélectionné
    A-->>H: Liste triée par date décroissante
    H-->>R: Liste décodée
    R-->>C: Séances actualisées
    C-->>V: notifyListeners()
  else Module absent ou appartenant à un autre compte
    S-->>A: StudySessionModuleNotFoundError
    A-->>H: 404
    H-->>R: Erreur API
    R-->>C: Erreur du repository
    C-->>V: Afficher le problème
  end
```

**Requête** envoyée à `POST /study-sessions/` avec `Content-Type: application/json` et le jeton.

```json
{
  "module_id": 7,
  "title": "Régression linéaire",
  "session_date": "2026-12-10",
  "duration_minutes": 90,
  "description": "Exercices du chapitre 3"
}
```

**Réponse possible** après validation, en supposant que le module 7 appartient au compte.

```json
{
  "id": 42,
  "module_id": 7,
  "title": "Régression linéaire",
  "session_date": "2026-12-10",
  "duration_minutes": 90,
  "description": "Exercices du chapitre 3",
  "created_at": "2026-12-10T16:30:00",
  "assessment_id": null
}
```

1. **Validation.** Le titre doit rester non vide après suppression des espaces. Le module et la durée doivent être des entiers strictement positifs. Une durée de zéro entraîne un `422` avant l’appel du service.
2. **Autorisation.** La recherche combine `Module.id == session_data.module_id` et `Module.user_id == user_id`. Un identifiant existant ne donne donc pas accès aux modules des autres comptes.
3. **Transaction.** `db.add()` prépare la nouvelle entité, `db.commit()` valide l’écriture et `db.refresh()` relit la ligne. En cas d’erreur SQLAlchemy, le service appelle `rollback()` pour annuler la transaction encore ouverte. Une écriture déjà validée reste enregistrée.
4. **Retour.** Pydantic lit les attributs ORM et sélectionne les champs de réponse. Flutter convertit le JSON en modèle Dart. Ici, `assessment_id: null` indique une séance indépendante.

**Parcours du code** — [contrôleur](frontend/ai_learning_dashboard/lib/controllers/study_sessions_controller.dart) → [repository](frontend/ai_learning_dashboard/lib/services/study_sessions_repository.dart) → [service HTTP](frontend/ai_learning_dashboard/lib/data/services/study_session_api_service.dart) → [route](backend/app/api/study_sessions.py) → [schémas](backend/app/schemas/study_session.py) → [service métier](backend/app/services/study_session_service.py).

### Quand une évaluation modifie aussi les séances

Une évaluation envoyée à `POST /assessments/` contient notamment `title`, `module_id`, `score`, `assessment_date` et `study_duration`. Le [service des évaluations](backend/app/services/assessment_service.py) synchronise la séance liée dans la même opération d’écriture.

| Action sur l’évaluation | Effet sur les séances |
|---|---|
| Création avec `study_duration > 0` | Création d’une séance portant l’`assessment_id` de l’évaluation |
| Modification avec durée positive | Mise à jour de la séance liée ou création si elle manque |
| Durée ramenée à zéro | Suppression de la séance liée si elle existe |
| Suppression de l’évaluation | Suppression de sa séance liée |

Ainsi, pour une note saisie avec 90 minutes de préparation, Flutter n’a pas à envoyer un second `POST /study-sessions/`. Une deuxième séance manuelle pour le même travail ajouterait du temps en double.

## 6. Dashboard

Lorsque l’étudiant revient à l’accueil, le tableau de bord peut être rechargé. La lecture principale passe par `DashboardController` → `FastApiDashboardRepository.fetchDashboard()` → `DashboardApiService.getDashboard()` → `GET /dashboard/`.

```mermaid
flowchart LR
  A["GET /dashboard/"] --> B["get_dashboard_data(db, user.id)"]
  B --> C["get_general_statistics"]
  B --> D["Jointure séances et modules"]
  C --> E["Totaux, moyennes et évolution"]
  C --> F["5 dernières évaluations"]
  D --> G["5 dernières séances"]
  E --> H["DashboardResponse"]
  F --> H
  G --> H
  H --> I["DashboardModel puis widgets"]
```

Le [service du dashboard](backend/app/services/dashboard_service.py) trie les évaluations par date puis identifiant décroissants. Pour les séances, il joint les modules afin de fournir leur nom et filtre les deux tables par utilisateur. Il expose la durée en minutes, en heures décimales et sous forme lisible. Ainsi 90 minutes correspondent à 1,5 heure ou `1 h 30 min`.

**Statistiques.** L’écran dédié charge les indicateurs globaux et les modules, puis les statistiques du module sélectionné si nécessaire. Il peut donc émettre plusieurs requêtes pour une seule interaction. Voir [FastApiStatisticsRepository](frontend/ai_learning_dashboard/lib/services/fast_api_statistics_repository.dart).

**Recommandations.** Le [service de recommandations](backend/app/services/recommendation_service.py) valide la période, exploite les statistiques par module, applique ses règles et construit une synthèse. Consulter les recommandations ne nécessite pas d’envoyer une question au chatbot.

## 7. IA

L’onglet [AiHome](frontend/ai_learning_dashboard/lib/screens/ai_home.dart) donne accès à trois parcours. Le bouton principal ouvre le chat. Les suggestions préremplissent une question modifiable sans l’envoyer. Les boutons de la barre supérieure ouvrent les recommandations et les analyses avancées.

### Chat pédagogique

```mermaid
sequenceDiagram
  participant U as AssistantChatSheet
  participant R as ChatRepository
  participant A as FastAPI /chat
  participant H as SQLite du chat
  participant B as Données scolaires
  participant G as Gemini
  U->>R: Ouvrir ou reprendre une conversation
  R->>A: GET /chat/conversations
  opt Nouvelle discussion
    R->>A: POST /chat/conversations
    A-->>R: Identifiant de conversation
  end
  U->>R: Envoyer la question confirmée
  R->>A: POST /chat/conversations/{key}/messages
  A->>H: Vérifier la conversation et lire le contexte
  A->>A: Déterminer le mode effectif
  alt Question scolaire
    A->>B: answer_academic(db, user, question)
    B-->>A: Résultat calculé localement
  else Question générale
    A->>G: Question et historique général éventuel
    G-->>A: Réponse du fournisseur
  else Document ou hybride
    A->>H: Sélectionner les passages pertinents
    opt Hybride
      A->>B: Calculer aussi la réponse scolaire
    end
    opt Document seul et envoi distant autorisé avec extraits
      A->>G: Question et extraits sélectionnés
      G-->>A: Réponse avec références
    end
  end
  A->>H: Enregistrer les messages et les sources
  A-->>R: 201 avec contenu, mode et sources
  R-->>U: Envoi terminé
  U->>R: Relire la conversation
  R->>A: GET /chat/conversations/{key}
  A-->>U: Historique actualisé via le repository
```

Exemple de corps envoyé par [ChatRepository.send](frontend/ai_learning_dashboard/lib/services/chat_repository.dart).

```json
{
  "question": "Combien de temps ai-je révisé cette semaine ?",
  "mode": "auto"
}
```

Le [routeur du chat](backend/app/api/chat.py) tient compte de la question, du mode demandé et des documents disponibles. Le mode renvoyé peut donc différer de `auto`.

| Mode effectif | Source de la réponse | Communication externe |
|---|---|---|
| `student` | [chat_academic.py](backend/app/services/chat_academic.py) utilise le compte et les données scolaires | Calcul local au backend |
| `general` | [chat_provider.py](backend/app/services/chat_provider.py) prépare la requête au fournisseur | Gemini peut recevoir la question et l’historique général |
| `document` | [chat_documents.py](backend/app/services/chat_documents.py) recherche des passages dans les documents de la conversation | Extraits locaux par défaut. L’envoi d’extraits à Gemini nécessite `CHAT_ALLOW_REMOTE_DOCUMENTS=1` |
| `hybrid` | Résultat scolaire et passages documentaires | Traitement local au backend, y compris les extraits |

L’import utilise `multipart/form-data` avec le champ `file`. Le backend conserve des passages associés au document. Lors d’une question, il sélectionne des extraits et joint les références à la réponse. Sans passage pertinent, l’API peut demander à l’étudiant de préciser sa question. La configuration Gemini reste côté serveur.

### Analyses avancées

[FastApiAiInsightsRepository](frontend/ai_learning_dashboard/lib/services/fast_api_ai_insights_repository.dart) appelle successivement `/ai/status`, `/ai/insights`, `/ai/decision-tree` et `/ai/clusters`. Il assemble les quatre réponses dans `AiInsightsSnapshot`. [AiInsightsController](frontend/ai_learning_dashboard/lib/controllers/ai_insights_controller.dart) gère aussi les modules, la prédiction demandée et l’état de l’entraînement.

| Traitement | Entrée et résultat attendu |
|---|---|
| Arbre de décision | À partir des indicateurs d’un module, propose une priorité de révision |
| Régression linéaire | Pour le module choisi, estime une prochaine note si la prédiction est disponible |
| K-means | Regroupe des modules selon leurs caractéristiques |
| Entraînement | `POST /ai/train` lance explicitement le traitement puis le contrôleur recharge les résultats |

Le [service ML](backend/app/ml/prediction/ml_service.py) gère des artefacts `.joblib` et des modèles préentraînés OULAD en JSON. Les résultats dépendent des modèles et données disponibles. Une note prédite ne modifie pas les notes enregistrées. L’ouverture de l’accueil IA ne lance aucun entraînement.

## 8. Stockage

| Emplacement | Données | Accès |
|---|---|---|
| Appareil, `FlutterSecureStorage` | JWT sous la clé `jwt_access_token` et cache de certaines lectures | [SecureTokenStorage](frontend/ai_learning_dashboard/lib/services/token_storage.dart) et [SessionReadCache](frontend/ai_learning_dashboard/lib/core/network/session_read_cache.dart) |
| Serveur, `learning.db` par défaut | Comptes, profil, préférences, modules, évaluations et séances | [SQLAlchemy et SQLite](backend/app/database/connection.py), chemin défini par `DATABASE_PATH` |
| Serveur, `learning.chat.sqlite3` par défaut | Conversations, messages, documents et passages | [chat_storage.py](backend/app/services/chat_storage.py) utilise directement le module Python `sqlite3`. Chemin configurable avec `CHAT_DB_PATH` |
| Serveur, fichiers ML | Paramètres des modèles entraînés ou préentraînés | Service de prédiction |

### Relations des données scolaires

```mermaid
erDiagram
  users ||--o{ modules : possede
  users ||--o{ assessments : enregistre
  users ||--o{ study_sessions : effectue
  users ||--o| student_profile : renseigne
  student_profile ||--o| user_preferences : configure
  modules ||--o{ assessments : contient
  modules ||--o{ study_sessions : regroupe
  assessments |o--o| study_sessions : lie
```

Ce schéma simplifie les [modèles SQLAlchemy](backend/app/models) pour montrer les liens métier. Un étudiant peut avoir plusieurs modules. Une séance appartient à un module et peut être liée à une évaluation. Dans la base du chat, une `conversation` regroupe des `message` et des `document`. Chaque `document` peut produire plusieurs `passage`. Le serveur vérifie le propriétaire de la conversation avant de l’utiliser.

### Ce qui fonctionne hors connexion

Le client tente d’abord une requête réseau. Si la connexion échoue ou si le délai est dépassé, il cherche une réponse pour la même URL, y compris ses paramètres, dans le cache lié à l’adresse du serveur et au jeton de session.

- Lectures éligibles avec authentification — `/auth/me`, dashboard, modules, évaluations, statistiques, séances, profil, préférences et recommandations.
- La taille du cache est limitée à 20 entrées et 200 000 caractères JSON. Une vue déjà ouverte peut donc afficher une ancienne valeur ou ne plus être disponible.
- Les routes `/chat` et `/ai` sont exclues de ce mécanisme. Les créations, modifications et suppressions nécessitent le serveur. Le cache ne rejoue pas les écritures au retour du réseau.

**Conséquence pratique.** Fermer Flutter ne supprime pas les données scolaires. Sauvegarder uniquement `learning.db` ne sauvegarde ni les conversations ni les fichiers des modèles.

## 9. Routes

Chemins relatifs à `API_BASE_URL`. Les paramètres entre accolades sont remplacés par les identifiants réels. La colonne de droite suit les fichiers de [backend/app/api](backend/app/api).

| Fonction Flutter | Méthodes et chemins | Routeur Python |
|---|---|---|
| Disponibilité du serveur | `GET /`, `GET /health` | `main.py` |
| Authentification | `POST /auth/register`, `POST /auth/login`, `GET /auth/me` | `auth.py` |
| Accueil | `GET /dashboard/` | `dashboard.py` |
| Modules | `GET, POST /modules/` · `GET, PUT, DELETE /modules/{module_id}` | `modules.py` |
| Évaluations | `GET, POST /assessments/` · `GET, PUT, DELETE /assessments/{assessment_id}` | `assessments.py` |
| Révisions | `GET, POST /study-sessions/` · `GET, PUT, DELETE /study-sessions/{session_id}` | `study_sessions.py` |
| Statistiques | `GET /statistics/`, `GET /statistics/modules`, `GET /statistics/modules/{module_id}` | `statistics.py` |
| Conseils | `GET /recommendations/`, `GET /recommendations/{module_id}` | `recommendations.py` |
| Profil et photo | `GET, POST, PUT /profile/` · `POST /profile/avatar` | `profile.py` |
| Préférences | `GET, POST, PUT /preferences/` | `preferences.py` |
| Analyses | `GET /ai/status`, `GET /ai/insights`, `GET /ai/decision-tree`, `GET /ai/clusters` | `ai.py` |
| Prédiction et entraînement | `GET /ai/predict/{module_id}`, `POST /ai/train` | `ai.py` |
| Conversations | `GET, POST /chat/conversations` · `GET, PUT, PATCH, DELETE /chat/conversations/{key}` | `chat.py` |
| Messages | `POST /chat/conversations/{key}/messages` | `chat.py` |
| Documents | `POST /chat/conversations/{key}/documents` · `DELETE /chat/conversations/{key}/documents/{document_id}` | `chat.py` |

Pour filtrer une liste, Flutter ajoute des paramètres à l’URL. Par exemple, `GET /study-sessions/?module_id=7` renvoie les séances du compte courant pour ce module. À l’inverse, `GET /study-sessions/7` cherche la séance dont l’identifiant vaut 7.

## 10. Diagnostic

Le [client HTTP](frontend/ai_learning_dashboard/lib/core/network/api_client.dart) distingue erreur HTTP, problème de connexion, délai dépassé et réponse invalide. Le délai par défaut est de 15 secondes. Pour l’envoi d’une question ou l’import d’un document, le chat demande 95 secondes.

| Symptôme | Où regarder en premier | Vérification utile |
|---|---|---|
| Aucune réponse | Réseau et `ApiConfig` | Depuis l’appareil, ouvrir `/health` sur l’adresse configurée. La réponse attendue est `{"status":"ok"}`. Elle confirme que FastAPI répond. |
| `401` | Session, en-tête et `security.py` | Le jeton actuel est-il présent et encore valide ? |
| `404` sur une séance | Route, paramètre et filtre de propriété | Distinguer l’identifiant du module de celui de la séance. Vérifier le compte actif. |
| `422` | Schéma Pydantic de la route | Comparer les champs, types, dates et durées au corps JSON envoyé. |
| `429` dans le chat | Capacité de traitement de l’assistant | Le routeur refuse temporairement le traitement lorsque les travailleurs sont occupés. Réessayer plus tard. |
| `500` | Gestionnaire d’exception et journaux FastAPI | Identifier le service en échec, puis vérifier la base ou les fichiers du modèle concerné. |
| Donnée ancienne après une coupure | `SessionReadCache` et contrôleur | Rétablir la connexion et relancer la lecture avec les mêmes filtres. |
| Délai dépassé après une création | Endpoint de lecture de la ressource | Relire la liste avant de renvoyer le formulaire. L’écriture peut avoir été validée avant la coupure. |

### Parcours de vérification sur un compte de test

1. Vérifier `GET /health`, se connecter et sélectionner un module existant.
2. Noter le temps total affiché. Créer une séance indépendante de 90 minutes dans ce module.
3. Contrôler la réponse `201`, puis vérifier que l’identifiant retourné apparaît dans la liste filtrée.
4. Revenir au dashboard et vérifier que le total augmente de 90 minutes en l’absence d’autre modification.
5. Ouvrir l’onglet IA et choisir une suggestion. Le texte doit être modifiable avant envoi. Après envoi, vérifier la présence de la question et de la réponse dans la conversation rechargée.
6. Ouvrir les analyses avancées séparément. Vérifier que la simple consultation ne déclenche pas `POST /ai/train`.

Pour approfondir, consulter les [tests Flutter](frontend/ai_learning_dashboard/test), les [tests FastAPI](backend/tests) et la [documentation du chatbot](CHATBOT.md).
