# Phase 1.1 — Sécurisation du dépôt et stabilisation initiale

13 décembre 2026 · AI Learning Dashboard

**B1/S8 corrigé. Les quatre sauvegardes restent dans l'index et sur disque.** Les six rapports AUDIT_REPORT, FUNCTIONALITY_MATRIX, SECURITY_AUDIT, TEST_REPORT, UI_UX_AUDIT et DEVELOPMENT_ROADMAP ont servi de référence. Cette phase se limite aux exclusions Git, à l'exemple de configuration et à CORS.

## 1. Problèmes identifiés

Le dépôt présentait 163 entrées dans git status --short au démarrage, dont des changements locaux dans backend/.env.example, backend/.gitignore et backend/app/main.py. Aucun changement préparé dans l'index. Absence de .gitignore à la racine et directement dans frontend/. Le fichier de backend couvrait déjà learning.db, la base de chat par défaut, uploads, .env et les modèles personnels du dossier saved_models. Celui de frontend/ai_learning_dashboard couvrait les fichiers générés Flutter. Les règles Android protégeaient notamment key.properties.

Quatre sauvegardes étaient suivies et le sont toujours. L'audit précédent relevait une ligne de profil dans chacune des deux dernières. Leur contenu nominatif n'a pas été consulté durant cette phase.

- `backend/learning.db.post-alembic-3342bcc42beb.db`
- `backend/learning.db.pre-alembic-3342bcc42beb.db`
- `backend/learning.db.pre-alembic-a91d2c7f5e10.db`
- `backend/learning.db.pre-auth-final.db`

Autres surfaces à protéger ou examiner avant diffusion :

|Emplacement|Nature et décision|
|---|---|
|backend/.env, variantes locales, clés de signature|Configuration privée, exclue. Conserver uniquement un modèle vide dans Git.|
|backend/learning.db, learning.chat.sqlite3 et journaux|Comptes, notes, conversations, extraits et vecteurs potentiellement personnels. Exclusions généralisées.|
|backend/uploads, avatars, private_documents et private_exports|Images, cours et rapports potentiellement identifiants. Garder les documents privés dans ces emplacements protégés ou hors dépôt.|
|backend/app/ml/saved_models|Artefacts joblib propres aux comptes. Préserver le .gitkeep et les deux modèles partagés JSON de app/ml/pretrained.|
|demonstration/captures et demonstration/demonstration.mp4|Huit images et une vidéo non suivies. Protection préventive, aucune conclusion sur leur contenu visuel. README reste publiable après revue.|
|dataset/*.csv|Fichiers OULAD déjà suivis dont studentInfo, studentAssessment, studentRegistration et studentVle. Examiner licence, identifiants pseudonymisés et conditions de redistribution avant publication. Aucun retrait décidé.|

## 2. Corrections effectuées

### Git et clés

Un .gitignore commun couvre les variantes .env avec exception .env.example, clés et magasins de signature, bases SQLite et fichiers annexes, artefacts privés et médias de démonstration. Les règles spécifiques existantes de backend et Flutter sont conservées. Les extensions PDF, CSV, PNG et JSON ne sont pas bloquées globalement pour préserver les ressources légitimes.

app/core/config.py charge backend/.env avec dotenv puis lit JWT_SECRET_KEY via l'environnement et impose au moins 32 caractères. app/core/security.py utilise cette configuration. app/services/chat_provider.py lit API_GEMINI, puis GEMINI_API_KEY en secours. Les valeurs vides n'autorisent pas une requête Gemini. Le modèle .env.example contenait une valeur JWT illustrative de longueur suffisante pour être acceptée. Elle a été retirée. Le modèle indique la priorité des noms Gemini et désactive explicitement l'envoi documentaire distant. Une nouvelle installation doit générer un secret JWT aléatoire unique avant démarrage. Le .env actif reste inchangé.

Le contrôle local a recherché les valeurs configurées et des signatures de clés, de JWT et de clés privées sans afficher de valeur. Aucun secret intégré identifié dans les sources Flutter examinées. Le balayage initial des fichiers suivis et non ignorés excluait les CSV et fichiers de plus de 10 Mo. Une vérification complémentaire des 520 objets de type blob des deux commits accessibles localement a recherché les valeurs JWT et Gemini locales et la signature usuelle des clés Google. Aucune correspondance. Aucun chemin .env privé retrouvé dans cet historique. Les données hors Git, anciennes valeurs inconnues, copies distantes et binaires distribués ne sont pas certifiés.

**Rotation** — Aucun indice de publication des deux valeurs locales actuelles dans cet historique. Si la valeur illustrative de l'ancien modèle a servi dans un environnement, remplacer immédiatement le secret JWT de cet environnement et prévoir la reconnexion. Révoquer et renouveler toute clé Gemini antérieurement partagée ou présente dans des journaux publics. Aucune rotation effectuée.

### CORS

backend/app/api/chat.py associe PUT et PATCH à rename_conversation avec le même titre et le même utilisateur authentifié. Flutter emploie PUT dans ChatRepository.rename. Le middleware de backend/app/main.py autorise désormais aussi PATCH. Liste et expression régulière des origines, en-têtes et allow_credentials=False inchangés. Cette autorisation de méthode appartient au middleware global. Les routes et contrôles d'identité restent inchangés.

Le test paramétré de backend/tests/test_config.py envoie OPTIONS sur /chat/conversations/1 avec demande PATCH ou PUT et en-têtes Authorization et Content-Type. Il exige 200, l'origine exacte, la méthode annoncée et l'absence d'autorisation des credentials. Il vérifie aussi 400 et l'absence d'Access-Control-Allow-Origin pour une origine non autorisée. Une prévalidation ne modifie aucune conversation.

## 3. Fichiers modifiés par cette phase

|Fichier|Modification|
|---|---|
|.gitignore|Création des exclusions communes|
|backend/.env.example|Champs sensibles vides et explications, conservation des autres réglages locaux|
|backend/app/main.py|Ajout de PATCH à allow_methods|
|backend/tests/test_config.py|Deux cas de prévalidation issus d'un test paramétré|
|PHASE_1_1_REPORT.md|Présent bilan|

Aucun changement de code Flutter, modèle ML, schéma ou configuration réseau. Aucun ajout à l'index, retrait, commit, push, reset, clean ou réécriture d'historique.

## 4. Validation

|Contrôle|Audit du 13 décembre|Phase 1.1|
|---|---|---|
|Backend complet|141 réussis|143 réussis en 30,52 s, zéro échec ou test ignoré. Les deux cas CORS expliquent le delta.|
|Prévalidation ciblée|PATCH 400|Avant modification, PATCH échouait et PUT passait. Après modification, deux réussites en 3,53 s, sept tests hors sélection.|
|Flutter analyze|Aucune anomalie|Aucune anomalie en 6,0 s, sortie 0|
|Flutter test|145 réussis|145 réussis en 52 s, sortie 0. Aucun échec ni test ignoré signalé.|
|Git|Quatre sauvegardes suivies|Quatre toujours présentes sur disque, les quatre couvertes par les nouvelles règles. Index inchangé.|

Commandes principales, avec un dossier temporaire inédit à chaque exécution Python. Les variables de processus DATABASE_PATH, CHAT_DB_PATH, UPLOADS_DIR et JWT_SECRET_KEY ont été isolées. APP_ENV=test, origine locale explicite, expression CORS désactivée dans le processus de test et clés Gemini neutralisées. Aucune migration sur les bases réelles ni appel Gemini. Validation Flutter sur le code client inchangé, lancée en parallèle de la préparation des corrections backend.

```powershell
# Depuis backend avec les variables de test isolées
venv/Scripts/python.exe -B -m pytest -q -p no:cacheprovider --tb=no --basetemp "$d/pytest" -v
venv/Scripts/python.exe -B -m pytest -q -p no:cacheprovider --tb=no --basetemp "$d/pytest" tests/test_config.py -k conversation_rename -vv
# Depuis frontend/ai_learning_dashboard
flutter --no-version-check analyze --no-pub
flutter --no-version-check test --no-pub -r expanded
```

git ls-files -ci --exclude-standard énumère exactement les quatre sauvegardes. git check-ignore --no-index a confirmé les exclusions sur des chemins de test, notamment .env de plusieurs niveaux, journaux WAL/SHM, images, documents, modèles, magasin Android et vidéo. Les modèles .env.example, le JSON OULAD testé, main.dart et le README de démonstration restent admissibles. L'empreinte de git ls-files -s est identique avant et après, git diff --cached --stat reste vide. git diff --check n'a signalé aucune erreur sur les fichiers suivis modifiés dans cette phase.

## 5. Risques restants

Les exclusions ne dépublient aucun fichier déjà suivi et ne protègent ni une copie manuelle ni un ajout forcé. Les données exportées ailleurs peuvent encore se retrouver dans Git. Les sauvegardes déjà présentes dans les commits demeurent accessibles à leurs lecteurs. Les avatars servis par /uploads et les limites de requêtes restent à traiter séparément. Le transport LAN HTTP en développement demeure en clair.

## 6. Actions nécessitant autorisation

**Procédure préparée, non exécutée.** Après accord explicite, depuis la racine, contrôler que les quatre copies sont présentes, que l'index n'a pas reçu d'autres changements inattendus et que la simulation ne cible que ces fichiers. Arrêter en cas de divergence. Aucune option de forçage.

```powershell
$copies = @(
  'backend/learning.db.post-alembic-3342bcc42beb.db'
  'backend/learning.db.pre-alembic-3342bcc42beb.db'
  'backend/learning.db.pre-alembic-a91d2c7f5e10.db'
  'backend/learning.db.pre-auth-final.db'
)
foreach ($file in $copies) {
  if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Copie absente" }
}
git diff --cached --name-status
git rm --cached --dry-run -- $copies
```

Après validation du résultat et autorisation du retrait, seule la commande `git rm --cached -- $copies` serait nécessaire pour retirer ces chemins de l'index local. Vérifier ensuite `git diff --cached --name-status`, `git ls-files -- $copies` et la présence sur disque des quatre copies avec Test-Path. L'index montrerait quatre suppressions préparées. Prévenir les collaborateurs avant toute diffusion future de cette suppression pour préserver leurs copies. Une éventuelle intervention sur l'historique, une rotation des clés ou la publication de médias relèvent de décisions distinctes.

## 7. Impact fonctionnel et réseau

Flutter conserve API_BASE_URL fourni par --dart-define, y compris l'adresse LAN existante. Sans surcharge, ApiConfig utilise 10.0.2.2:8000 sur Android, prévu pour émulateur. Le téléphone physique continue de nécessiter l'adresse joignable du serveur de développement. Le manifeste principal déclare INTERNET. Debug autorise explicitement le trafic en clair. Profile déclare aussi INTERNET sans reprendre cette exception Debug. Release hérite du manifeste principal sans exception HTTP explicite observée. La politique effective dépend du manifeste fusionné et de la plateforme. Aucun changement Windows, ADB, DNS, IPv6, pare-feu ou application installée. Aucune session active redémarrée.

Le changement concerne la prévalidation web. Le parcours Android natif PUT et la configuration LAN restent identiques dans les sources. Aucun essai physique, build Profile ou Release, redémarrage de serveur actif ou test du fournisseur réel pendant cette phase. Les résultats CORS concernent les instances de test.

## 8. Recommandations pour la phase 1.2

1. Après validation, retirer uniquement les quatre sauvegardes de l'index et contrôler l'archive destinée au jury. Revoir les médias et droits du dataset avant diffusion.
2. Préparer un profil Release avec API_BASE_URL HTTPS et un certificat reconnu, par exemple via un proxy local de test. Conserver la configuration LAN Debug. En production, déclarer les origines web HTTPS exactes et désactiver la regex de développement.
3. Tester sur un appareil dédié la connexion, le renommage PUT, la perte réseau et la reprise. Évaluer séparément le contrôle d'accès aux avatars et les quotas.

Fin de phase. Aucune action de phase 1.2 engagée.
