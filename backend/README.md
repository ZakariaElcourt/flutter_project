# AI Learning Dashboard — Backend

API REST FastAPI pour gérer les modules et évaluations, calculer les statistiques
et produire des recommandations explicables ainsi que des résultats ML prudents.

## Prérequis

- Python 3.12
- pip
- Une base SQLite locale (créée automatiquement si elle n'existe pas)

Les dépendances sont listées dans `requirements.txt`.

## Installation sous Windows / PowerShell

Depuis le dossier `backend` :

```powershell
py -3.12 -m venv venv
.\venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
```

Le fichier `.env` est local et ignoré par Git. Ne le partagez pas et n'y placez
pas de secrets qui ne sont pas nécessaires au backend.

## Configuration

Les paramètres sont centralisés dans `app/core/config.py`. Les chemins de base
relatifs sont résolus depuis le dossier `backend`.

Configuration de développement par défaut, adaptée à Flutter Web en local :

```dotenv
APP_ENV=development
DATABASE_PATH=learning.db
CORS_ORIGINS=http://localhost:3000,http://localhost:5173,http://localhost:8080,http://127.0.0.1:8000
CORS_ORIGIN_REGEX=^https?://(localhost|127\.0\.0\.1)(:\d+)?$
JWT_SECRET_KEY=<secret-aleatoire-au-moins-32-caracteres>
JWT_ACCESS_TOKEN_EXPIRE_MINUTES=30
```

Générez localement un secret cryptographiquement aléatoire (sans l'afficher ni le commiter) :

```powershell
python -c "import secrets; print(secrets.token_urlsafe(48))"
```

Le motif CORS de développement n'autorise que `localhost` et `127.0.0.1`.
Les applications Flutter natives ne sont pas soumises aux contrôles CORS du
navigateur.

En production, définir des origines HTTPS précises et **ne pas définir**
`CORS_ORIGIN_REGEX` :

```dotenv
APP_ENV=production
CORS_ORIGINS=https://dashboard.example.com
```

Si vous partez de `.env.example`, supprimez sa ligne `CORS_ORIGIN_REGEX` avant
de passer en production.

Le backend refuse les wildcards, les origines HTTP et les expressions régulières
CORS en production. Les credentials CORS sont désactivés; seules les méthodes
GET, POST, PUT et DELETE ainsi que les en-têtes `Content-Type` et `Authorization`
sont autorisés.

## Base SQLite

Par défaut, la base est `backend/learning.db`. Elle est ignorée par Git et n'est
pas remplie de données de démonstration. Au démarrage, `init_db()` :

- sur une base **vide**, crée le schéma complet et marque la base à la dernière
  révision Alembic ;
- sur une base **historique**, applique automatiquement les migrations
  manquantes (utilisateurs, propriété des données, séances liées).

Aucun profil ni donnée de démonstration n'est inséré. Le flux manuel reste
possible et devient inoffensif une fois la base à jour :

```powershell
python -c "from app.database.init_db import init_db; init_db()"
python -m alembic upgrade head
```

Cette étape reste utile après l'installation pour vérifier explicitement le
schéma. Pour utiliser un autre emplacement, modifier `DATABASE_PATH` dans
`.env`.

## Démarrage et Swagger

```powershell
python -m uvicorn app.main:app --reload
```

- Swagger UI : <http://127.0.0.1:8000/docs>
- OpenAPI : <http://127.0.0.1:8000/openapi.json>
- Santé : <http://127.0.0.1:8000/health>

Le démarrage ne charge ni n'entraîne les modèles ML. Les erreurs dues à un
artefact ML ne sont rencontrées qu'en appelant la route correspondante.

## Tests

Depuis `backend`, avec l'environnement virtuel activé :

```powershell
python -m pytest -v
```

Les tests d'API et de calcul utilisent des bases temporaires distinctes de
`learning.db`. Les tests ML isolent aussi le répertoire des modèles sauvegardés.

### Source des temps de révision

Les temps totaux et par module, ainsi que les nombres de séances, sont calculés
à partir des lignes SQLite de `study_sessions` (`duration_minutes` et
`session_date`). Lorsqu'une évaluation est créée avec une durée d'étude
supérieure à zéro, une séance « Révision — {titre} » est créée automatiquement
et liée à l'évaluation (`study_sessions.assessment_id`). Les modifications de
durée, de date ou de titre de l'évaluation synchronisent cette séance, et sa
suppression la supprime également. Le module et la date restent définis par l’évaluation. Depuis l’onglet
Séances, le titre, la durée et la description sont modifiables. La durée
est reportée dans l’évaluation et la suppression de la séance la remet à
zéro. Une modification du titre de l’évaluation renomme sa séance liée.

La migration `c4e8f1a2b3d6` reprend les durées positives des évaluations
historiques sans séance liée, à raison d’une séance par évaluation. Elle
conserve les séances manuelles comme des révisions distinctes.
Les statistiques filtrées par date filtrent les notes via
`assessments.assessment_date` et les séances via `study_sessions.session_date`.

## Endpoints

| Méthode | Route | Description |
| --- | --- | --- |
| GET | `/` | Message de bienvenue (public) |
| GET | `/health` | Vérification de disponibilité (public) |
| POST | `/auth/register` | Créer un compte utilisateur et obtenir un JWT (public) |
| POST | `/auth/login` | Authentifier un compte et obtenir un JWT (public) |
| GET | `/auth/me` | Retourner l'utilisateur authentifié (Bearer JWT) |
| GET, POST | `/modules/` | Lister ou créer des modules |
| GET, PUT, DELETE | `/modules/{module_id}` | Lire, modifier ou supprimer un module |
| GET, POST | `/assessments/` | Lister ou créer des évaluations; filtre `module_id` en lecture |
| GET, PUT, DELETE | `/assessments/{assessment_id}` | Lire, modifier ou supprimer une évaluation |
| GET, POST | `/study-sessions/` | Lister ou créer les séances; filtre `module_id` en lecture |
| GET, PUT, DELETE | `/study-sessions/{session_id}` | Lire, modifier ou supprimer une séance |
| GET | `/profile/` | Lire le profil étudiant unique; 404 s'il n'existe pas |
| POST | `/profile/` | Créer le profil étudiant unique |
| PUT | `/profile/` | Modifier les champs transmis du profil |
| POST | `/profile/avatar` | Envoyer une photo de profil PNG ou JPEG (multipart, 5 Mo max) |
| GET | `/uploads/avatars/{fichier}` | Servir la photo de profil enregistrée |
| GET | `/preferences/` | Lire les préférences; 404 si elles n'existent pas |
| POST | `/preferences/` | Créer les préférences pour un `profile_id` existant |
| PUT | `/preferences/` | Modifier thème, notifications ou langue |
| GET | `/dashboard/` | Données consolidées du tableau de bord |
| GET | `/statistics/` | Statistiques générales; filtres `module_id`, `start_date`, `end_date` |
| GET | `/statistics/modules` | Statistiques des modules |
| GET | `/statistics/modules/{module_id}` | Statistiques d'un module |
| GET | `/recommendations/` | Recommandations et résumé; filtres `module_id`, `start_date`, `end_date` |
| GET | `/recommendations/{module_id}` | Recommandation d’un module; filtres `start_date`, `end_date` |
| POST | `/ai/train` | Entraîner les modèles possibles; `n_clusters` facultatif, défaut 3 |
| GET | `/ai/status` | État, provenance, volume d'entraînement et date des modèles |
| GET | `/ai/decision-tree` | Priorités prédites, importances et limites |
| GET | `/ai/predict/{module_id}` | Estimation indicative de la prochaine note |
| GET | `/ai/clusters` | Clusters et profils interprétés à partir des centroïdes |
| GET | `/ai/insights` | Synthèse des sorties ML, métriques et limites |

Les erreurs de validation retournent 422; les ressources absentes retournent
404; les conflits d'unicité de code module retournent 409. Les erreurs internes
de base de données sont journalisées côté serveur sans exposer de détails SQL
dans les réponses API.

## Sécurité et authentification

Toutes les routes métier (`/modules`, `/assessments`, `/study-sessions`, `/profile`, `/preferences`, `/dashboard`, `/statistics`, `/recommendations`, `/ai`) exigent un jeton Bearer JWT (`Authorization: Bearer <token>`) obtenu via `/auth/register` ou `/auth/login`. Chaque utilisateur n'accède qu'à ses propres données. Pensez à ajouter une limitation de débit et un proxy HTTPS avant toute exposition publique.

## Modèles ML et limites

Les données d'entraînement proviennent des modules et évaluations réels
enregistrés dans SQLite; les caractéristiques de temps d'étude proviennent
uniquement des séances `study_sessions`. Aucun faux dataset n'est ajouté. Les
données de `datasets/` ne contiennent pas de dataset annoté.

- **Decision Tree Classifier** : entraînement à partir des modules évalués si au
  moins trois exemples et deux classes sont disponibles. En l'absence de labels
  indépendants, HIGH/MEDIUM/LOW sont provisoirement dérivés des règles
  pédagogiques. L'accord sur ces labels d'entraînement ne mesure pas la
  généralisation.
- **Linear Regression** : nécessite au moins quatre transitions réelles entre
  évaluations et une validation chronologique avec des dates distinctes. Les
  caractéristiques de chaque note n'utilisent que les évaluations antérieures.
  Une prédiction individuelle nécessite au moins deux notes pour le module et
  est bornée à `[0, 20]`; elle reste une estimation, pas une certitude.
- **K-Means** : standardise les caractéristiques et nécessite au moins autant
  de modules distincts ayant chacun deux évaluations que de clusters demandés
  (trois par défaut). Les profils sont interprétés à partir des centroïdes; les
  clusters sont exploratoires et ne constituent pas des diagnostics.

Les métriques disponibles sont retournées par l'API avec leur contexte :
accord d'entraînement non généralisable pour l'arbre, MAE/RMSE sur validation
chronologique pour la régression, inertie et éventuellement score silhouette
pour K-Means. Les artefacts sont enregistrés dans
`app/ml/saved_models/`. N'y placez jamais un fichier Joblib non fiable : le
chargement d'un artefact sérialisé doit être limité aux modèles produits par
cette application.

### Régression partagée OULAD

Le fichier `app/ml/pretrained/oulad_next_grade.json` sert de modèle de secours
si aucun modèle de régression personnel n'est disponible. Les routes
`GET /ai/status`, `GET /ai/predict/{module_id}` et `GET /ai/insights` indiquent
sa disponibilité ou sa provenance. Le contrat de l'API ne change pas.
Les notes utilisées à la prédiction restent celles du compte authentifié.

Le modèle linéaire a été entraîné sur 78 105 exemples OULAD. Sur 19 668
exemples issus de 3 338 étudiants exclus de l'entraînement, son erreur
absolue moyenne est de 2,55 points sur 20, contre 2,98 pour la dernière note.
L'ordre des remises est utilisé comme approximation de l'ordre des notes
disponibles. Ces résultats ne valident pas les prédictions pour l'ENIAD.

Il faut au moins deux notes dans le module, comme pour le modèle personnel.
Aucun CSV OULAD ni accès réseau n'est nécessaire pour la prédiction locale.

### Arbre partagé OULAD (signal de révision)

AI Insights substitue cet arbre de secours en l'absence d'arbre personnel,
sans modifier les règles de l'écran Recommandations ni la base de données.
Le modèle utilise la moyenne des deux premières notes du compte connecté
pour le module sélectionné, dans l'ordre de la date puis de l'identifiant.
Le signal est expérimental : ce n'est pas un diagnostic d'échec.

Entraînement : 12 575 exemples OULAD de sessions antérieures, sans étudiant
commun avec les 6 821 exemples de la cohorte de test 2014J. Résultat sur le
test : exactitude équilibrée 65,0 %, rappel des échecs 51,2 %, précision des
alertes 37,9 %. La majorité des alertes sont fausses ; le modèle n'a pas
été validé sur des étudiants de l'ENIAD. Dans OULAD, les dates de remise
approximent l'ordre de disponibilité des notes. Les abandons sont exclus.

Pour reproduire l'entraînement depuis la racine du projet avec le venv
backend : `python backend/scripts/train_oulad_first_two_tree.py --dataset dataset`.
Le JSON contient la règle apprise et les métriques, pas les notes sources.
