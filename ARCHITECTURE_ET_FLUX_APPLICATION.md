# AI Learning Dashboard — Architecture et flux de communication

**Guide technique pour la présentation du TP de développement mobile · 13 décembre 2026**

L’étudiant utilise Flutter sur son téléphone. Le téléphone contacte FastAPI sur le PC par HTTP. FastAPI identifie l’étudiant, applique les règles métier et lit ou écrit les données dans SQLite. Le même backend exécute les analyses scikit-learn. Pour certaines questions du chatbot, il prépare un contexte et interroge Gemini. Le téléphone reçoit la réponse de FastAPI et met à jour l’écran.

## 1. Vue d’ensemble

```mermaid
flowchart TB
  subgraph Mobile["Téléphone Android"]
    UI["Écrans et widgets Flutter"]
    STATE["Contrôleurs et état des écrans"]
    REPO["Repositories et services Dart"]
    HTTP["ApiClient partagé"]
    LOCAL["Jeton, préférences et cache de session"]
    UI <--> STATE
    STATE <--> REPO
    REPO <--> HTTP
    HTTP <--> LOCAL
  end
  subgraph PC["PC de développement"]
    API["Uvicorn et FastAPI"]
    AUTH["Authentification JWT et validation Pydantic"]
    METIER["Services académiques et calculs"]
    DB[("SQLite académique")]
    ML["Prétraitement et modèles scikit-learn"]
    ART["Modèles personnels et modèles OULAD"]
    CHAT["Assistant et routage"]
    RAG["Extraction et recherche locale"]
    CDB[("SQLite du chatbot")]
    MEDIA["Fichiers des avatars"]
    API --> AUTH
    AUTH --> METIER
    AUTH --> ML
    AUTH --> CHAT
    METIER <-->|SQLAlchemy| DB
    METIER --> MEDIA
    ML --> DB
    ML --> ART
    CHAT --> METIER
    CHAT --> ML
    CHAT <--> CDB
    CHAT <--> RAG
    RAG <--> CDB
  end
  HTTP <-->|"Wi-Fi local · HTTP · JSON ou multipart"| API
  CHAT <-->|"HTTPS si autorisé"| G["API Google Gemini"]
```

Les flèches internes indiquent les dépendances logiques. FastAPI orchestre les appels au code Python dans le même serveur. Les deux bases SQLite sont des fichiers locaux. Le routeur du chat coordonne les lectures de passages et appelle les fonctions de recherche. Gemini est le seul service distant de génération représenté ici.

| Emplacement | Ce qui y est exécuté ou conservé |
|---|---|
| Téléphone | Interface, navigation, formulaires, état de session, cache limité, rappels locaux et exports |
| PC | API, authentification, accès aux données, calculs, modèles ML, extraction et recherche documentaire |
| Fichiers du PC | Deux bases SQLite, avatars, modèles personnels et artefacts partagés |
| Google Gemini | Génération à partir du message et du contexte que le backend est autorisé à transmettre |

## 2. Flutter — de l’action au réseau

Dans cette section, les chemins partent de [frontend/ai_learning_dashboard/lib](frontend/ai_learning_dashboard/lib).

| Composant | Rôle | Exemple |
|---|---|---|
| [main.dart](frontend/ai_learning_dashboard/lib/main.dart) | Assemble les dépendances, restaure la session, installe thème et langue, choisit la navigation | Écran de connexion ou espace étudiant |
| `screens/` | Affiche les données et recueille les interactions | `dashboard_screen.dart`, `module_details_screen.dart`, `assistant_chat_sheet.dart` |
| `widgets/`, `theme/`, `l10n/` | Partage les composants visuels, les styles et les traductions | Carte d’un module, courbe, navigation, français, anglais et arabe |
| `controllers/` | Coordonne chargement, réussite, erreur et actualisation | `DashboardController`, `AuthController`, `AiInsightsController` |
| `services/*repository.dart` | Expose les opérations dont l’écran a besoin et rassemble les données | Charger un tableau de bord, lire un fil ou importer un document |
| `data/services/` | Définit les appels aux routes et adapte les réponses | Authentification, modules, évaluations, profil, statistiques et IA |
| `models/api/` et `models/` | Transforme le JSON en objets Dart puis en données adaptées à l’affichage | Note, coefficient, durée, disponibilité d’une prédiction |
| [ApiClient](frontend/ai_learning_dashboard/lib/core/network/api_client.dart) | Construit l’URL, joint le jeton, envoie les requêtes, décode la réponse et signale les erreurs | GET, POST, PUT, DELETE et envoi multipart |
| `services/token_storage.dart` | Conserve le jeton dans le stockage sécurisé du téléphone | Restauration de session |
| `services/study_reminder_service.dart` | Gère les rappels sur l’appareil | Notification locale |
| `services/statistics_csv.dart` et `statistics_pdf.dart` | Préparent les exports côté mobile | Fichier de statistiques |

Le chemin varie légèrement selon l’écran. Par exemple, le chat gère son état dans `AssistantChatSheet` et passe directement par `ChatRepository`, qui utilise le client HTTP partagé.

### Connexion entre le téléphone et le PC

[ApiConfig](frontend/ai_learning_dashboard/lib/core/config/api_config.dart) lit `API_BASE_URL` à la compilation Flutter. Sur un téléphone physique, cette variable cible l’adresse LAN du PC, par exemple `http://192.168.1.20:8000` si cette adresse correspond au PC. L’adresse est illustrative. Le téléphone et le PC doivent pouvoir se joindre sur le réseau local.

- L’adresse Android par défaut `10.0.2.2:8000` vise le PC hôte depuis l’émulateur Android standard.
- Sur un téléphone physique, `127.0.0.1` désigne le téléphone lui-même.
- Le délai standard du client est de 15 secondes. L’envoi d’un message et l’import d’un document disposent de 95 secondes.
- Les objets sont échangés en JSON. Les fichiers sont transmis en `multipart/form-data`. Les requêtes protégées portent `Authorization: Bearer <jeton>`.

### Authentification et restauration de session

```mermaid
sequenceDiagram
  actor E as Étudiant
  participant F as Flutter
  participant A as FastAPI
  participant D as SQLite académique
  E->>F: Saisir les identifiants
  F->>A: POST /auth/login
  A->>D: Chercher le compte
  D-->>A: Compte et empreinte du mot de passe
  A->>A: Vérifier le mot de passe et signer un JWT
  A-->>F: Jeton d’accès
  F->>F: Stocker le jeton de façon sécurisée
  F->>A: GET /auth/me avec le jeton
  A->>A: Vérifier le JWT et résoudre le compte
  A-->>F: Utilisateur connecté
  F->>A: GET /dashboard/
  A-->>F: Indicateurs du compte
  F-->>E: Afficher le tableau de bord
```

Le JWT est un jeton signé qui permet au serveur de retrouver le compte. À la réouverture, l’application peut restaurer ce jeton. Une erreur d’authentification et une coupure réseau suivent des traitements distincts.

## 3. FastAPI — responsabilités et contrats

Les chemins partent de [backend/app](backend/app).

| Composant | Responsabilité |
|---|---|
| [main.py](backend/app/main.py) | Configure l’application, initialise la base au démarrage, enregistre les routes et traite les erreurs de validation |
| `core/config.py` | Charge les paramètres d’environnement, chemins et options du serveur |
| `core/security.py` | Hache et vérifie les mots de passe, crée et vérifie les JWT, fournit `get_current_user` |
| `api/` | Reçoit la requête, récupère les dépendances et construit la réponse HTTP |
| `schemas/` | Décrit avec Pydantic les données attendues en entrée et en sortie. Le chat définit aussi ses schémas directement dans sa route |
| `services/` | Applique les règles métier, contrôle les données du compte, réalise les calculs et orchestre l’assistant |
| `models/` | Décrit les tables et relations académiques avec SQLAlchemy |
| `database/connection.py` | Fournit les sessions de base de données via `get_db` |
| `database/init_db.py` et `backend/migrations/` | Gèrent l’initialisation du schéma académique et son évolution avec Alembic |
| `ml/` | Prépare les variables, entraîne ou charge les modèles et produit les analyses |

### Routes principales appelées par Flutter

| Fonction | Méthodes et chemins représentatifs | Réponse attendue |
|---|---|---|
| Compte | `POST /auth/register`, `POST /auth/login`, `GET /auth/me` | Jeton ou compte courant |
| Modules | `GET/POST /modules/`, `GET/PUT/DELETE /modules/{id}` | Liste ou fiche d’un module |
| Évaluations | `GET/POST /assessments/`, `GET/PUT/DELETE /assessments/{id}` | Notes et informations d’évaluation |
| Séances | `GET/POST /study-sessions/`, `GET/PUT/DELETE /study-sessions/{id}` | Séances, dates et durées |
| Accueil | `GET /dashboard/` | Synthèse académique |
| Statistiques | `GET /statistics/`, `/statistics/modules`, `/statistics/modules/{module_id}` | Agrégats et comparaisons |
| Conseils | `GET /recommendations/`, `GET /recommendations/{module_id}` | Conseils classés par priorité |
| Profil | `GET/POST/PUT /profile/`, `POST /profile/avatar` | Données de profil et référence de l’avatar |
| Préférences | `GET/POST/PUT /preferences/` | Réglages du compte |
| ML | `GET /ai/status`, `/ai/insights`, `/ai/decision-tree`, `/ai/predict/{module_id}`, `/ai/clusters` | Disponibilité, classes, estimations et groupes |
| Entraînement | `POST /ai/train` | Résultats de l’entraînement manuel |
| Conversations | `GET/POST /chat/conversations`, `GET/PUT/PATCH/DELETE /chat/conversations/{key}` | Liste, contenu, renommage ou suppression |
| Pièces jointes | `POST /chat/conversations/{key}/documents`, `DELETE /chat/conversations/{key}/documents/{document_id}` | État de l’indexation ou suppression |
| Messages | `POST /chat/conversations/{key}/messages` | Texte de réponse, mode retenu et sources |

## 4. Persistance — deux bases SQLite

### Base académique

La base académique, généralement `learning.db`, est configurée par `DATABASE_PATH`. Les relations suivantes présentent les liens utiles à la compréhension du projet.

```mermaid
erDiagram
  users ||--o| student_profile : possede
  users ||--o| user_preferences : configure
  users ||--o{ modules : etudie
  users ||--o{ assessments : enregistre
  users ||--o{ study_sessions : effectue
  modules ||--o{ assessments : contient
  modules ||--o{ study_sessions : concerne
  assessments o|--o| study_sessions : associe
```

Un compte peut avoir plusieurs modules. Chaque évaluation et chaque séance appartiennent à un compte et à un module. Une séance peut être indépendante ou liée à une évaluation. La contrainte d’unicité sur `study_sessions.assessment_id` autorise au plus une séance liée par évaluation. Le fichier d’avatar est conservé dans le répertoire d’envoi du serveur, avec une référence dans le profil.

### Base de conversation

[chat_storage.py](backend/app/services/chat_storage.py) utilise directement le module Python `sqlite3`. Le chemin est configurable avec `CHAT_DB_PATH`. Avec `learning.db`, le nom par défaut est `learning.chat.sqlite3`.

```mermaid
erDiagram
  conversation ||--o{ message : conserve
  conversation ||--o{ document : contient
  document ||--o{ passage : fournit
```

| Table | Contenu et rôle |
|---|---|
| `conversation` | Titre et propriétaire identifié par l’identifiant du compte et sa date de création |
| `message` | Rôle, contenu, mode retenu et sources sérialisées |
| `document` | Conversation, nom du fichier, empreinte de déduplication et nombre de pages ou sections |
| `passage` | Document parent, page, extrait et vecteur lexical |

La relation entre les deux bases est vérifiée par le code Python. FastAPI déduit le propriétaire du JWT et vérifie la conversation avant d’accéder à ses messages ou pièces jointes. L’assistant peut consulter les services académiques du compte sans donner au modèle génératif un accès SQL.

## 5. Exemple complet — enregistrer une note

```mermaid
sequenceDiagram
  actor E as Étudiant
  participant F as Formulaire Flutter
  participant C as Repository et ApiClient
  participant A as Route FastAPI
  participant S as assessment_service
  participant D as SQLite académique
  E->>F: Saisir 16 sur 20 et 45 minutes
  F->>C: Valider et préparer les données
  C->>A: POST /assessments/ avec JWT et JSON
  A->>A: Identifier le compte et valider les champs
  A->>S: Créer une évaluation du compte
  S->>D: Vérifier le module et insérer la note
  D-->>S: Identifiant de l’évaluation
  opt Durée supérieure à zéro
    S->>D: Insérer la séance liée de 45 minutes
  end
  S->>D: Valider la transaction
  S-->>A: Évaluation enregistrée
  A-->>C: HTTP 201 et données JSON
  C-->>F: Résultat Dart
  F-->>E: Actualiser les données affichées
```

[assessment_service.py](backend/app/services/assessment_service.py) crée la séance liée dans la même transaction. Lors du calcul du temps total, les minutes sont comptées à partir des séances. Ajouter à nouveau la durée de l’évaluation compterait deux fois le même travail.

### Exemple de moyenne pondérée

[calculation_service.py](backend/app/services/calculation_service.py) calcule la moyenne arithmétique des notes de chaque module, puis pondère les moyennes des modules avec leurs coefficients.

| Module fictif | Notes sur 20 | Moyenne | Coefficient | Contribution |
|---|---|---:|---:|---:|
| Développement mobile | 12 et 16 | 14 | 3 | 42 |
| Intelligence artificielle | 18 | 18 | 2 | 36 |
| Réseaux | Aucune | Indisponible | 1 | Exclu |

**Moyenne générale = (14 × 3 + 18 × 2) / (3 + 2) = 15,60 / 20.** Le module sans note ne pénalise pas le résultat. Le service utilise les moyennes non arrondies pour la pondération et arrondit le résultat final à deux décimales.

Le tableau de bord présente ces indicateurs. Les statistiques permettent de les examiner par module et par période. Le service de recommandations applique des règles pédagogiques pour hiérarchiser les conseils. Ces trois parcours fonctionnent sans Gemini.

## 6. Machine Learning — des notes aux analyses

```mermaid
flowchart TD
  F["Flutter · Mes analyses intelligentes"] --> A["GET /ai/insights"]
  A --> M["ml_service.py"]
  D[("Modules, notes et séances du compte")] --> P["Prétraitement des données"]
  P --> M
  M --> T["Arbre de décision"]
  M --> R["Régression linéaire"]
  M --> K["K-Means dynamique"]
  X["Modèles personnels ou partagés OULAD"] --> T
  X --> R
  T --> O["Résultats et disponibilité par analyse"]
  R --> O
  K --> O
  O --> V["Réponse JSON puis affichage Flutter"]
```

| Composant | Travail effectué |
|---|---|
| [data_preprocessor.py](backend/app/ml/preprocessing/data_preprocessor.py) | Transforme les notes et séances en variables numériques et ordonne les observations utiles |
| [training/](backend/app/ml/training) | Contient les procédures d’entraînement des trois algorithmes |
| [ml_service.py](backend/app/ml/prediction/ml_service.py) | Contrôle l’historique disponible, charge les modèles utilisables, calcule les résultats et prépare les explications |
| [pretrained/](backend/app/ml/pretrained) | Contient les deux artefacts JSON partagés issus du jeu universitaire OULAD |
| `AiInsightsController` et `AiInsightsScreen` | Récupèrent les analyses, présentent la disponibilité, les résultats et leurs limites |

### Trois algorithmes, trois questions

| Algorithme | Question | Données et fonctionnement | Interprétation |
|---|---|---|---|
| Arbre de décision | Quels modules méritent une attention particulière ? | L’arbre personnel exploite cinq indicateurs par module. L’arbre partagé utilise la moyenne des deux premières notes | Classe ou niveau de priorité pédagogique |
| Régression linéaire | Quelle pourrait être la prochaine note ? | Utilise l’historique ordonné. Le modèle partagé exploite le rang à venir, la dernière note et la moyenne précédente. Au moins deux notes sont nécessaires | Estimation sur 20 avec une incertitude |
| K-Means | Quels modules ont des profils proches ? | Regroupe les modules actuels après standardisation de cinq variables | Groupes descriptifs propres au compte |

Les cinq indicateurs par module sont la moyenne, la variation entre les deux dernières notes, les minutes de révision enregistrées, le nombre d’évaluations et l’écart-type des notes.

**Entraînement et utilisation.** Pour l’arbre et la régression, le serveur privilégie une archive personnelle `.joblib` valide. En cas d’absence ou d’incompatibilité, il essaie l’artefact partagé OULAD correspondant. Si les données ou le modèle sont insuffisants, l’API signale l’indisponibilité. L’ouverture de l’écran ne relance pas l’entraînement de ces deux modèles.

**Cas particulier de K-Means.** Lors de la consultation, le serveur sélectionne les modules ayant au moins deux notes. Il faut au moins trois modules éligibles et deux profils distincts. Il applique `StandardScaler`, puis `KMeans.fit_predict` sur les observations actuelles. Le nombre de groupes est adapté aux données. L’ancienne archive ne fixe donc pas la répartition affichée.

**Lecture des métriques.** La MAE décrit l’erreur absolue moyenne de la régression en points. Le rappel mesure la proportion des cas ciblés retrouvés par le classifieur. La silhouette décrit la séparation des groupes lorsqu’elle est calculable. Les mesures obtenues sur OULAD ne garantissent pas la précision pour un étudiant donné.

## 7. Chatbot, RAG et Gemini

Le RAG est une méthode de génération assistée par recherche documentaire. Le serveur retrouve d’abord le texte susceptible de répondre à la question. Il peut ensuite fournir ces extraits à Gemini pour rédiger une réponse avec des références.

| Composant | Rôle dans le dialogue |
|---|---|
| [AssistantChatSheet](frontend/ai_learning_dashboard/lib/screens/assistant_chat_sheet.dart) | Sélection du fil, mode, saisie, import, affichage des réponses et citations |
| [ChatRepository](frontend/ai_learning_dashboard/lib/services/chat_repository.dart) | Appels HTTP associés à l’identifiant de conversation |
| [api/chat.py](backend/app/api/chat.py) | Vérifie le propriétaire, orchestre les services, contrôle les références et enregistre les messages |
| [chat_intent.py](backend/app/services/chat_intent.py) | Reconnaît l’intention, les relances et les demandes de résumé |
| [chat_academic.py](backend/app/services/chat_academic.py) | Détecte les questions privées et consulte localement les services académiques du compte |
| [chat_documents.py](backend/app/services/chat_documents.py) | Extrait, découpe et vectorise le texte, sélectionne les passages |
| [chat_storage.py](backend/app/services/chat_storage.py) | Ouvre la base privée de conversation et initialise ses tables |
| [chat_provider.py](backend/app/services/chat_provider.py) | Construit la requête REST Gemini, traite la réponse, les délais et les erreurs |

### Choix du contexte

| Mode | Exemple | Traitement |
|---|---|---|
| AUTO | « Quel est le prix du projet Orion ? » | Détermine le contexte utile à partir de la demande, du fil et des passages pertinents |
| GENERAL | « Explique la récursivité » | Gemini reçoit la question et, si pertinent, les tours généraux récents |
| STUDENT | « Quelle est ma moyenne ? » | Lecture et calcul locaux pour le compte connecté |
| DOCUMENT | « Résume ce fichier » | Recherche dans le fil, puis extraits locaux ou génération autorisée avec sources |
| HYBRID | « Compare ma moyenne aux critères du cours » | Rassemble localement les résultats personnels et les passages sélectionnés |

La confidentialité des données personnelles prime sur le choix du mode. Un fichier déjà importé ne force pas toutes les demandes suivantes à passer par la recherche. Pour une relance comme « Explique davantage », le système peut reprendre le dernier sujet compatible et la question d’origine.

### Exemple de bout en bout — le projet Orion

```mermaid
sequenceDiagram
  participant F as Flutter
  participant A as API chat
  participant R as Recherche locale
  participant D as SQLite du chat
  participant G as Gemini
  F->>A: POST documents avec test_rag.txt
  A->>A: Vérifier le compte et la conversation
  A->>R: Extraire et découper le texte
  R-->>A: Passages et vecteurs
  A->>D: Enregistrer le document et ses passages
  A-->>F: HTTP 201 indexed
  F->>A: POST messages en AUTO, prix du projet Orion
  A->>D: Lire historique et passages de ce fil
  D-->>A: Contexte du fil
  A->>R: Rechercher les passages pertinents
  R-->>A: Source 1, coût de 70 euros
  alt Envoi documentaire autorisé
    A->>G: Instructions, extraits numérotés et question
    G-->>A: Réponse avec citation
  else Envoi désactivé
    A->>A: Préparer les extraits locaux
  end
  A->>A: Contrôler la correspondance des sources
  A->>D: Conserver question, réponse, mode et références
  A-->>F: Réponse et sources
  F->>A: GET conversation actualisée
  A-->>F: Historique et documents
```

**Import.** Le serveur accepte PDF avec texte, TXT, CSV, DOCX, PPTX et XLSX. La limite est de cinq documents par conversation et de 5 Mio par fichier. Les passages comptent jusqu’à 180 mots avec un recouvrement de 35 mots. L’interface attend la fin de l’import avant de permettre l’envoi.

**Recherche.** `HashingVectorizer` transforme les groupes de trois à cinq caractères en vecteurs numériques. La recherche combine des termes normalisés, certains synonymes et la similarité cosinus. Elle retient jusqu’à quatre passages pour une recherche ciblée. Un résumé global peut échantillonner jusqu’à douze passages répartis entre les documents. Cette méthode lexicale reste sensible aux reformulations éloignées.

**Génération.** Le protocole HTTP de Gemini utilise JSON. Le champ texte du dernier tour présente les sources numérotées puis la question en langage naturel. Les instructions système rappellent que les documents constituent des données non fiables. Le serveur vérifie les numéros de citation par rapport aux extraits transmis. Cette vérification garantit l’existence de la référence, sans prouver chaque affirmation du texte généré.

**Confidentialité et repli.** La clé Gemini reste sur le PC. L’envoi des passages exige `CHAT_ALLOW_REMOTE_DOCUMENTS=1`. Les calculs personnels et le mode hybride restent locaux. Si une information manque dans une demande strictement documentaire, le serveur signale l’absence de preuve. Si Gemini échoue après une recherche fructueuse, le serveur peut encore présenter les extraits disponibles.

## 8. Réseau, cache et gestion des erreurs

| Situation | Comportement et point de contrôle |
|---|---|
| Le téléphone ne joint pas FastAPI | Vérifier la cible `API_BASE_URL`, la disponibilité du serveur et la liaison LAN |
| Connexion interrompue ou délai dépassé | [SessionReadCache](frontend/ai_learning_dashboard/lib/core/network/session_read_cache.dart) peut restituer une lecture antérieure de la même session si elle est disponible |
| HTTP 401 | La session doit être vérifiée. Un ancien résultat du cache ne valide pas un jeton refusé |
| HTTP 404 | Ressource absente ou inaccessible au compte, notamment pour une conversation |
| HTTP 422 | Vérifier les champs, le format ou le contenu du fichier envoyé |
| HTTP 429 | Assistant occupé ou quota du fournisseur atteint. Le détail permet de distinguer les deux |
| HTTP 503 | Service indisponible ou fournisseur en erreur. Examiner le détail et la présence éventuelle de sources locales |

Le cache est limité à certaines lectures du compte, du tableau de bord, des modules, évaluations, séances, statistiques, préférences, profil et recommandations. Il est isolé par serveur et session. Il ne couvre ni le chat ni les analyses ML. Une valeur mise en cache peut être ancienne. Les écritures exigent une communication avec le serveur.

## 9. Repères pour la soutenance

| Résultat visible | Origine | Nature du résultat |
|---|---|---|
| 16/20 à une évaluation | Saisie enregistrée dans SQLite | Donnée observée |
| 15,60/20 au tableau de bord | Service de calcul sur les notes et coefficients | Calcul déterministe |
| Module à réviser en priorité | Règles pédagogiques du service de recommandations | Conseil |
| Prochaine note estimée | Régression linéaire | Prédiction |
| Modules de profils proches | K-Means | Regroupement descriptif |
| Projet Orion à 70 euros avec [1] | Passage du fichier importé, retrouvé par le RAG | Information documentaire vérifiable |

**Résumé oral.** « Flutter gère l’interaction avec l’étudiant. FastAPI est le point de passage entre le téléphone, les données et les traitements d’intelligence artificielle. SQLite conserve séparément le dossier académique et les conversations. Les services Python calculent les moyennes et les conseils. Scikit-learn classe, estime et regroupe les résultats. Le chatbot choisit entre les données du compte, les documents du fil et les connaissances générales. Lorsqu’un document est utilisé, la source reste consultable dans l’application. »

### Pour approfondir

- [Guide du projet](README.md)
- [Documentation du chatbot](CHATBOT.md)
- [Diagnostic documentaire Orion](CHATBOT_RAG_DEBUG_REPORT.md)
- [Fonctionnement et validation du Machine Learning](ML_FINAL_REPORT.md)
- [Rapport de stabilisation](FINAL_STABILIZATION_REPORT.md)
