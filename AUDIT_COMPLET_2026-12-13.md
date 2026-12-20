# AI Learning Dashboard : audit complet du 13 décembre 2026

## Verdict

La version locale couvre le parcours attendu pour un mini-projet Flutter : inscription et connexion, modules, notes, séances, statistiques, conseils, analyses ML et assistant. Les bases actuelles sont intègres. Les deux risques concrets pour le jury sont **présenter une version différente de celle que tu as testée** et **ne pas pouvoir joindre FastAPI depuis le téléphone**. La commande Alembic seule sur une base vide a également échoué; le démarrage normal de l’application est contrôlé séparément.

Périmètre : sources du checkout local, tests Python et Flutter, contrat d’API, deux SQLite en lecture seule (aucun contenu de compte, mot de passe, document privé ou message affiché), et essais avec données synthétiques en temporaire. Aucun déploiement, aucun push et aucun appel Gemini pendant cet audit. Les essais Android et Gemini antérieurs sont indiqués séparément.

## 1. Frontend Flutter

**En place.** Navigation adaptative, client HTTP commun avec JWT, écrans reliés aux API, états chargement/vide/erreur et nouvelle vue « Mes analyses intelligentes » sans détails ML internes. L’interface utilise les traductions FR/EN/AR, la direction RTL et les thèmes clair/sombre. Les tests widgets couvrent notamment la vue IA en arabe sombre à 360 px, les états vides et les erreurs sans traces internes. Le PDF dispose de polices adaptées à l’arabe et les tests génèrent des documents multipages. Les rappels sont Android/iOS, soumis à l’autorisation de l’OS et programmés sans garantie d’heure exacte.

**À vérifier.** Une ancienne intégration Android couvre navigation et actions académiques, pas les analyses, le nouvel écran K-Means ni l’ouverture du PDF. La validation Android du chatbot rapportée par Zakaria ne valide pas ces autres écrans. L’écran des recommandations affiche encore « Simulation locale » alors que les règles s’appliquent aux données du compte remontées par l’API. Ce libellé est trompeur : « Conseils issus de règles pédagogiques » serait plus juste.

**Mobile et synchronisation.** Flutter ne lit pas directement SQLite. Téléphone et PC voient la même note au prochain rafraîchissement s’ils utilisent le même compte et la même URL FastAPI. Certains écrans académiques déjà visités affichent une copie en lecture en cas de perte réseau; pas d’écriture hors ligne, ni de cache hors ligne pour l’assistant et les analyses ML. Sur l’émulateur Android, l’adresse par défaut est `10.0.2.2`; sur un téléphone réel, le build doit viser le PC via une URL joignable. HTTP est autorisé par le manifeste debug; pour une vraie distribution, utiliser HTTPS et remplacer la signature debug de la configuration release. Pendant cette vérification, aucun écouteur détecté sur le port 8000 et aucun ADB dans le PATH/les deux emplacements vérifiés; aucun APK n’a donc été testé ici.

Repères : `lib/main.dart`, `lib/core/config/api_config.dart`, `lib/core/network/session_read_cache.dart`, `lib/screens/recommendations_screen.dart`, `test/ai_insights_repository_test.dart`, `integration_test/android_full_flow_test.dart`, `android/app/build.gradle.kts`.

## 2. FastAPI

**En place.** 48 opérations OpenAPI : authentification 3, santé 2, modules 5, évaluations 5, séances 5, profil 4, préférences 3, dashboard 1, statistiques 3, recommandations 2, ML 6, assistant 9. Les écritures académiques sont filtrées par compte. L’inscription crée le compte, son profil et ses préférences dans une transaction. Mot de passe haché, JWT expirant et contrôles de notes 0–20. Les modules sans notes n’entrent pas dans la moyenne générale. Les totaux de travail utilisent les séances; une séance attachée à une note n’est pas comptée deux fois.

**Correctifs avant exposition publique.** Les avatars sont servis publiquement et la logique de remplacement vérifie le répertoire, mais pas le propriétaire du fichier. Utiliser une référence d’avatar attribuée par le serveur et contrôler le propriétaire. La validation par défaut peut aussi renvoyer dans une 422 la valeur d’un champ mot de passe rejeté : masquer la donnée dans les erreurs et les logs. Les deux points sont une revue de code défensive, pas un test d’intrusion. Pour un usage public, ajouter une limite de tentatives de connexion, des mécanismes de session adaptés et une vérification de la disponibilité réelle de SQLite; `/health` répond sur le processus et n’est pas un contrôle de santé de la base.

Repères : `backend/app/main.py`, `app/api/auth.py`, `app/api/profile.py`, `app/schemas/auth.py`, `app/services/calculation_service.py`, `tests/test_calculations.py`.

## 3. SQLite et migrations

| Base locale | Inventaire agrégé | Contrôles |
|---|---|---|
| `learning.db` | 4 comptes, 5 profils, 5 préférences, 19 modules, 87 évaluations, 73 séances | `integrity_check: ok`, 0 erreur de clé étrangère. Révision `c4e8f1a2b3d6`, identique au head. |
| `learning.chat.sqlite3` | 6 conversations, 62 messages, 3 documents, 29 passages | `integrity_check: ok`, 0 erreur de clé étrangère. Aucun texte ni document lu ou exporté. |

Chaque compte dispose d’un profil. Le cinquième profil et la cinquième préférence ne sont rattachés à aucun compte. Ce sont des lignes anciennes à documenter, pas des incohérences bloquantes; ne rien supprimer dans le cadre de l’audit. Aucun module, aucune évaluation et aucune séance n’est sans propriétaire. Les jointures testées n’ont trouvé aucun écart de propriétaire entre modules, notes et séances, ni entre profil et préférences. Le lien séance–note repose toutefois sur la cohérence imposée par l’API; un import SQLite manuel ne bénéficie pas des mêmes garde-fous.

**Migration à froid :** sur un fichier temporaire vide, `alembic upgrade head` seul échoue à `a91d2c7f5e10` avec `NoSuchTableError: modules`. Les premières migrations supposent la présence du schéma pédagogique historique. Ne lance pas cette commande seule sur un fichier vide pour la démo. Le **démarrage normal de FastAPI** sur un fichier neuf fonctionne : santé 200, inscription 201, connexion 200, création de module et de note 201, dashboard 200. SQLite a persisté un compte, un module, une note et la séance liée de 40 minutes; révision `c4e8f1a2b3d6`, intégrité `ok`. Réaliser cette initialisation via le démarrage normal du backend.

## 4. Les trois modèles

| Modèle | Fonction et données | Ce que le test prouve |
|---|---|---|
| Arbre de décision | Le modèle partagé OULAD a 12 575 exemples. Il produit un signal à partir de la moyenne des deux premières notes. Un arbre personnel, si présent, s’appuie sur cinq indicateurs de module et apprend à reproduire des règles de priorité. | Le test OULAD affiche 65,0 % d’exactitude équilibrée, 37,9 % de précision du signal et 51,2 % de rappel. Ne pas le présenter comme une probabilité d’échec. L’accord de l’arbre local avec ses propres labels d’entraînement n’est pas une validation indépendante. |
| Régression linéaire | Modèle partagé OULAD sur 78 105 transitions. Variables : dernière note, moyenne passée et rang de la prochaine évaluation. Un modèle personnel peut être prioritaire. Au moins deux notes sont nécessaires. | MAE OULAD 2,55 points sur 20, contre 2,98 en reprenant la dernière note, sur 19 668 exemples et 3 338 étudiants exclus de l’entraînement. Aucune validation ENIAD. La validation chronologique d’un modèle personnel peut n’avoir qu’une seule note de test. |
| K-Means | Pas de jeu de données externe. Recalcule les groupes du compte courant sur moyenne, dernière variation, minutes de séances saisies, nombre de notes et dispersion. Standardisation, `fit_predict` réel, échantillons suffisants et graine fixe. | Le scénario synthétique documenté a donné trois groupes sur six modules (silhouette 0,716). Il faut trois modules avec deux notes chacun et au moins deux profils distincts. Aucun groupe inventé si la donnée manque. |

**Robustesse.** Une archive locale arbre/régression illisible peut provoquer l’échec de l’écran global, sans repli sur OULAD; c’est le prochain correctif ML utile. Le recalcul K-Means et les prédictions par module lors du chargement sont acceptables pour cette démo; mesurer avant d’optimiser. Les chiffres ci-dessus concernent les artefacts livrés et les essais documentés, pas un nouvel entraînement de dossiers réels.

Repères : `ML_FINAL_REPORT.md`, `backend/app/ml/prediction/ml_service.py`, `backend/app/ml/training/kmeans.py`, `backend/app/ml/pretrained/`.

## 5. Chatbot Gemini et RAG

**En place.** Flutter envoie la session JWT à FastAPI. Les conversations sont contrôlées par propriétaire et conservées dans une SQLite distincte. Calcul académique et mode hybride restent locaux. En mode document, le RAG extrait les passages et affiche des références; les indices de citation sont vérifiés et une réponse sans citation exploitable peut être remplacée par un extrait local. En mode général, la question et une partie de l’historique de ce mode peuvent partir vers Gemini. Le serveur garde la clé; la limite est de 1 024 tokens de sortie, les troncatures sont signalées, sans réessai automatique.

**Confidentialité actuelle.** L’envoi distant d’extraits est désactivé par défaut dans le code, mais **activé dans la configuration locale vérifiée aujourd’hui**. N’utiliser que le document synthétique/non confidentiel pour cette démo, ou désactiver cette option avant d’importer un document réel privé. Le filtre de confidentialité n’est pas une anonymisation; éviter aussi de coller des données personnelles dans une question générale. La clé précédemment partagée dans le chat doit être renouvelée si ce n’est pas déjà fait. Aucune valeur affichée ou copiée dans le rapport.

**Vérification et limites.** Le rapport précédent documente 3 appels réussis, 1 080 tokens au total : les deux questions de prix ont répondu 70 € avec citation correcte, le ciel bleu est resté en mode général sans extrait, et la question sur le fondateur n’a déclenché aucun appel. Zakaria a confirmé le fonctionnement Android du chatbot après ces corrections. Aucun nouvel appel aujourd’hui. Le classement est lexical, sans OCR : utiliser un document dont le texte est sélectionnable. Une référence valide ne garantit pas que la réponse est entièrement appuyée par la source. Les réponses académiques locales restent principalement en français. Le passage de `CHATBOT.md` indiquant « Gemini jamais testé » doit pointer sur le rapport plus récent.

## 6. Tests et rendu

- **Python : 183 tests et 2 sous-tests réussis** en 181,31 s, code sortie 0, bases et modèles temporaires, transport Gemini bloqué.
- **Flutter : 161 tests réussis** en 2 min 24 s et `flutter analyze --no-pub` sans anomalie. Aucun essai physique Android aujourd’hui.
- **API–SQLite :** démarrage neuf et parcours synthétique vérifiés par le vrai FastAPI `TestClient` (requêtes internes), cohérence des données vérifiée. Le parcours Flutter qui utilise le même serveur reste à faire sur le téléphone.

Git : branche locale `main`, HEAD `dbaed60`, **199 entrées modifiées/non suivies à l’ouverture de l’audit**, dont **75 non suivies**; de nombreux fichiers du chatbot/RAG et des rapports font partie de ces changements locaux. Les deux SQLite actives et `.env` sont actuellement ignorées. **Le commit HEAD contient encore quatre anciennes sauvegardes SQLite**, même si leur suppression est préparée dans l’index. Les archives privées ne doivent pas être envoyées, ni l’historique de `main` publié tel quel en supposant que les suppressions les effacent. La CI est configurée; elle n’a pas été vérifiée sur un commit contenant cette version locale.

### Priorités

**Must have, avant le jury**
1. Figer un rendu propre qui inclut les dernières sources, les modèles partagés et une procédure de démarrage; vérifier qu’il exclut `.env`, SQLite actives, sauvegardes, uploads, documents et modèles propres aux comptes. Refaire le démarrage depuis une copie propre.
2. Redémarrer FastAPI sur le code actuel, viser la bonne URL dans le build Android et vérifier, sur le même compte : créer une note côté PC → actualiser côté téléphone → voir la note et la moyenne changer.
3. Dérouler une démo hors données privées : au moins trois modules aux profils différents et deux notes chacun, puis analyses, ouverture du PDF et RAG sur Orion. Revalider l’écran ML sur l’APK actualisé.

**Should have**
- Documenter ou corriger l’installation à froid avec Alembic; ajouter un test séparé si la commande manuelle doit être un parcours supporté.
- Prévoir le repli vers OULAD si un fichier individuel est illisible, et clarifier le badge des recommandations.
- Restreindre les avatars, masquer les valeurs sensibles des erreurs et expliciter quand les documents sont envoyés à Gemini. Ne pas exposer le serveur public avant ces corrections.

**Nice to have**
- OCR pour les PDF scannés, formulations académiques locales FR/EN/AR et mesures de performance du chargement des analyses avec davantage de modules. Aucun de ces ajouts n’est requis pour la soutenance.

