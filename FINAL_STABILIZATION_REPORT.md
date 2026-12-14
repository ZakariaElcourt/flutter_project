# AI Learning Dashboard : rapport de stabilisation finale

**Date : 13 décembre 2026. Périmètre : présentation universitaire du module Développement Mobile.** Aucun appel Gemini réel, aucun changement du RAG, aucun déploiement, aucune modification réseau, aucun commit ni push.

## Corrections livrées

| Défaut | Correction et vérification |
|---|---|
| Une archive individuelle illisible pouvait bloquer toutes les analyses | Pour l’arbre et la régression, l’API valide l’archive avant de s’en servir. Si elle est absente, illisible ou incompatible, elle se replie sur le modèle partagé OULAD correspondant. Si aucun modèle utilisable n’existe, le résultat est indisponible, jamais inventé. Les archives existantes et le K-Means dynamique sont conservés. Aucun réentraînement. |
| Risque de refléter les entrées dans une erreur HTTP 422 ou un log | Les erreurs de validation renvoient le type, le champ et un message statique sans les entrées ni le contexte brut. Pas de journalisation de ces valeurs par le gestionnaire. SQLAlchemy masque ses paramètres dans ses messages d’erreur. |
| Remplacement ou nettoyage d’un avatar sans contrôle suffisant du compte | Une nouvelle référence de fichier local est attribuée par la route d’envoi. Le nettoyage n’agit que sur un nom d’avatar généré pour le propriétaire connecté, à l’intérieur du répertoire prévu, sans suivre de lien symbolique. Des références historiques incorrectes ne permettent pas d’effacer le fichier d’un autre compte. |
| Badge « Simulation locale » trompeur dans les recommandations | « Conseils issus de règles pédagogiques », traduit en anglais et en arabe. L’écran « Mes analyses intelligentes » est inchangé. |
| `alembic upgrade head` seul échoue sur une base vide | La commande suppose les tables historiques (notamment `modules`). Pour éviter de réécrire les migrations appliquées, **le démarrage normal de FastAPI reste la procédure supportée** : il crée le schéma actuel et marque la révision `c4e8f1a2b3d6`. Démontré sur une base jetable. Aucune migration ni donnée ancienne n’a été modifiée. |

## Fichiers modifiés pendant cette phase

- **Machine learning** : `backend/app/ml/prediction/ml_service.py`, `backend/tests/test_ai.py`.
- **Validation et avatars** : `backend/app/main.py`, `backend/app/database/connection.py`, `backend/app/api/profile.py`, `backend/tests/test_auth_registration.py`, `backend/tests/test_profile.py`.
- **Flutter** (dans `frontend/ai_learning_dashboard`) : `lib/screens/recommendations_screen.dart`, les trois ARB `lib/l10n/app_{ar,en,fr}.arb`, les quatre fichiers générés `lib/l10n/app_localizations*.dart`, `test/recommendations_screen_test.dart`, `integration_test/android_full_flow_test.dart` pour l’attente de libellé uniquement.
- **Documentation** : `README.md`, `CHATBOT.md`, `backend/README.md`, `frontend/ai_learning_dashboard/README.md`, le présent rapport, et `INVENTAIRE_SAUVEGARDE.txt`.

Aucun fichier RAG de production n’a été modifié : les empreintes SHA-256 des fichiers concernés et des deux bases réelles ont été comparées avant/après. Les quatre sauvegardes existantes sont restées intactes.

## Vérifications exécutées

- `pytest` complet : **code de sortie 0, 193 tests collectés**. Ciblés : 23 tests ML et K-Means; 33 tests auth/profil/schémas; tous réussis.
- `flutter analyze --no-pub` : **aucune anomalie**. `flutter test --no-pub` : **161 tests réussis**, dont les 7 tests ciblés des recommandations.
- Copie propre : FastAPI a démarré sur une base neuve puis inscrit un compte de test, trois modules, six notes et six séances. Tableau de bord accessible, deux artefacts partagés OULAD chargés, deux groupes K-Means calculés, import Orion et une réponse locale avec citation. SQLite indique la révision `c4e8f1a2b3d6` et `integrity_check: ok`.
- Depuis la même copie : `flutter pub get --offline`, puis **12 tests d’ouverture, de connexion et de navigation Flutter réussis**. La compilation Web, contrôle supplémentaire hors périmètre Android, a été interrompue sans résultat final. Aucun APK n’a été construit ni installé pendant cette phase.
- Contrôle de non-régression : 14 fichiers protégés inchangés (8 sources chat/RAG, 2 bases actives et 4 sauvegardes); HEAD local et les anciennes opérations déjà en attente dans l’index inchangés.

Tous les tests d’écriture utilisent des données synthétiques, des bases et des répertoires temporaires. Le transport Gemini a été bloqué lors des validations. Les métriques des modèles OULAD proviennent de leurs validations antérieures, pas d’un réentraînement effectué ici.

## Démarrage supporté

1. Suivre [README.md](README.md) : dans `backend`, réutiliser le venv Python 3.12 ou l’installer depuis `requirements.txt`, copier `.env.example` si nécessaire et configurer un secret JWT local. Ne pas copier une ancienne base. Lancer `python -m uvicorn app.main:app --host 127.0.0.1 --port 8000` avec l’interpréteur du venv; contrôler `/health`.
2. Dans `frontend/ai_learning_dashboard`, résoudre les dépendances Flutter (option `--offline` avec cache), puis `flutter run`. Sur Android physique, démarrer le backend pour la démo sur le réseau local autorisé et passer `--dart-define=API_BASE_URL=http://ADRESSE_LAN_DU_PC:8000` au lancement/build.
3. Pour le RAG local, importer un TXT ou PDF texte synthétique et laisser `CHAT_ALLOW_REMOTE_DOCUMENTS=0`. Les détails des différents modes et de l’envoi éventuel à Gemini sont dans [CHATBOT.md](CHATBOT.md).

## Checklist Android finale (sur l’appareil du jury)

- [ ] Installer/reconstruire le build debug à jour avec l’adresse du bon serveur ; ouvrir `/health` depuis le téléphone.
- [ ] Connexion sur un compte de démonstration, puis ajout d’une note avec durée ; contrôler moyenne et séance liée. Si le PC sert aussi de client, vérifier la mise à jour sur Android après rafraîchissement.
- [ ] Ajouter deux notes à chacun d’au moins trois modules aux profils différents ; vérifier signal de révision, estimation sur 20 et groupes.
- [ ] Vérifier « Conseils issus de règles pédagogiques », les langues utiles, puis ouvrir le PDF sur le téléphone.
- [ ] Tester le RAG local avec Orion : prix et citation ; vérifier l’absence de résultat pour une information absente. Pour ce parcours, aucun appel Gemini n’est nécessaire.
- [ ] Vérifier si souhaité le remplacement/suppression d’un avatar de démo, sans photo personnelle.

## Inventaire et limites de la sauvegarde

Le dossier `AI_Learning_Dashboard_Rendu_Stable_2026-12-13` a été créé **à côté du projet**, sans historique Git. Il contient **386 fichiers** : 384 fichiers de source et d’appui utilisés ou vérifiés pour cette copie, puis ce rapport et l’inventaire. Les sources du dossier sont copiées et comparées au checkout stabilisé; aucun résultat de build ni base temporaire n’a été incorporé.

La liste complète est dans `INVENTAIRE_SAUVEGARDE.txt`. Inclus : code FastAPI/Flutter, migrations, configurations et dépendances déclarées, tests, ressources de compilation, polices sous licence, guides, et les deux artefacts partagés `oulad_first_two_tree.json` et `oulad_next_grade.json`. Exclus : `.git` et historique, environnements virtuels/caches, fichiers `.env`, bases académiques et du chat avec leurs sauvegardes, uploads, jeux de données, documents et médias privés, modèles par compte, propriétés de compilation locales et fichiers de signature. Le rendu propre ne dépend pas d’un compte ou d’une base précédente.

**Limites à annoncer au jury.** L’arbre est un conseil, la régression une estimation non validée sur les étudiants de l’ENIAD, K-Means une description de groupes. Le RAG ne fait pas d’OCR. La lecture publique des avatars déjà exposés par la route statique n’a pas changé : utilisez une image de démo ou aucune photo. Aucun test du nouveau build sur téléphone physique n’a été exécuté pendant la stabilisation. Ce code n’est pas destiné à un déploiement public.

**Gel après cette phase :** seule la validation Android reste à faire. Aucun commit, push ou déploiement.

