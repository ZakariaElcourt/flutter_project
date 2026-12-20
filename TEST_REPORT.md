# Journal des vérifications · 13 décembre 2026

## Exécution et périmètre

PowerShell, dépôt de travail avec modifications préexistantes. Backend depuis backend, Python de venv/Scripts, option -B. Variables de processus APP_ENV=test, JWT éphémère, DATABASE_PATH, CHAT_DB_PATH et UPLOADS_DIR sous un répertoire temporaire unique à chaque série. conftest et fixtures créent aussi leurs ressources isolées. Aucun lancement du serveur applicatif sur son port habituel. Aucune migration sur la base réelle. Flutter depuis frontend/ai_learning_dashboard. Un tiret indique un décompte sans objet ou indisponible.

|Commande ou sonde|Réussis|Échecs|Ignorés|Preuve et suites|
|---|---:|---:|---:|---|
|venv/Scripts/python.exe -B -m pytest -q -p no:cacheprovider --tb=no --disable-warnings|34|0 assertion, 107 erreurs|0|10,78 s. PermissionError de préparation dans le bac à sable, 2 sous-tests réussis.|
|Même commande avec --basetemp "$d/pytest" hors bac à sable, dossier inédit|141|0|0|43,49 s et 2 sous-tests réussis.|
|python -B - avec pytest.main, -q -p no:cacheprovider --tb=no --basetemp temporaire et middleware en mémoire|141|0|0|32,75 s, 2 sous-tests, un avertissement de réécriture anyio déjà importé par la sonde. Même suite, ne pas additionner.|
|flutter analyze --no-pub suivi de flutter test --no-pub -r expanded|—|—|—|Première invocation sans bilan récupéré, non comptée.|
|flutter --no-version-check analyze --no-pub|—|—|—|No issues found, 135,9 s.|
|flutter --no-version-check test --no-pub -r expanded|145|0|0 signalé|01:21 +145 All tests passed.|
|flutter --no-version-check test --no-pub -r expanded chemin_temporaire/audit_test.dart|1|0|0|live chain, sortie 0. Une ligne MAT confirmée par requête SQLite indépendante.|
|adb devices via le chemin du processus actif|—|—|—|Liste vide. Aucun lancement sur téléphone, émulateur ou session existante.|
|venv/Scripts/python.exe -B - avec TestClient, scénarios ci-dessous|—|—|—|Deux séries de sondes HTTP, hors compte pytest. Première tentative préalable arrêtée avant démarrage par comparaison textuelle de chemins. Égalité des chemins résolus ensuite imposée.|

**Chaîne réelle.** Un unique Uvicorn temporaire dans un thread, socket 127.0.0.1 avec port attribué par le système. Test Dart externe au dépôt utilisant ApiClient, AuthService.register, setAuthToken, ModuleApiService.createModule et getModules. Vérification du code de l'unique module renvoyé et du nombre de lignes côté base. Arrêt demandé en finally, processus terminé. Prouve une écriture et lecture réelles depuis les services Flutter. Aucun rendu de page ou stockage natif de jeton dans cette sonde.

La première commande Flutter bloquée a été arrêtée après identification stricte des deux processus de l'audit, une fois les relances réussies. Le contrôle de propriété n'a affiché qu'un booléen.

Deux contrôles complémentaires depuis backend ont réussi. `venv/Scripts/python.exe -B -m pip check` indique « No broken requirements found ». La commande suivante a renvoyé True et les métriques détaillées dans le rapport principal. Aucun artefact écrit.

```powershell
venv/Scripts/python.exe -B -c "from scripts.train_oulad_first_two_tree import train; import pathlib,json; r=train(pathlib.Path('../dataset'));print(r==json.loads(pathlib.Path('app/ml/pretrained/oulad_first_two_tree.json').read_text()), r['evaluation']['model'])"
```

## Couverture HTTP observée

Relevé du middleware sur la deuxième exécution réussie. Méthode sans chiffre = aucune réponse enregistrée par ce middleware durant pytest. Les essais complémentaires suivent. Les codes 4xx incluent les refus attendus. Un succès ne couvre pas toutes les variantes d'une opération.

```text
 /modules/ get200 post201,409,422
/modules/{module_id} get200,404 put200,404,409,422 delete204,404
/auth/register post
/auth/login post
/auth/me get
/chat/conversations get200,401 post201
/chat/conversations/{key} get200,404 patch put200 delete404
/chat/conversations/{key}/documents post201,422
/chat/conversations/{key}/documents/{document_id} delete204,404
/chat/conversations/{key}/messages post201,404
/preferences/ get200,404 put200,404,422 post201,404,409,422
/profile/ get200,404 put200 post201,409,422
/profile/avatar post200,404,413,415
/assessments/ get200 post201,404,422
/assessments/{assessment_id} get200,404 put200,404,422 delete204,404
/dashboard/ get200
/statistics/ get200,404,422
/statistics/modules get200
/statistics/modules/{module_id} get200,404
/recommendations/ get200,404,422
/recommendations/{module_id} get200,404,422
/ai/train post200
/ai/status get200
/ai/decision-tree get200
/ai/predict/{module_id} get200,404
/ai/clusters get200
/ai/insights get200
/study-sessions/ get200 post201,404,422
/study-sessions/{session_id} get200,404 put200,404,422 delete204,404
/ get
/health get
```

Complément TestClient sur deux bases neuves, avec comptes distincts. POST /auth/register 201, /auth/login 200, GET /auth/me 200, GET / et /health 200, GET /docs et /openapi.json 200. PATCH /chat/conversations/1 avec titre valide 200, DELETE 204 puis GET 404. Ainsi chaque opération des 48 du schéma a au moins un succès observé sur l'ensemble. OPTIONS avec Origin http://localhost:3000 et demande PATCH donne 400. Vérifier à nouveau après alignement CORS.

## Assistant et latences

PDF synthétique à une page de texte sur la photosynthèse, envoi distant désactivé. Fournisseur remplacé en mémoire par ChatUnavailable pour tester le repli. Les durées sont des observations uniques de perf_counter autour de TestClient, sans réseau, sans charge et sans percentile.

|Action|Réponse|ms|
|---|---|---:|
|Inscription puis connexion A|201 puis 200|125,6 puis 79,1|
|Création module, tableau de bord, statistiques, recommandations, insights|201 puis quatre 200|32,1 / 13,6 / 8,7 / 7,5 / 14,6|
|Conversation puis fichier .bin puis PDF|201 / 422 / 201|201,5 / 29,5 / 199,3|
|Bonjour, fournisseur indisponible|503 attendu|13,3|
|Notes et progression, compte vide|201, moyenne indisponible|36,7|
|Question photosynthèse puis résumé|201 chacun, une source et extraits locaux, synthèse générative non vérifiée|30,5 / 27,6|
|Question de supraconductivité|201, zéro source, absence signalée|27,7|
|Compte B lit conversation puis module de A|404 / 404|8,3 / 5,0|

## Autres preuves et lacunes

- tests/test_calculations.py couvre moyenne pondérée, absence de note, cumul et dates. test_statistics.py recalcule par période. test_ai.py couvre entraînement, absence de données, historique sans fuite future, bornage et relecture. test_chat.py contrôle citations, confidentialité et requêtes académiques. test_migrations.py et test_sqlite_constraints.py utilisent leurs bases de travail.
- test/api_client_test.dart, auth_navigation_test.dart, widget_test.dart, study_auth_layout_test.dart et dashboard_responsive_test.dart couvrent notamment erreurs, navigation, chargement, vide, reprise et tailles. Les doubles de repository ne valident pas le réseau réel.
- Inspection par git status --short, git ls-files, rg, Get-ChildItem, Get-Content et sqlite3 en mode ro et immutable. Synthèse SQL dans AUDIT_REPORT.md. Une demande de lecture d'arguments de processus a été rejetée par la revue automatique pour risque de divulgation. Aucun argument privé requis pour les résultats.
- integration_test/android_full_flow_test.dart et android_network_error_test.dart non lancés faute de cible. Aucune capture, mesure de démarrage, mémoire, FPS, batterie, Profile ou Release. Rejouer ces deux suites sur appareil dédié avec API_BASE_URL isolée. Aucun appel Gemini réel. Une validation distante du coût, délai, résumé et résistance aux instructions contradictoires nécessite autorisation et budget.
- Les scripts de sonde étaient éphémères. Seuls les six rapports sont livrés. Ces résultats concernent l'état local du jour, sans garantie de reproductibilité depuis le seul dernier commit.
