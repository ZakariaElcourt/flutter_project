# AI Learning Dashboard — Guide utilisateur

Suivez vos notes et vos séances de révision, repérez les modules à travailler et interrogez l’assistant pédagogique. L’interface est disponible en français, en anglais et en arabe.

**Vous avez reçu l’APK de démonstration ?** Suivez les étapes 1 à 3. Vous n’avez pas besoin de Flutter. Le téléphone utilise le serveur FastAPI de votre ordinateur pour gérer les comptes, enregistrer les données et calculer les analyses. Gardez ce serveur en marche pendant toute la séance.

**Vous partez du code source ?** Suivez l’étape 1, puis la section [Lancer avec Flutter](#lancer-avec-flutter).

## 1. Démarrer le serveur sur le PC

Il vous faut **Python 3.12** et le code de la [branche main](https://github.com/ZakariaElcourt/flutter_project/tree/main). Sur GitHub, sélectionnez **Code → Download ZIP**, puis décompressez l’archive. Ouvrez PowerShell dans le dossier qui contient `backend` et `frontend`.

### Première installation

```powershell
cd backend
py -3.12 -m venv venv
.\venv\Scripts\python.exe -m pip install -r requirements.txt
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
.\venv\Scripts\python.exe -c "import secrets; print(secrets.token_urlsafe(48))"
notepad .env
```

Copiez la valeur aléatoire affichée par l’avant-dernière commande après `JWT_SECRET_KEY=` dans le fichier `.env`. Enregistrez et fermez le fichier. Si une clé existe déjà, conservez-la. Gardez ce fichier privé. Vous pouvez laisser `API_GEMINI` vide pour la démonstration locale.

### À chaque utilisation

Dans PowerShell, depuis le dossier `backend`, lancez le serveur sur un réseau privé de confiance.

```powershell
.\venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Ouvrez [la page de contrôle](http://127.0.0.1:8000/health) sur le PC. Une réponse JSON confirme que le serveur répond. Au premier démarrage, le serveur crée les bases SQLite sur le PC. Aucun compte de démonstration n’est fourni. Pour arrêter le serveur après la séance, appuyez sur **Ctrl+C**.

## 2. Connecter l’APK de démonstration

L’APK Android 7 ou supérieur est fourni séparément. Cette version de démonstration communique en HTTP non chiffré. Utilisez un compte fictif et un mot de passe unique réservé à cet essai.

1. Connectez le PC et le téléphone au même Wi-Fi privé.
2. Sur le PC, ouvrez un deuxième PowerShell et lancez `ipconfig`. Repérez l’adresse IPv4 de la carte Wi-Fi active, par exemple `192.168.1.10`.
3. Sur le téléphone, ouvrez `http://192.168.1.10:8000/health` dans le navigateur en remplaçant l’adresse par celle du PC. Vérifiez que la page répond.
4. Installez et ouvrez **AI-Learning-Dashboard.apk**. Dans **Serveur FastAPI**, saisissez uniquement l’adresse et le port, par exemple `192.168.1.10:8000`. Appuyez sur **Continuer**.
5. Créez un compte avec une adresse e-mail de test et un mot de passe de 12 à 128 caractères. Connectez-vous si l’application vous le demande.

Au redémarrage complet de cet APK, saisissez de nouveau l’adresse du serveur et reconnectez-vous. Vos données restent sur le PC qui héberge le serveur.

## 3. Essayer les fonctionnalités

Dans **Modules**, ajoutez trois matières. Pour chacune, enregistrez deux évaluations à des dates différentes, dans l’ordre chronologique. Vous pouvez utiliser ces données fictives.

| Module | Première note | Deuxième note | Durée de révision |
|---|---:|---:|---:|
| Mathématiques | 8/20 | 10/20 | 45 min |
| Programmation | 15/20 | 17/20 | 90 min |
| Réseaux | 14/20 | 11/20 | 30 min |

- **Tableau de bord** — Vérifiez les moyennes après l’ajout des notes. Modifiez une note pour observer la mise à jour.
- **Séances de révision** — Si vous avez indiqué une durée en ajoutant une note, vérifiez la séance associée avant de saisir du temps supplémentaire.
- **Statistiques** — Comparez les résultats des modules et exportez le bilan en PDF.
- **Conseils et analyses** — Consultez les priorités de révision, puis ouvrez **Mes analyses intelligentes**. L’estimation de la prochaine note nécessite au moins deux notes. Le regroupement K-Means nécessite au moins trois modules avec deux notes chacun et des profils différents. Ces résultats sont indicatifs.
- **Assistant pédagogique** — Importez un fichier texte contenant « Le projet Orion coûte 70 euros. » Demandez « Combien coûte Orion ? » et ouvrez la référence pour vérifier la réponse. Cet essai fonctionne sans clé Gemini. Le mode général peut transmettre la question et une partie de l’historique à Gemini. Évitez les données confidentielles.

## Lancer avec Flutter

Cette option remplace l’installation de l’APK. Préparez le serveur à l’étape 1. Dans un second PowerShell ouvert à la racine du projet, utilisez Flutter avec le SDK Android et un émulateur démarré ou un téléphone connecté en USB avec le débogage activé.

```powershell
cd frontend\ai_learning_dashboard
flutter pub get
flutter devices
```

**Émulateur Android** — Exécutez `flutter run` et sélectionnez l’émulateur. L’application utilise automatiquement `http://10.0.2.2:8000`.

**Téléphone Android** — Suivez les points 1 à 3 de l’étape 2. L’écran de sélection du serveur est propre à l’APK fourni. Pour le code source, remplacez `ID_APPAREIL` et l’adresse IP dans cette commande.

```powershell
flutter run -d ID_APPAREIL --dart-define=API_BASE_URL=http://192.168.1.10:8000
```

## Dépannage

| Problème | Vérification |
|---|---|
| La page de contrôle ne répond pas sur le PC | Vérifiez que PowerShell est ouvert dans `backend`, que la clé JWT est renseignée et que le serveur a démarré sur le port 8000. |
| La page répond sur le PC uniquement | Vérifiez l’IPv4, le Wi-Fi et l’accès au port 8000 depuis le réseau privé. Certains réseaux isolent les appareils. Essayez un autre réseau privé autorisé ou l’émulateur. |
| L’application ne se connecte pas | Relancez l’APK et saisissez l’IPv4 du PC suivie de `:8000`, sans `/health` ni `/api/v1`. |
| Les données semblent absentes | Vérifiez que vous utilisez le même compte et le même serveur. Chaque ordinateur conserve ses propres bases de données. |
