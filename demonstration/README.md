# Démonstration du projet

La [démonstration vidéo commentée](demonstration.mp4) et les [captures](captures/)
utilisent l’application Flutter sur Android et sur le Web en format mobile,
avec une base de test. Les comptes et les notes de démonstration sont fictifs.

- [Liste des modules](captures/01-modules.png)
- [Formulaire d’évaluation](captures/02-formulaire.png)
- [Recommandations pédagogiques](captures/03-recommandations.png)
- [Tableau de bord avant la correction](captures/04-tableau-de-bord.png)
- [Séances de révision](captures/05-seances.png)
- [Statistiques](captures/06-statistiques.png)
- [Modification d’une note](captures/07-modification.png)
- [Résultat après correction et suppression](captures/08-resultat-final.png)

## Lancer une instance de test sous Windows

Installez les dépendances Python et Flutter selon les README. Dans PowerShell,
depuis la racine du dépôt, lancez une API avec une base SQLite vierge et des
fichiers propres à cette session.

```powershell
Set-Location backend
$demoDir = Join-Path ([IO.Path]::GetTempPath()) ('ai-learning-demo-' + [guid]::NewGuid())
$env:APP_ENV = 'development'
$env:DATABASE_PATH = Join-Path $demoDir 'demo.db'
$env:UPLOADS_DIR = Join-Path $demoDir 'uploads'
$env:JWT_SECRET_KEY = [guid]::NewGuid().ToString('N') + [guid]::NewGuid().ToString('N')
.\venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8001
```

Le démarrage initialise SQLite. Dans un autre terminal, vérifiez l’API,
puis remplacez `emulator-5554` par l’identifiant affiché par `flutter devices` si
nécessaire.

```powershell
Invoke-RestMethod http://127.0.0.1:8001/health
Set-Location frontend/ai_learning_dashboard
flutter test integration_test/android_full_flow_test.dart -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8001
flutter test integration_test/android_network_error_test.dart -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:9
```

Pour enregistrer les captures pendant le parcours, lancez la commande
suivante depuis le même dossier Flutter. Les trois premières captures peuvent être remplacées par les PNG Android écrits dans
`demonstration/captures/`.

```powershell
flutter drive -d emulator-5554 --driver=test_driver/integration_test.dart --target=integration_test/android_full_flow_test.dart --dart-define=API_BASE_URL=http://10.0.2.2:8001 --dart-define=CAPTURE_DEMO=true
```

## Déroulé de présentation de 6 minutes

| Temps | Manipulation et résultat à montrer |
| --- | --- |
| 0:00–0:45 | Inscrire un compte de démonstration, se connecter et ouvrir le profil. |
| 0:45–1:30 | Ajouter Algorithmique, coefficient 2, et Bases de données, coefficient 1. Montrer la liste des modules. |
| 1:30–2:50 | Saisir quatre évaluations à des dates distinctes. Pour Algorithmique, saisir 14 et 10 avec 90 et 30 minutes. Pour Bases de données, saisir 16 et 8 avec 60 et 45 minutes. |
| 2:50–3:45 | Montrer les quatre séances créées, les 225 minutes et la moyenne pondérée de 12/20. Ouvrir les statistiques, choisir les dates et filtrer par module. |
| 3:45–4:30 | Ouvrir les recommandations, puis choisir une plage de dates pour comparer les priorités. Expliquer les seuils de notes et la tendance. |
| 4:30–5:30 | Passer la première note d’Algorithmique de 14 à 18. La moyenne générale passe à 13,3/20. Supprimer ensuite la note de 10 et constater 16/20 et 195 minutes. |
| 5:30–6:00 | Se déconnecter, se reconnecter et vérifier la persistance des résultats. |

## Préparer l’archive

Incluez le code, les migrations, les README et le dossier de démonstration.
Écartez `backend/.env`, `backend/learning.db`, `backend/uploads/` et les
quatre sauvegardes historiques suivantes. Le fichier volumineux
`dataset/studentVle.csv` est également exclu. Les artefacts OULAD livrés
et le script de reproduction de l’arbre utilisent les autres fichiers.

- `backend/learning.db.post-alembic-3342bcc42beb.db`
- `backend/learning.db.pre-alembic-3342bcc42beb.db`
- `backend/learning.db.pre-alembic-a91d2c7f5e10.db`
- `backend/learning.db.pre-auth-final.db`

Après avoir commité les fichiers de rendu, `git archive --format=zip -o AI_Learning_Dashboard.zip HEAD`
applique l’exclusion des quatre sauvegardes via `.gitattributes`. Les captures
et le guide doivent être inclus dans le commit utilisé pour l’archive.
