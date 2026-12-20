# 04 · Comment le Machine Learning et le chatbot Orion sont intégrés

**AI Learning Dashboard · Fiche de soutenance ENIAD**  
[Architecture générale](00_ARCHITECTURE_DU_PROJET.md) · [Les 13 interfaces](03_INTERFACES_FRONTEND_BACKEND.md) · [Formules et métriques des modèles](../GUIDE_PRESENTATION_IA.md)

## 1. L’idée à retenir

Un étudiant peut ouvrir **Mes analyses intelligentes** ou demander à **Orion** une estimation de sa prochaine note. Dans les deux cas, le calcul est effectué par le même service Python, `get_ai_insights()`. Flutter affiche le résultat sous forme de cartes dans le premier parcours et de message dans le second. Gemini intervient pour d’autres demandes, notamment les questions générales.

```mermaid
flowchart TD
    A[Accueil IA dans Flutter] --> B[Mes analyses intelligentes]
    A --> C[Assistant Orion]
    A --> D[Recommandations]
    B --> E[GET /ai/insights]
    E --> F[Service Python get_ai_insights]
    C --> G[POST /chat/conversations/id/messages]
    G --> H{Quelle demande ?}
    H -->|Estimations personnelles| F
    H -->|Conseils personnels| I[Règles pédagogiques]
    D --> I
    H -->|Document| J[Recherche de passages]
    H -->|Question générale| K[Gemini]
    J -->|Si envoi autorisé| K
    F --> L[(SQLite académique)]
    I --> L
```

Le schéma montre les principales dépendances. Le mode hybride combine localement les résultats du compte et les passages documentaires. Dans ce guide, « localement » signifie sur le PC qui exécute FastAPI.

## 2. Comment Flutter communique avec les modèles

Le point de départ est [AiHome](../frontend/ai_learning_dashboard/lib/screens/ai_home.dart). Dans [main.dart](../frontend/ai_learning_dashboard/lib/main.dart), les actions `onInsights`, `onChat` et `onRecommendations` ouvrent les trois interfaces.

| Étape | Composant | Ce qu’il fait |
|---|---|---|
| 1 | [AiInsightsScreen](../frontend/ai_learning_dashboard/lib/screens/ai_insights_screen.dart) | Affiche les priorités, les estimations, les profils et les conseils |
| 2 | [AiInsightsController.load()](../frontend/ai_learning_dashboard/lib/controllers/ai_insights_controller.dart#L64) | Lance les conseils en parallèle des analyses, récupère la liste des modules et avertit l’écran quand les données sont prêtes |
| 3 | [FastApiAiInsightsRepository.fetchInsights()](../frontend/ai_learning_dashboard/lib/services/fast_api_ai_insights_repository.dart) | Transforme la réponse API en objets utilisables par l’écran |
| 4 | [AiApiService.getAIInsights()](../frontend/ai_learning_dashboard/lib/data/services/ai_api_service.dart) | Demande `GET /ai/insights` via le client HTTP qui joint le JWT |
| 5 | [Route FastAPI](../backend/app/api/ai.py) | Identifie l’étudiant et appelle le service Python avec la session de base de données et l’identifiant du compte |
| 6 | [get_ai_insights()](../backend/app/ml/prediction/ml_service.py#L946) | Prépare les observations et rassemble les résultats disponibles dans une réponse JSON |

Lorsque l’étudiant sélectionne une matière, `selectModule()` appelle `_loadPrediction()`. La route `GET /ai/predict/{module_id}` permet alors de demander l’estimation de cette matière. Les conseils viennent séparément de `GET /recommendations/`. Ils peuvent donc rester disponibles quand un modèle manque.

## 3. Comment Python passe des notes aux résultats

Le [prétraitement](../backend/app/ml/preprocessing/data_preprocessor.py) prépare les données du compte. Pour Dart avec 14, 11 et 8, à raison de 60 minutes par évaluation, on obtient une moyenne de 11, une variation de −3, 180 minutes, 3 évaluations et un écart-type proche de 2,45.

| Modèle | Entrées et traitement | Ce que voit l’étudiant |
|---|---|---|
| [Arbre de décision](../backend/app/ml/training/decision_tree.py) | L’arbre personnel utilise les cinq indicateurs précédents. L’arbre partagé OULAD utilise la moyenne des deux premières notes | Une classe de priorité ou un signal précoce de révision |
| [Régression linéaire](../backend/app/ml/training/linear_regression.py) | Utilise le rang de la prochaine évaluation, la dernière note et la moyenne antérieure | Une estimation sur 20 à partir de deux notes disponibles |
| [K-Means](../backend/app/ml/training/kmeans.py) | Standardise les cinq indicateurs et regroupe les modules proches du même compte | Des groupes de matières comparables si au moins trois modules ont chacun deux notes et si les profils sont suffisamment variés |

### Où sont les modèles ?

- **Arbre et régression** — Le [service ML](../backend/app/ml/prediction/ml_service.py) cherche d’abord une archive personnelle utilisable dans `saved_models/{user_id}/`. À défaut, il tente de charger [l’arbre OULAD](../backend/app/ml/pretrained/oulad_first_two_tree.json) ou [la régression OULAD](../backend/app/ml/pretrained/oulad_next_grade.json). Chaque modèle a son propre mécanisme de repli.
- **K-Means** — Le serveur recalcule les groupes à partir des modules actuels lors de la consultation. Avec seulement Dart et Flutter, le message de données insuffisantes est attendu.
- **Entraînement** — `POST /ai/train` est une opération distincte qui peut enregistrer des modèles personnels. Consulter les analyses n’appelle pas automatiquement cette route.

### Pourquoi 12 et 14,25 peuvent apparaître ensemble

Le [moteur de recommandations](../backend/app/services/recommendation_service.py) applique le seuil pédagogique de **12/20** à la moyenne actuelle et tient compte de la tendance. L’arbre partagé a appris un seuil de **14,25/20** sur la moyenne des deux premières notes. Ces deux mécanismes répondent à des questions différentes.

## 4. Comment Orion reçoit et traite une question

Dans [AssistantChatSheet](../frontend/ai_learning_dashboard/lib/screens/assistant_chat_sheet.dart), l’étudiant écrit une question et peut choisir un mode. Le mode initial est automatique. [ChatRepository.send()](../frontend/ai_learning_dashboard/lib/services/chat_repository.dart) envoie par exemple ce message à `POST /chat/conversations/7/messages`, où 7 représente une conversation fictive.

```json
{
  "question": "Quelles sont mes prédictions de notes ?",
  "mode": "auto"
}
```

La fonction [ask()](../backend/app/api/chat.py#L170) vérifie que la conversation appartient au compte connecté. Elle tient compte du mode demandé, de la question, des messages précédents et des documents disponibles. Le [routeur d’intention](../backend/app/services/chat_intent.py) aide à choisir le traitement.

| Mode | Exemple | Traitement |
|---|---|---|
| AUTO | « Quelle est ma moyenne ? » | Détecter la demande personnelle et sélectionner le traitement étudiant |
| STUDENT | « Quelles sont mes prédictions de notes ? » | Consulter les données académiques et les services Python du compte |
| GENERAL | « Explique-moi une classe en Dart. » | Envoyer la demande générale à Gemini via le serveur |
| DOCUMENT | « Résume le chapitre 2 du fichier. » | Rechercher des passages, puis les présenter ou les faire synthétiser si l’envoi est autorisé |
| HYBRID | « Compare mes résultats avec le cours joint. » | Réunir côté serveur les résultats académiques et les passages retrouvés |

Le [stockage des conversations](../backend/app/services/chat_storage.py) conserve les échanges et les références documentaires dans une base SQLite distincte de la base académique. Flutter recharge la conversation pour afficher la réponse.

## 5. Le lien exact entre Orion et le Machine Learning

Le fichier à ouvrir devant le jury est [chat_academic.py](../backend/app/services/chat_academic.py#L283). Dans `answer_academic()`, deux appels Python illustrent la différence.

```python
# Quand la demande concerne les conseils pédagogiques
result = generate_recommendations(db, user.id, module_id=single_module,
                                  start_date=start, end_date=end)

# Quand la demande concerne les analyses ML
ai = get_ai_insights(db, user.id)
```

Ces appels appartiennent à deux branches conditionnelles. Orion sélectionne ensuite les résultats pertinents et compose la réponse côté serveur. Il réutilise directement les fonctions Python, sans refaire une requête HTTP vers sa propre API. Les résultats académiques personnels de ce parcours restent sur le serveur. Les dates peuvent filtrer les conseils, tandis que les modèles existants utilisent leur historique disponible.

## 6. Comment un document devient une réponse RAG

Le RAG signifie *Retrieval-Augmented Generation*, ou génération augmentée par recherche. Il permet de retrouver des éléments du cours avant de rédiger une réponse.

1. **Importer.** Flutter utilise `ChatRepository.upload()` pour envoyer un fichier à `POST /chat/conversations/{id}/documents`.
2. **Découper.** Le [service documentaire](../backend/app/services/chat_documents.py) extrait le texte et forme des passages allant jusqu’à 180 mots avec 35 mots de chevauchement.
3. **Indexer.** `HashingVectorizer` transforme les fragments de caractères en vecteurs numériques. Cette recherche repose notamment sur les ressemblances lexicales.
4. **Retrouver.** `select_passages()` compare la question aux passages de la conversation en tenant compte des termes, du chapitre demandé et de la similarité des vecteurs.
5. **Répondre.** Pour une demande documentaire admissible, le [connecteur Gemini](../backend/app/services/chat_provider.py) peut transmettre les extraits si `CHAT_ALLOW_REMOTE_DOCUMENTS=1`. Sinon, les passages sont affichés localement. En l’absence de preuve, Orion signale le manque d’information.
6. **Contrôler les références.** Le serveur vérifie les indices de citation. Une référence valide permet de retrouver le passage, sans garantir que chaque phrase générée est exacte.

Importer un document ne réentraîne ni Gemini ni les trois modèles académiques.

## 7. Exemple de démonstration en une minute

| Action | Résultat à expliquer |
|---|---|
| Saisir 14, 11 et 8 en Dart | Moyenne 11, baisse de 3 points, révision prioritaire |
| Ouvrir les analyses | Si les modèles OULAD sont actifs, l’arbre observe 12,5 sur les deux premières notes et la régression estime la prochaine à environ 12,22 |
| Demander à Orion « Quelles sont mes prédictions de notes ? » | Comparer le résultat du compte à celui de l’écran pour le même historique |
| Corriger 8 en 17 et recharger les analyses | La moyenne passe à 14 et la variation à +6. La régression partagée estime environ 14,79. L’arbre partagé conserve son signal car les deux premières notes restent identiques |

Les deux estimations sont calculées à partir des coefficients OULAD enregistrés. Un modèle personnel peut donner d’autres valeurs.

> **À dire au jury**  
> « Flutter sert d’interface aux modèles et au chatbot. FastAPI centralise les calculs en Python. Orion réutilise ces mêmes services pour les questions sur les notes. Pour un document, il recherche d’abord les passages utiles. Gemini intervient pour les questions générales et certaines synthèses autorisées. Cette séparation permet de retrouver l’origine d’un conseil, d’une prédiction ou d’une réponse documentaire. »

**Tests à consulter** — [Modèles IA](../backend/tests/test_ai.py) · [K-Means dynamique](../backend/tests/test_kmeans_current.py) · [Routage Orion](../backend/tests/test_chat_context.py) · [Recherche documentaire](../backend/tests/test_chat_rag_corpus.py).
