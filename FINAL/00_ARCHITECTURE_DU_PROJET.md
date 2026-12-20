# 00 · Comprendre l’architecture avant de lire le code

**AI Learning Dashboard · ENIAD · Guide de départ**

Commence par une question simple. **Quand je remplace une note de 8 par 17 sur mon téléphone, qui affiche le formulaire, qui autorise la modification, qui conserve la note et qui recalcule la moyenne ?**

Si tu sais raconter ce trajet dans les deux sens, tu as compris l’essentiel de l’architecture.

## 1. La vue d’ensemble

Le projet utilise une **architecture client-serveur organisée en couches**. Une couche regroupe des composants qui ont une responsabilité commune.

| Partie | Où fonctionne-t-elle pendant la démonstration ? | Rôle |
|---|---|---|
| Client Flutter, écrit en Dart | Téléphone Android | Afficher les écrans, recueillir les actions, envoyer les demandes et présenter les résultats |
| Serveur FastAPI, écrit en Python | Ordinateur qui lance Uvicorn | Identifier l’étudiant, vérifier ses demandes, appliquer les règles et effectuer les calculs |
| Base SQLite | Fichier sur la machine du serveur | Conserver les comptes, matières, notes et séances après fermeture de l’application |

```text
TÉLÉPHONE                         ORDINATEUR DU SERVEUR
Flutter                           FastAPI                         SQLite
   │                                 │                               │
   │ ── requête HTTP + JSON ───────► │ ── requête SQL ─────────────► │
   │                                 │ ◄── données enregistrées ──── │
   │ ◄── réponse HTTP + JSON ─────── │                               │
   ▼                                 ▼
Écran actualisé                   Calculs et règles pédagogiques
```

Le téléphone connaît l’adresse du serveur grâce à [ApiConfig](../frontend/ai_learning_dashboard/lib/core/config/api_config.dart). La valeur `API_BASE_URL` indique où envoyer les demandes. SQLite reste derrière FastAPI. Gemini est un service externe que le serveur peut contacter pour certaines questions d’Orion.

### Six mots pour comprendre les échanges

| Terme | Explication dans ton application |
|---|---|
| API | Ensemble des opérations proposées par le serveur à Flutter |
| Route | Adresse d’une opération. Par exemple, `GET /dashboard/` demande la synthèse |
| HTTP | Protocole de communication. GET lit, POST crée, PUT modifie et DELETE supprime dans les parcours de gestion du projet |
| JSON | Format du message échangé. Le fragment `{"score": 17}` représente une note corrigée |
| JWT | Jeton signé reçu à la connexion. Flutter le joint aux demandes protégées pour que FastAPI retrouve le compte |
| État | Ce que l’interface sait à un moment donné, par exemple « chargement en cours », « données reçues » ou « erreur » |

## 2. Le plan du dépôt

```text
AI_Learning_Dashboard/
├── frontend/ai_learning_dashboard/
│   ├── lib/                  Application Flutter
│   ├── assets/               Ressources embarquées, dont les polices
│   ├── android/ et ios/      Configuration propre à chaque plateforme
│   ├── pubspec.yaml          Dépendances et ressources Flutter
│   ├── test/                 Tests Dart et tests des écrans
│   └── integration_test/     Parcours à exécuter sur appareil ou émulateur
├── backend/
│   ├── app/                  Serveur FastAPI et traitements Python
│   ├── migrations/           Évolution de la structure SQLite avec Alembic
│   ├── scripts/              Utilitaires de préparation et de vérification
│   ├── requirements.txt      Dépendances Python
│   └── tests/                Tests des routes, calculs et services
├── dataset/                  Données OULAD présentes dans la copie locale
└── FINAL/                    Fiches de préparation à la soutenance
```

Les données OULAD ont servi à préparer des modèles partagés. Quand un étudiant saisit sa note, FastAPI travaille avec les données de son compte dans SQLite. Il ne modifie pas les fichiers CSV d’OULAD.

## 3. Flutter · Qui fait quoi sur le téléphone ?

Le point d’entrée est [lib/main.dart](../frontend/ai_learning_dashboard/lib/main.dart). Il assemble les composants, lance la vérification de session et sélectionne l’écran à afficher. Après connexion, il organise les six onglets principaux.

| Dossier sous lib/ | Responsabilité | Exemple concret |
|---|---|---|
| [screens/](../frontend/ai_learning_dashboard/lib/screens/) | Construire les écrans et recevoir les actions | Le bouton Modifier ouvre le formulaire d’évaluation |
| [widgets/](../frontend/ai_learning_dashboard/lib/widgets/) | Fournir des éléments visuels réutilisables | Une carte de module ou un filtre de dates |
| [controllers/](../frontend/ai_learning_dashboard/lib/controllers/) | Coordonner une action et signaler les changements d’état | Le contrôleur des détails attend l’enregistrement, recharge le module puis avertit l’écran |
| [services/](../frontend/ai_learning_dashboard/lib/services/) | Regrouper les dépôts de données et les services du téléphone | Un dépôt réunit le module et ses évaluations. Un autre service programme les rappels |
| [data/services/](../frontend/ai_learning_dashboard/lib/data/services/) | Connaître les routes et les messages attendus par FastAPI | AssessmentApiService envoie la modification à la bonne adresse |
| [core/](../frontend/ai_learning_dashboard/lib/core/) | Partager la configuration, le client HTTP, la gestion des erreurs, le cache et les utilitaires | ApiClient ajoute le jeton aux requêtes protégées |
| [models/](../frontend/ai_learning_dashboard/lib/models/) | Représenter les données en objets Dart | AssessmentModel lit le JSON. ModuleAssessment représente la note dans les détails |
| [l10n/](../frontend/ai_learning_dashboard/lib/l10n/) | Fournir les textes français, anglais et arabes | Le même bouton change de libellé selon la langue |
| [theme/](../frontend/ai_learning_dashboard/lib/theme/) | Définir les styles partagés | Couleurs du thème clair ou sombre |

### Pourquoi autant de composants pour un seul écran ?

Prenons l’écran Détails. Il doit afficher une matière et toutes ses notes. Le **contrôleur** décide quand charger les données. Le **repository**, ou dépôt, sait quelles données réunir. Les **services API** connaissent les routes. Le **client HTTP** s’occupe de la transmission.

Cette séparation permet de tester l’écran avec un dépôt fictif, sans démarrer FastAPI. Elle permet aussi de modifier l’adresse du serveur à un seul endroit.

Le projet adapte ce parcours au besoin. Pour la connexion, `AuthController` appelle directement `AuthService`. Pour les détails, un dépôt intermédiaire est utile parce que plusieurs requêtes doivent être réunies.

### Comment l’écran sait-il qu’il doit changer ?

- `setState()` sert à actualiser une interaction locale, comme afficher ou masquer un mot de passe.
- Un contrôleur qui hérite de `ChangeNotifier` peut appeler `notifyListeners()`. Les widgets qui l’écoutent se reconstruisent avec les valeurs reçues.
- `async` et `await` permettent d’attendre la réponse du serveur tout en laissant l’interface réagir.

## 4. FastAPI · Qui fait quoi sur le serveur ?

Le point d’entrée est [backend/app/main.py](../backend/app/main.py). Uvicorn lance l’application FastAPI. Au démarrage, elle initialise la base et réunit les groupes de routes, notamment l’authentification, les modules, les évaluations, les statistiques et l’IA.

| Dossier sous backend/app/ | Responsabilité | Exemple concret |
|---|---|---|
| [api/](../backend/app/api/) | Recevoir les demandes HTTP et appeler les traitements | La route PUT reçoit l’identifiant de la note et les changements |
| [core/](../backend/app/core/) | Charger la configuration et contrôler l’identité | get_current_user vérifie le JWT et retrouve le compte actif |
| [schemas/](../backend/app/schemas/) | Définir avec Pydantic les données acceptées ou renvoyées | Une note de 21/20 est rejetée avec HTTP 422 |
| [services/](../backend/app/services/) | Appliquer les règles métier | Vérifier que la note appartient à l’étudiant, synchroniser la séance et calculer les indicateurs |
| [models/](../backend/app/models/) | Décrire les tables et leurs relations avec SQLAlchemy | Une évaluation possède un identifiant et une référence au module |
| [database/](../backend/app/database/) | Ouvrir les sessions de base de données et initialiser SQLite | get_db fournit une session de travail à la route |
| [ml/](../backend/app/ml/) | Préparer les variables et exécuter les traitements de Machine Learning | Estimer une prochaine note ou regrouper les modules |

**Trois sens du mot modèle.** Un modèle Dart représente une donnée dans Flutter. Un modèle SQLAlchemy décrit sa persistance dans une table. Un modèle de Machine Learning exploite des exemples pour produire une estimation, une classe ou un regroupement. Le schéma Pydantic, lui, contrôle les données qui franchissent l’API.

## 5. Comment les données sont-elles reliées ?

```text
Compte étudiant
├── Profil et préférences
└── Modules
    ├── Évaluations          Note, date, durée
    └── Séances de travail   Date, minutes, référence éventuelle à une évaluation
```

Un compte peut avoir plusieurs modules et un module plusieurs évaluations. Le champ `user_id` sert à limiter les données au compte connecté. Le champ `module_id` rattache la note à la bonne matière. Dans une séance, `assessment_id` indique si elle est liée à une évaluation.

**Exemple.** Un quiz de 25 minutes crée une séance liée. Si la durée passe à 40 minutes, le serveur met cette séance à jour. Il totalise 40 minutes. Une séance indépendante de 15 minutes porterait ensuite le total à 55 minutes.

## 6. Suivre une correction de note de bout en bout

Supposons que l’évaluation numéro 15 du module Dart contienne 8 au lieu de 17. Les deux notes précédentes sont 14 et 11.

| Étape | Composant réel | Ce qui se passe |
|---|---|---|
| 1 | [Écran Détails](../frontend/ai_learning_dashboard/lib/screens/module_details_screen.dart) | L’étudiant remplace 8 par 17 et valide le formulaire |
| 2 | [ModuleDetailsController](../frontend/ai_learning_dashboard/lib/controllers/module_details_controller.dart) | updateAssessment lance l’opération et évite une double soumission |
| 3 | [ModuleDetailsRepository](../frontend/ai_learning_dashboard/lib/services/module_details_repository.dart) | Le dépôt vérifie que l’évaluation correspond au module ouvert et prépare les données |
| 4 | [AssessmentApiService](../frontend/ai_learning_dashboard/lib/data/services/assessment_api_service.dart) et [ApiClient](../frontend/ai_learning_dashboard/lib/core/network/api_client.dart) | Flutter envoie PUT /assessments/15 avec le jeton et les données du formulaire |
| 5 | [Route FastAPI](../backend/app/api/assessments.py) et [schéma](../backend/app/schemas/assessment.py) | Le serveur identifie l’étudiant et valide les valeurs reçues |
| 6 | [Service des évaluations](../backend/app/services/assessment_service.py) | Le serveur retrouve l’évaluation du compte, applique la correction et confirme l’écriture dans SQLite |
| 7 | [Contrôleur Flutter](../frontend/ai_learning_dashboard/lib/controllers/module_details_controller.dart) | Après succès, loadModule recharge les détails et l’écran affiche les nouvelles valeurs |
| 8 | [Calculs](../backend/app/services/calculation_service.py) et [recommandations](../backend/app/services/recommendation_service.py) | Lors des lectures suivantes, le Dashboard et les conseils utilisent les notes corrigées |

| Indicateur | Avant | Après |
|---|---:|---:|
| Notes | 14, 11, 8 | 14, 11, 17 |
| Moyenne de Dart | 11/20 | 14/20 |
| Variation entre les deux dernières notes | −3 | +6 |
| Priorité pédagogique | Forte | Faible |
| Durée de la séance | 40 min | 40 min |

**Point important pour le jury.** L’écran Détails calcule aussi ses indicateurs à partir des notes qu’il vient de recevoir, dans [ModuleStatistics.fromAssessments](../frontend/ai_learning_dashboard/lib/models/module_details_models.dart). Le Dashboard et les recommandations récupèrent leurs synthèses auprès du serveur. Les écrans se rechargent à des moments différents.

## 7. Où interviennent l’IA et les fonctions locales ?

| Besoin | Composant | Où se fait le travail ? |
|---|---|---|
| Calculer la moyenne générale | Moyenne des modules pondérée par les coefficients | FastAPI |
| Signaler une matière à revoir | Règles explicables, moyenne sous 12 ou tendance en baisse | FastAPI |
| Détecter un signal de révision | Arbre de décision | Serveur Python |
| Estimer une prochaine note | Régression linéaire | Serveur Python |
| Regrouper les matières similaires | K-Means | Serveur Python |
| Interroger ses propres notes | Orion en mode étudiant | FastAPI et SQLite |
| Poser une question sur un fichier | Recherche documentaire RAG | Recherche sur le serveur, génération par Gemini si autorisée |
| Recevoir un rappel déjà programmé | Notifications locales | Android ou iOS |

**Si FastAPI s’arrête**, la nouvelle connexion et les écritures sont indisponibles. Une session sauvegardée peut permettre de relire certaines réponses en cache. Les rappels déjà programmés restent gérés par le téléphone. Le terme « local » demande donc une précision. Pour Orion, il peut désigner le serveur Python sur le PC. Pour les rappels, il désigne le téléphone.

## 8. Ordre de lecture conseillé

1. [Les 13 interfaces](03_INTERFACES_FRONTEND_BACKEND.md) pour identifier ce que voit l’utilisateur.
2. [Connexion et inscription Flutter](01_LOGIN_INSCRIPTION_FRONTEND.md) pour suivre une saisie et la gestion de session.
3. [Connexion et inscription FastAPI](02_LOGIN_INSCRIPTION_BACKEND.md) pour comprendre la validation, SQLite et le JWT.
4. Reprendre la section 6 de ce guide en ouvrant les fichiers dans l’ordre du tableau.
5. [Les modèles, Orion et le RAG](../GUIDE_PRESENTATION_IA.md) pour expliquer les analyses une fois le trajet des données compris.

### Résumé oral en 30 secondes

> « Mon application repose sur une architecture client-serveur. Flutter gère l’affichage et les interactions. Quand l’étudiant corrige une note, Flutter transmet la demande à FastAPI. Le serveur vérifie son identité, valide la note et enregistre la modification dans SQLite avec SQLAlchemy. Flutter recharge ensuite les résultats. Les règles pédagogiques et les modèles de Machine Learning exploitent ces données pour proposer des conseils et des estimations. »
