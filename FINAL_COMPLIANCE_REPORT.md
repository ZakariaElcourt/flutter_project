# Conformité finale du mini-projet 10 · AI Learning Dashboard

ENIAD Berkane · Développement mobile multiplateforme · 14 décembre 2026

**Décision de recette.** Les deux écarts identifiés dans [l’audit](AUDIT_CAHIER_DES_CHARGES_ENIAD.md) ont été corrigés. La validation physique Android reste ouverte. La version de travail a été conservée avec ses modifications locales. Ce bilan porte sur les changements de cette intervention.

## 1. Causes et corrections

**Mention illustrative.** Le composant d’explication utilisait une clé qui indiquait seulement la provenance pédagogique. Les trois traductions de cette clé ont été actualisées. La version française affiche « Résultat illustratif · Conseil fondé sur des règles pédagogiques ». L’encart existant conserve les seuils, motifs et avertissements. Dans les analyses IA, la mention est placée dans la section des conseils et laisse les sorties prédictives distinctes.

Le moteur de conseils utilise toujours les règles du serveur, quelle que soit la disponibilité du ML. La liste filtrée et les réponses relues depuis le cache empruntent le même rendu. Sur la page des recommandations, une liste vide conserve l’explication et indique l’absence de conseil. Une erreur de chargement propose de réessayer. Dans les analyses IA, les états vide et erreur de la section des conseils n’inventent aucun résultat. Le retour depuis les détails recharge les recommandations avec les filtres actifs, y compris après une correction.

**Durée d’étude.** Le modèle de transport recevait les minutes, mais la conversion vers ModuleAssessment les omettait. ModuleAssessmentInput et le dialogue ne permettaient pas de les saisir. Le champ « Durée d'étude (minutes) » est désormais traduit en français, anglais et arabe et prérempli en modification. Il reprend la validation du Dashboard pour les entiers positifs ou nuls. Un champ vide ou négatif est refusé.

## 2. Flux Flutter, FastAPI et SQLite

1. Flutter lit study_duration depuis l’API. Une ancienne réponse sans durée ou avec une durée nulle affiche 0. La conversion locale conserve la valeur.
2. À la création, Flutter envoie les minutes sur POST /assessments/. À la modification, PUT /assessments/{id} transmet une nouvelle durée uniquement si elle a changé. Une correction du score seul omet la clé. Une saisie explicite de 0 remplace une durée positive.
3. Le [service des évaluations](backend/app/services/assessment_service.py) synchronise la séance liée par assessment_id. Une durée positive crée ou met à jour cette séance. Zéro ou la suppression de la note enlève la séance liée. Les séances indépendantes restent distinctes.
4. Le cumul utilise les séances, sans additionner une seconde fois la durée des évaluations. Le contrôleur recharge les détails après mutation. Les onglets Dashboard, Séances et Statistiques se rechargent à leur ouverture. Les recommandations sont relues au retour des détails.

| Opération sur le module vierge | Durée enregistrée | Séances liées | Dashboard API | Valeur affichée en test Flutter |
|---|---:|---:|---:|---|
| Création | 25 | 1 | 25 min | 0 h 25 min |
| Durée corrigée | 40 | 1 | 40 min | 0 h 40 min |
| Score seul corrigé | 40 | 1 | 40 min | 0 h 40 min |
| Suppression | Évaluation absente | 0 | 0 min | 0 h 00 min |

Le test FastAPI lit directement les tables assessments et study_sessions dans SQLite temporaire et vérifie les réponses API. Les tests Flutter vérifient séparément le dialogue, le JSON réseau et le rendu des totaux avec un dépôt de test. La communication réelle entre téléphone et serveur reste à valider.

## 3. Scénario officiel ENIAD

[Tests permanents](backend/tests/test_assessments.py) · test_eniad_learning_path et test_linked_duration_lifecycle. Deux modules de coefficient 2,5, cinq notes du 1er au 3 mai 2026, 60 minutes chacune.

| Notes Dart | Moyenne Dart | Écart | Priorité Dart | Moyenne générale | Séances et temps |
|---|---:|---:|---|---:|---|
| 14, 11, 8 | 11 | −3 | Forte | 12,75 | 5 · 300 min |
| 14, 11, 11 | 12 | 0 | Aucune règle active | 13,25 | 5 · 300 min |
| 14, 11, 17 | 14 | +6 | Faible | 14,25 | 5 · 300 min |

Flutter conserve 13 et 16, soit 14,5 de moyenne, +3 et une priorité faible. Après correction, le filtre Dart du 1er au 2 mai inclus rétablit 12,5, −3 et la priorité forte. Les notes −1 et 21 sont refusées avec HTTP 422, les bornes 0 et 20 sont acceptées. Sans note, la moyenne est absente. Une note unique donne une tendance indisponible. Deux dernières notes identiques donnent un écart numérique de 0.

## 4. Résultats et couverture

### Vérification finale du seuil personnalisé

Le sujet ENIAD donnait **10/20** comme exemple de seuil pour une priorité forte. À la demande du porteur du projet, **12/20 est désormais le seuil pédagogique utilisé**. Une moyenne strictement inférieure à 12 signale un module à retravailler. À partir de 12, la moyenne seule ne déclenche plus d’alerte. La pondération et la formule des moyennes sont inchangées.

| Valeur sur 20 | Alerte de moyenne faible | Recommandation avec une seule note | Profil pédagogique à variation nulle |
|---|---|---|---|
| 0 | Oui | Forte | À revoir |
| 9,99 | Oui | Forte | À revoir |
| 10 | Oui | Forte | À revoir |
| 11,99 | Oui | Forte | À revoir |
| 12 | Non | Information | À consolider |
| 12,01 | Non | Information | À consolider |
| 20 | Non | Information | Solide |

Les deux dernières colonnes correspondent à deux contrôles distincts. Avec une seule note, la variation est inconnue. Pour vérifier l’interprétation des profils dans les analyses, la variation a été fixée à zéro dans un appel direct aux fonctions de contexte pédagogique. Aucun modèle n’est nécessaire pour ce contrôle. Sans note, la moyenne reste absente, la carte ne déclenche aucune alerte et la recommandation est informative.

**Écart corrigé.** Le formateur Flutter arrondissait systématiquement au dixième. Ainsi, 11,99 et 12,01 apparaissaient tous deux comme 12,0. Le formateur partagé conserve maintenant le centième utile sur le Dashboard, les cartes, les statistiques, les recommandations et lors du préremplissage de la note. Le seuil s’applique à la moyenne de module renvoyée au centième par FastAPI.

| Zone vérifiée | Constat |
|---|---|
| Dashboard, modules et statistiques | Les routes renvoient la même moyenne pour le module unique testé. Les cartes et les couleurs du Dashboard utilisent 12. Les statistiques présentent les résultats sans appliquer un second seuil de réussite. |
| Recommandations | À moyenne élevée, 20 puis 19 déclenchent une priorité moyenne, 20 puis 17 une priorité forte. La baisse reste indépendante du seuil. |
| Analyses intelligentes | Le contexte pédagogique et l’interprétation des groupes utilisent 12. Le seuil appris de 14,25 sur les deux premières notes dans l’arbre OULAD correspond à un signal expérimental distinct. Les paramètres et les fichiers des modèles sont inchangés. |
| Orion | La branche étudiante appelle le même service de recommandations. Le test local passe de deux notes de 11,99 à 11,99 et 12,01, soit 12 de moyenne. Le conseil « Renforcer les acquis » disparaît sans appel au fournisseur. |
| FR, EN et AR | Les messages de module faible, les explications des règles et le motif chiffré indiquent 12 dans les trois langues. |

**Occurrences conservées.** Aucun ancien test de réussite à 10/20 n’a été trouvé dans les parcours examinés. Le code de compatibilité `BELOW_TEN` accepte d’anciennes réponses dans Flutter. Il ne calcule aucune priorité. Les références historiques à 10 dans les évaluations OULAD, les notes d’exemple, les paramètres de pagination et les dimensions graphiques ont été conservés. Les anciennes réponses hors ligne peuvent garder leur texte d’origine jusqu’à une actualisation en ligne.

**Scénario ENIAD.** Les résultats de la section 3 restent valides. À 11, la moyenne de Dart justifie maintenant à elle seule une priorité forte, en plus de la baisse de 3 points. À 12 et variation nulle, aucune règle ne s’applique. À 14 et variation +6, l’encouragement reste actif. Le filtre ramenant la moyenne à 12,5 rétablit la priorité forte uniquement à cause de la baisse. Les cinq séances totalisent toujours 300 minutes.

### Bilan automatisé

| Contrôle | Audit initial | Avant vérification finale | Résultat final à 12/20 |
|---|---:|---:|---:|
| pytest | 197 tests et 2 sous-tests | 202 tests et 2 sous-tests | **209 tests et 2 sous-tests réussis** |
| flutter test | 161 tests | 167 tests | **168 tests réussis** |
| flutter analyze | Aucune anomalie | Aucune anomalie | **Aucune anomalie** |

Le nouveau test du contexte étudiant d’Orion a d’abord échoué lors de la préparation des données. Après correction du déballage des cinq valeurs de la fixture, le test ciblé puis la suite complète ont réussi. Le code du chatbot et du RAG reste inchangé. Le suivi de l’audit ne contient plus qu’une ligne S4. La validation Android physique reste à effectuer.

Les tests des deux plateformes couvrent les opérations sur les notes, les moyennes, les filtres, les cartes et graphiques, les recommandations explicables et les états sans données. Les six écrans obligatoires sont présents. La mention illustrative et la durée sont désormais couvertes par les tests. Aucun écart fonctionnel obligatoire connu ne subsiste dans les parcours contrôlés.

La suite existante inclut authentification et isolation, modules et doublons, statistiques, séances indépendantes, PDF et CSV, navigation, thèmes, traductions, arbre de décision, régression, K-Means, assistant et RAG. Les tests ML utilisent des données et artefacts temporaires. Les modèles du projet n’ont pas été réentraînés. Le fournisseur Gemini est simulé dans les tests. Aucun appel réel n’a été effectué. Les tests ne mesurent ni la disponibilité externe ni la qualité prédictive en production.

## 5. Fichiers à reporter dans la sauvegarde stable et sur GitHub

Liste commune aux deux destinations, après validation Android. Les chemins Flutter sont relatifs à `frontend/ai_learning_dashboard/`. Conserver aussi les changements locaux antérieurs dont dépend cette version. Vérifier les fichiers non suivis, notamment le dossier integration_test.

- Racine du projet · `FINAL_COMPLIANCE_REPORT.md`, `backend/tests/test_assessments.py`
- Contrôle final du seuil · `AUDIT_CAHIER_DES_CHARGES_ENIAD.md`, `backend/tests/test_recommendations.py`, `backend/tests/test_chat_context.py` et, sous Flutter, `lib/models/dashboard_models.dart`, `test/modules_screen_test.dart`, `test/localization_test.dart`
- Écrans · `lib/screens/ai_insights_screen.dart`, `lib/screens/recommendations_screen.dart`, `lib/screens/module_details_screen.dart`
- Données · `lib/models/api/assessment_model.dart`, `lib/models/module_details_models.dart`, `lib/services/module_details_repository.dart`
- Traductions · `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb`, `lib/l10n/app_ar.arb`
- Sorties générées · `lib/l10n/app_localizations.dart`, `lib/l10n/app_localizations_fr.dart`, `lib/l10n/app_localizations_en.dart`, `lib/l10n/app_localizations_ar.dart`
- Tests Flutter · `test/api_models_test.dart`, `test/ai_insights_repository_test.dart`, `test/module_details_repository_test.dart`, `test/module_details_screen_test.dart`, `test/recommendations_screen_test.dart`, `test/widget_test.dart`
- Parcours Android · `integration_test/android_full_flow_test.dart`

Aucune modification de la logique backend, du schéma SQLite, des données réelles, du réseau Windows, des modèles, du chatbot ou du RAG. Aucun déploiement, commit, push ou changement de la sauvegarde stable. Ne transférer ni secrets, ni bases de test, ni caches de compilation.

## 6. Reproduction des contrôles

Dans PowerShell, depuis la racine du projet, avec le venv et les dépendances Flutter déjà installés.

```powershell
Set-Location backend
$env:DATABASE_PATH = Join-Path $env:TEMP ("eniad-" + [guid]::NewGuid() + ".db")
$env:API_GEMINI = ' '
$env:GEMINI_API_KEY = ' '
.\venv\Scripts\python.exe -m pytest -v --basetemp=".pytest_cache/run-$([guid]::NewGuid())"
Set-Location ..\frontend\ai_learning_dashboard
flutter gen-l10n
flutter analyze --no-pub
flutter test --no-pub -r expanded
```

## 7. Reconstruction et recette sur Android physique

Utiliser un téléphone de test avec débogage USB autorisé et le même réseau local que le PC. Utiliser uniquement des comptes fictifs. Les commandes suivantes utilisent le mode debug pour le HTTP local. Aucune modification du pare-feu ni de la configuration réseau n’est prévue.

**Terminal 1 · FastAPI temporaire.** Saisir l’adresse IPv4 locale du PC accessible depuis Android. Garder cette fenêtre ouverte.

```powershell
Set-Location 'C:\Users\USER\Desktop\ENIAD\MOBILE\AI_Learning_Dashboard\backend'
$ip = Read-Host 'IPv4 locale du PC'
$port = 8001
$demo = Join-Path $env:TEMP ("eniad-android-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $demo | Out-Null
$env:APP_ENV = 'development'
$env:DATABASE_PATH = Join-Path $demo 'demo.db'
$env:UPLOADS_DIR = Join-Path $demo 'uploads'
$env:JWT_SECRET_KEY = [guid]::NewGuid().ToString('N') + [guid]::NewGuid().ToString('N')
$env:API_GEMINI = ' '
$env:GEMINI_API_KEY = ' '
.\venv\Scripts\python.exe -m uvicorn app.main:app --host $ip --port $port
```

**Terminal 2 · Flutter.** Saisir la même IP. Vérifier aussi dans le navigateur du téléphone que l’URL affichée avec /health répond. Utiliser l’identifiant Android fourni par flutter devices.

```powershell
Set-Location 'C:\Users\USER\Desktop\ENIAD\MOBILE\AI_Learning_Dashboard\frontend\ai_learning_dashboard'
$ip = Read-Host 'IPv4 locale du PC'
$api = "http://${ip}:8001"
Write-Output "$api/health"
Invoke-RestMethod "$api/health"
flutter devices
$device = Read-Host 'Identifiant Android'
flutter pub get --offline
flutter gen-l10n
flutter build apk --debug --no-pub "--dart-define=API_BASE_URL=$api"
flutter run --debug --no-pub -d $device "--dart-define=API_BASE_URL=$api"
```

Après avoir quitté flutter run avec q, le parcours d’intégration existant peut être exécuté sur cet appareil de test et une base de démonstration vierge. Il emploie ses propres données fictives. Utiliser une nouvelle instance du terminal 1 pour séparer les scénarios.

```powershell
flutter test integration_test/android_full_flow_test.dart --no-pub -d $device "--dart-define=API_BASE_URL=$api"
```

### Checklist de validation physique encore ouverte

- [ ] Vérifier /health depuis le téléphone et créer un compte de test.
- [ ] Depuis Détails, créer une note à 25 minutes, modifier à 40, modifier le score seul puis supprimer. Vérifier 25, 40, 40 et 0 sur le Dashboard et 1, 1, 1 puis 0 séance liée.
- [ ] Vérifier séparément qu’une séance indépendante demeure après la suppression d’une évaluation liée.
- [ ] Sur un compte vierge, rejouer le tableau de la section 3. Depuis un conseil, ouvrir les détails, corriger puis revenir. Vérifier les nouveaux conseils et le Dashboard sans relancer l’application.
- [ ] Filtrer sur les deux premières dates. Vérifier la priorité forte et la justification de la baisse.
- [ ] Vérifier le badge et les champs en français, anglais et arabe, avec le clavier ouvert sur un écran étroit. Contrôler aussi les conseils dans les analyses IA.
- [ ] Vérifier l’absence de fausse tendance à une seule note, l’égalité des notes, les notes hors limites et le refus des minutes négatives.
- [ ] Consigner appareil, version Android et résultat de la recette. Arrêter le serveur de démonstration avec Ctrl+C.

Le développement s’arrête à cette étape en attente de validation physique.
