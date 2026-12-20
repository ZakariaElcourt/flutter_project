# AI Learning Dashboard — Finalisation académique

13 décembre 2026 · Vérification ciblée après la phase 1.1

**Aucun bug fonctionnel bloquant reproduit dans les parcours testés.** Le point le plus utile avant la soutenance est une répétition sur le téléphone avec le réseau habituel. Les services Flutter ont communiqué avec une vraie API FastAPI temporaire et une base SQLite isolée. Le test a relié les notes, les séances, les statistiques, la prédiction et les réponses du chatbot sur un même compte.

Cette vérification reprend les six rapports d'audit et PHASE_1_1_REPORT.md. Les résultats obtenus ici sont distingués des métriques historiques et des essais encore nécessaires.

## 1. Corrections effectuées et état de travail

Aucune correction applicative justifiée par les essais. Aucun changement aux sources, au design, aux modèles, à API_BASE_URL ou aux configurations Android pour cette finalisation. Le seul nouveau livrable est ce rapport. Les risques de cache périmé et de calculs IA répétés décrits dans l'audit ne se sont pas manifestés comme des blocages pendant cette vérification.

Avant la réorientation, le retrait autorisé des quatre sauvegardes par git rm --cached avait abouti après simulation. Les quatre fichiers restent sur disque, exclus par .gitignore, avec empreintes SHA-256 identiques avant et après. Seules leurs suppressions de l'index sont préparées. **Les anciens commits contiennent encore les copies.** Aucun commit, push ou changement d'historique. L'installation de Pillow 12.3.0 s'est achevée dans le venv avant l'interruption. Aucune utilisation ajoutée au code ni dépendance déclarée. Les autres travaux de phase 1.2 sont suspendus.

## 2. Résultats des tests

|Contrôle|Phase 1.1|Exécution actuelle|
|---|---|---|
|Backend via le venv|143 réussis|143 réussis et 2 sous-tests réussis en 81,91 s|
|Analyse Flutter|Aucune anomalie|Aucune anomalie en 4,7 s|
|Suite Flutter|145 réussis|145 réussis en 1 min|
|Parcours HTTP complémentaire|Hors comparaison|1 test externe au dépôt réussi, compté séparément|

Aucun échec ni test ignoré signalé. Commandes exécutées dans backend puis frontend/ai_learning_dashboard, avec dossiers temporaires distincts pour les données et les tests.

```powershell
venv/Scripts/python.exe -B -m pytest -q -p no:cacheprovider --tb=no --basetemp "$d/pytest"
flutter --no-version-check analyze --no-pub
flutter --no-version-check test --no-pub -r expanded
flutter --no-version-check test --no-pub -r expanded <chemin_temporaire>/audit_test.dart
```

Les variables DATABASE_PATH, CHAT_DB_PATH et UPLOADS_DIR ont été isolées dans le processus de test, avec secret temporaire, clés Gemini neutralisées et envoi distant de documents désactivé. La sonde HTTP a utilisé un seul serveur sur une adresse de boucle locale et un port temporaire, avec répertoire de modèles isolé et fournisseur distant bloqué. Aucun accès en écriture aux bases réelles ni migration réelle. Le test complémentaire est éphémère.

### Parcours reproductible pour le jury

|Étape et données synthétiques|Attendu et observé|
|---|---|
|Inscription, ouverture de session par jeton et création de deux modules|Analyse coefficient 2 et Data coefficient 1. Module Analyse relu depuis le client et confirmé par requête SQLite.|
|Notes 10 et 14 en Analyse, 18 en Data|Moyenne pondérée (12 × 2 + 18) / 3 = 14/20 dans le dashboard et les statistiques. Filtre limité au premier jour donnant 10/20.|
|30 minutes associées au 10 et 45 minutes de séance manuelle|75 minutes et 2 séances. La réponse académique du chatbot indique également 14/20, 75 minutes, 2 séances et 3 évaluations.|
|Recommandations et AI Insights|Lecture et décodage réussis des recommandations, insights, arbre et groupes. Une réponse décodable ne garantit pas la qualité pédagogique du conseil.|
|Prédiction|Analyse avec deux notes donne 13,5/20 par le modèle partagé. Data avec une seule note donne une prédiction indisponible.|
|Document texte sur la photosynthèse|Import et lecture via ChatRepository. Au moins une citation pour la question pertinente, aucune pour la supraconductivité. Ce test vérifie la recherche locale.|
|Modifier les 30 minutes en 15 puis supprimer la note liée dans la base de test|Le dashboard passe à 60 puis 45 minutes. Les statistiques donnent ensuite (14 × 2 + 18) / 3 = 15,33/20.|

**Navigation et réseau.** auth_navigation_test.dart couvre le démarrage déconnecté et le retour à la connexion après déconnexion. modules_screen_test.dart couvre recherche, opérations de gestion, confirmation et reprise. api_client_test.dart couvre connexion indisponible, délai, validation, erreur serveur et cache isolé par session et requête. Ces cas utilisent des tests Flutter contrôlés. Le parcours HTTP utilise les services réels sans piloter l'écran Android.

**Limites.** ADB n'a détecté aucun appareil. Aucun test tactile, notification livrée, changement de réseau sur téléphone ou capture nouvelle. Le PDF texte avait été vérifié pendant l'audit initial. La sonde actuelle utilise un TXT. Aucun appel Gemini réel, aucune mesure de qualité de synthèse générative.

## 3. Fonctionnalités restant à finaliser

|Priorité|Parcours|Critère de fin|
|---|---|---|
|1|Application physique et reprise de session|Répéter le parcours ci-dessus avec le téléphone et le PC habituels, relancer l'application et vérifier l'identité, les totaux et le retour après déconnexion.|
|1|Lecture hors connexion|Après correction d'une note, vérifier la dernière valeur disponible, le message réseau et la reprise sans double saisie. Corriger uniquement si l'écart se reproduit.|
|1|Assistant documentaire|Sur un PDF de cours synthétique, retrouver la page, ouvrir la citation et essayer une question absente. Montrer clairement le mode local.|
|2|Rappels et médias|Confirmer qu'un rappel de test est livré et annulable, et qu'une photo de test reste visible après réouverture.|
|2|Explication des résultats IA|Vérifier sur écran que l'étudiant distingue absence de données, résultat local et référence OULAD.|

## 4. Améliorations IA prioritaires

### Contrôles numériques réalisés en mémoire

- **Arbre local.** Six modules synthétiques, accord de 100 % avec les étiquettes de règles sur l'entraînement. Cette valeur mesure la reproduction des règles. Elle ne permet pas d'annoncer une précision de 100 % sur de nouveaux étudiants.
- **K-Means.** Sur les mêmes six profils volontairement contrastés, trois groupes, silhouette 0,826 et inertie 0,369 après standardisation. Un petit exemple construit pour séparer les groupes ne prouve pas leur stabilité sur une classe réelle.
- **Régression locale.** Série de notes 9, 11, 10, 13, 12, 15, 13, 14, 16, 15, 17. Dix transitions, deux dernières réservées à la validation chronologique. MAE 1,234 et RMSE 1,249 point sur 20. La référence qui reprend la dernière note obtient une MAE de 1,50. Deux observations ne permettent pas de conclure à une supériorité générale.

### Interprétation pour le jury

L'audit initial avait reproduit l'arbre partagé OULAD sur la présentation 2014J. Exactitude équilibrée 64,96 %, précision des alertes d'échec 37,93 %, rappel 51,19 %. Présenter un signal de révision avec ses limites. Pour la régression partagée, les MAE 2,55 et 2,98 de référence proviennent du JSON fourni. Elles n'ont pas été recalculées pendant cette finalisation.

1. Préparer un tableau qui sépare règles de recommandation, arbre local, arbre OULAD, régression, K-Means et assistant. Préciser entrée, sortie, provenance et limite pour chacun.
2. Comparer la régression à la dernière note et à la moyenne historique sur davantage de séquences chronologiques indépendantes. Afficher l'effectif avec l'erreur.
3. Évaluer la recherche lexicale sur un petit corpus annoté avec questions directes, paraphrases et questions sans réponse. Mesurer la présence de la bonne page parmi les quatre extraits et le taux d'abstention. Reporter tout changement du moteur jusqu'à ces résultats.

## 5. Améliorations UI/UX prioritaires

Recommandations issues des rapports et des tests de widgets, sans nouvelle inspection visuelle sur appareil.

1. Vérifier la lisibilité du formulaire de note avec clavier ouvert et le bouton de validation sur le téléphone du jury. Tester aussi le retour Android.
2. Rendre immédiatement compréhensible le lien entre note et séance associée pour éviter une seconde saisie manuelle du temps.
3. Dans AI Insights, associer à chaque résultat sa provenance, le nombre de notes et une phrase d'interprétation. Pour le chat, distinguer extraits locaux, données académiques et réponse générée.
4. Vérifier les axes et légendes des graphiques sur petit écran, puis la lisibilité en thème sombre. Limiter les changements aux problèmes constatés.

## 6. Nouvelles fonctionnalités recommandées, sous réserve de validation

|Rang|Proposition|Valeur pédagogique|Effort estimé pour une première version|
|---|---|---|---|
|1|Simulateur de moyenne sans sauvegarde|Répondre à « quelle note me faut-il ? » avec les coefficients existants, sans contaminer les résultats ni les modèles.|1 à 2 jours|
|2|Comparaison prédiction et référence naïve|Montrer concrètement si le modèle aide, avec erreur et effectif sur une période passée.|1 à 2 jours|
|3|Relier un conseil à un rappel prérempli|Transformer une recommandation en action grâce au service de rappels existant, après vérification Android.|0,5 à 1 jour|

Pour une échéance proche, choisir au maximum une nouveauté. Le simulateur offre la démonstration la plus simple. Si la notation privilégie la démarche expérimentale en IA, préférer la comparaison prédictive.

## 7. Roadmap académique courte

- **Séance 1, 45 à 60 min.** Rejouer le scénario synthétique sur Android, contrôler réseau, clavier, reconnexion et synchronisation des totaux. Consigner les seuls écarts reproductibles.
- **Séance 2, 1 à 2 h.** Préparer les exemples IA, un document de cours et une fiche de métriques. Répéter une question académique, une citation et une absence de réponse.
- **Séance 3, 30 à 45 min.** Répéter une présentation de cinq minutes, prévoir une démonstration locale sans fournisseur externe et figer le périmètre.

Aucune nouvelle fonctionnalité engagée. La suite est soumise à validation.
