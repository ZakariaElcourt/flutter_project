# AI Learning Dashboard — Application Flutter

Tableau de bord de progression pédagogique : modules, évaluations, séances de
révision, statistiques, recommandations explicables et résultats de modèles
côté serveur.

Ce projet est le client Flutter du mini-projet 10 (ENIAD Berkane). Il consomme
l'API FastAPI située dans `../../backend`.

## Fonctionnalités

- **Authentification** : inscription, connexion, session JWT persistée dans le
  stockage sécurisé, déconnexion automatique sur réponse 401.
- **Dashboard** : moyenne générale pondérée, progression, temps d'étude,
  moyennes par module, dernières évaluations et graphique d'évolution.
- **Mes modules** : liste, recherche, création, modification, suppression.
- **Saisie d'un résultat** : note /20 validée, module, date, durée d'étude.
  La durée crée automatiquement une séance de révision liée, comptée dans le
  temps total et synchronisée avec l'évaluation.
- **Détails d'un module** : moyenne, meilleure/dernière note, historique,
  graphique d'évolution, ajout/modification/suppression d'évaluations.
- **Recommandations** : priorités, motifs et actions issues de règles
  pédagogiques simples, libellées « simulation locale · résultat illustratif ».
- **Statistiques** : filtres par période (7 jours, 30 jours, 3 mois, tout) et
  par module.
- **Séances de révision** : création, modification, suppression et filtre par
  module.
- **IA** : statut réel des modèles, entraînement, arbre de décision, régression
  et clusters lus depuis l'API, avec limites explicites.
- **Réglages** : profil étudiant, thème clair/sombre, langue (français, anglais,
  arabe avec RTL), notifications.

## Prérequis

- Flutter 3.47+ / Dart 3.13+
- Le backend FastAPI démarré (voir `backend/README.md`)
- Un émulateur Android, un appareil, le Web ou Windows/macOS

## Installation

```powershell
cd frontend/ai_learning_dashboard
flutter pub get
```

## Lancement

1. Démarrer l'API depuis `backend` :

   ```powershell
   .\venv\Scripts\Activate.ps1
   python -m uvicorn app.main:app --reload
   ```

2. Lancer l'application :

   ```powershell
   flutter run
   ```

L'URL de l'API est choisie automatiquement :

| Cible | URL par défaut |
| --- | --- |
| Web / Windows / macOS | `http://127.0.0.1:8000` |
| Émulateur Android | `http://10.0.2.2:8000` |

Pour un téléphone physique ou un backend distant, surcharger l'URL :

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000
```

> Le backend doit écouter sur `0.0.0.0` et le téléphone doit être sur le même
> réseau. En build release, utiliser une URL HTTPS.

## Scénario de démonstration (5–7 minutes)

1. Créer un compte puis se connecter.
2. Ajouter deux modules (ex. « Dart », « Flutter »).
3. Ajouter des évaluations : Dart 10, 9, 8 ; Flutter 13, 16.
4. Constater sur le Dashboard la moyenne pondérée, la progression et le
   graphique.
5. Ouvrir **Mes modules → Détails** : historique et évolution de Dart.
6. Ouvrir **IA → Recommandations** : priorité forte pour Dart (moyenne < 10 et
   tendance en baisse), avec justification lisible.
7. Modifier une note erronée, vérifier le recalcul immédiat.
8. Filtrer les statistiques par période et par module.
9. (Optionnel) Entraîner les modèles depuis l'écran IA et consulter leurs
   limites.

## Simulation IA et limites

- Les recommandations sont produites par des **règles pédagogiques** (seuil de
  10/20, seuil de 12/20, tendance entre les deux dernières évaluations), pas par
  un modèle entraîné. L'écran l'indique explicitement.
- Les modèles scikit-learn (arbre de décision, régression linéaire, K-Means)
  sont entraînés côté backend sur les données réelles de l'utilisateur. Leur
  disponibilité, leurs métriques et leurs limites sont affichées telles que
  renvoyées par l'API.
- Aucun résultat ne doit être interprété comme un diagnostic des capacités de
  l'étudiant.

## Architecture

```text
lib/
  controllers/   état et orchestration des écrans (ChangeNotifier)
  core/          configuration API et client HTTP
  data/services/ accès HTTP par ressource
  l10n/          traductions fr/en/ar générées
  models/        modèles de données et sérialisation JSON
  screens/       écrans
  services/      repositories (contrats + implémentations FastAPI)
  theme/         thème clair/sombre et couleurs sémantiques
  widgets/       composants réutilisables (navigation, cartes, graphiques)
```

Gestion d'état : `ChangeNotifier` + `ListenableBuilder`/`AnimatedBuilder`,
injection des repositories par constructeur pour faciliter les tests.

## Tests

```powershell
flutter analyze
flutter test
```

Les tests couvrent les repositories, les écrans, la navigation, la
localisation/RTL, le thème, les calculs affichés et les parcours d'ajout,
modification et suppression.

### Parcours réel sur émulateur Android

```powershell
flutter test integration_test/android_full_flow_test.dart -d emulator-5554 `
  --dart-define=API_BASE_URL=http://10.0.2.2:8001
```

Les commandes de préparation et de capture sont dans le [guide de démonstration](../../demonstration/README.md).

Le test déroule inscription, connexion, profil, deux modules, quatre notes avec
dates et durées, séances automatiques, moyenne pondérée, recommandations,
statistiques, modification, suppression, déconnexion/reconnexion, isolation
entre deux comptes et persistance du thème et de la langue. Il exige une API
joignable depuis l'émulateur ; utiliser une base de test plutôt que la base
réelle.

Erreur réseau :

```powershell
flutter test integration_test/android_network_error_test.dart -d emulator-5554 `
  --dart-define=API_BASE_URL=http://10.0.2.2:9
```
