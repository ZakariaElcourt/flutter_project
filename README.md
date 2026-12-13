# AI Learning Dashboard

Mini-projet universitaire de l’**ENIAD**, cycle ingénieur **Intelligence Artificielle**, module **Développement Mobile**. Suivez les modules, les notes et les séances, puis consultez les statistiques, les recommandations et l’assistant pédagogique. Ce projet n’est pas destiné à un déploiement commercial.

## Fonctionnalités et structure

- Connexion JWT, modules, notes et séances; statistiques, export PDF et conseils.
- Trois analyses ML, assistant Gemini/RAG et citations; parcours local sans clé.
- Interface Flutter/Dart en français, anglais et arabe (RTL).

| Dossier | Contenu |
|---|---|
| **backend/app/** | API FastAPI/Python, SQLAlchemy, SQLite, services ML et RAG |
| **backend/app/ml/pretrained/** | Deux modèles partagés OULAD au format JSON |
| **backend/migrations/** et **backend/tests/** | Migrations historiques et tests Python |
| **frontend/ai_learning_dashboard/** | Client Flutter, ressources, tests et intégration Android |
| **CHATBOT.md** | Modes, confidentialité et scénario sans Gemini |

## Architecture

`Flutter → HTTP/JSON + JWT → FastAPI → SQLAlchemy → SQLite`

- **Flutter** affiche le tableau de bord, les modules, les notes, les séances, les statistiques, les conseils et « Mes analyses intelligentes ». L’interface est disponible en FR/EN/AR.
- **FastAPI** contrôle le compte, valide les entrées, calcule les indicateurs et exécute les modèles côté serveur.
- **SQLite** est sur la machine qui héberge FastAPI, pas dans le téléphone. `learning.db` contient les données académiques. Le chat utilise une deuxième SQLite, `learning.chat.sqlite3` par défaut. Deux appareils connectés au même compte et au même serveur voient les mêmes données après actualisation. Le cache de lecture éventuel ne permet pas d’enregistrer une note hors ligne.

## 1. Démarrer le backend

Prérequis : Python 3.12 et Flutter/Dart compatibles avec `pubspec.yaml` (version utilisée par le projet : Flutter 3.47.8). Sous Windows PowerShell, depuis la racine :

```powershell
cd backend
# Uniquement si l'environnement n'existe pas encore :
py -3.12 -m venv venv
.\venv\Scripts\python.exe -m pip install -r requirements.txt
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
```

Dans `backend/.env`, renseigne un **secret JWT aléatoire et local** d’au moins 32 caractères. Ne le colle pas dans un chat et n’ajoute jamais `.env` à une sauvegarde de rendu. `API_GEMINI` peut rester vide pour démarrer l’API et tester les fonctionnalités locales.

```powershell
.\venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

- Vérification : `http://127.0.0.1:8000/health`. API interactive : `http://127.0.0.1:8000/docs`.
- **Base neuve : démarrer FastAPI normalement.** Il crée le schéma actuel et inscrit la bonne révision Alembic, sans créer de compte ni de note de démonstration.
- **Ne pas exécuter `alembic upgrade head` seul sur une base vide.** La chaîne historique suppose que `modules` et `assessments` existent déjà. Après le démarrage normal, la base est à jour. Ne pas supprimer ou écraser une base existante pour résoudre ce cas.

## 2. Démarrer Flutter

Dans un second terminal, depuis la racine :

```powershell
cd frontend\ai_learning_dashboard
flutter pub get
flutter run
```

Avec les dépendances déjà en cache : `flutter pub get --offline`. Flutter utilise `127.0.0.1:8000` sur Windows/Web et `10.0.2.2:8000` sur l’émulateur Android. Pour un **téléphone physique**, relier le téléphone et le PC au même réseau de confiance, démarrer FastAPI avec `--host 0.0.0.0 --port 8000` et donner à l’app **l’adresse LAN réelle du PC**, sans suffixe `/api/v1` :

```powershell
flutter devices
flutter run -d ID_APPAREIL --dart-define=API_BASE_URL=http://ADRESSE_LAN_DU_PC:8000
```

Avant la démo, ouvrir `http://ADRESSE_LAN_DU_PC:8000/health` dans le navigateur du téléphone. Pour un APK de démo, utiliser `flutter build apk --debug` avec le même `--dart-define`, puis installer l’APK construit. HTTP en clair est réservé à la démo debug sur un réseau de confiance. La configuration Android release n’est pas destinée à une publication en boutique. Aucun changement de pare-feu n’est nécessaire pour suivre ces instructions si le réseau permet déjà la connexion; autrement, utiliser un réseau de démo déjà autorisé ou l’émulateur.

## 3. Comprendre les analyses et le chatbot

| Analyse | Données et résultat |
|---|---|
| **Arbre de décision** | Priorité de révision. Le modèle partagé OULAD lit la moyenne des deux premières notes, pas une probabilité d’échec. Un modèle individuel compatible est utilisé en priorité. |
| **Régression linéaire** | Estimation de la prochaine note sur 20. Elle utilise la dernière note, la moyenne précédente et le rang de l’évaluation; au moins deux notes sont nécessaires. Modèle individuel compatible ou modèle partagé OULAD. |
| **K-Means** | Regroupe les modules du compte selon les notes, leur évolution et le temps saisi. Recalcul à partir des données actuelles; au moins trois modules avec deux notes chacun et des profils différents. Aucun entraînement OULAD pour K-Means. |

Les modèles partagés ont été évalués sur OULAD, pas sur les étudiants de l’ENIAD. Les recommandations obéissent à des règles pédagogiques, indépendantes de Gemini.

Le RAG importe un document, trouve des passages localement, puis répond avec des références. Le mode étudiant et le mode hybride restent locaux. Le mode général peut envoyer la question et une partie de son historique à Gemini. L’envoi d’extraits documentaires est **désactivé par défaut**. N’activer `CHAT_ALLOW_REMOTE_DOCUMENTS=1` que pour un document non confidentiel dont l’envoi est autorisé. Ne pas saisir de données privées dans une question générale. Voir [CHATBOT.md](CHATBOT.md).

## 4. Démonstration universitaire

1. Créer un compte de démonstration neuf. Créer au moins trois modules avec deux notes chacun et des résultats variés.
2. Ajouter une note avec durée d’étude. Montrer la moyenne mise à jour et la séance liée, sans double comptage.
3. Ouvrir **Mes analyses intelligentes** : priorité, note estimée et groupes. Expliquer qu’un groupe décrit des modules, pas les capacités d’une personne.
4. Afficher les statistiques et ouvrir le PDF sur le téléphone. Si PC et téléphone sont utilisés, modifier une note sur PC, puis actualiser Android.
5. Montrer le chatbot avec un **TXT ou PDF texte synthétique** : importer un document indiquant « Le projet Orion coûte 70 euros », poser « Combien coûte Orion ? », ouvrir la citation. L’essai local fonctionne sans clé si l’envoi d’extraits reste désactivé. Pour démontrer un appel réel à Gemini, il faut une clé locale et un quota disponible; ce n’est pas exigé pour le rendu.

### Tests et sauvegarde

`pytest` côté backend; `flutter analyze` et `flutter test` côté app. Réserver les bases temporaires et les fichiers synthétiques aux tests.  Ne jamais archiver le dossier de travail complet ou son historique Git : exclure les deux bases, sauvegardes, uploads, jeux de données privés, clés et modèles individuels. Les deux JSON OULAD de `backend/app/ml/pretrained/` doivent rester inclus.

## Vérifications de la version stable

- Suite Python terminée avec code 0 : 193 tests collectés.
- Analyse Flutter sans anomalie, 161 tests Flutter réussis.
- Copie sans base existante : démarrage FastAPI, compte et notes synthétiques, OULAD, K-Means et RAG local vérifiés. Douze tests Flutter de connexion/navigation réussis depuis cette copie.
- Le build Android stabilisé a ensuite été installé et testé sur un téléphone par l’auteur.

Le RAG ne fait pas d’OCR et les citations restent à vérifier. Les métriques OULAD ne mesurent pas la précision sur les étudiants de l’ENIAD. Les écritures mobiles nécessitent un backend joignable; le chat général dépend de la clé Gemini, du réseau et du quota.
