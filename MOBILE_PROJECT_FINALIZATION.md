# AI Learning Dashboard — Finalisation pour le TP de Développement Mobile

13 décembre 2026 · Flutter, FastAPI et SQLite

**Le scénario de démonstration fonctionne sur la chaîne applicative testée.** Le tri des modules exploite maintenant les notes réelles. Les écrans Séances et Statistiques restent utilisables après suppression d'un module filtré. Le retour arrière pendant un chargement ne provoque plus les erreurs reproduites sur la fiche module et l'écran IA. La prochaine étape utile est une répétition sur le téléphone du TP.

Les six rapports initiaux, PHASE_1_1_REPORT.md et les vérifications académiques précédentes ont guidé les choix. Les changements portent sur des fonctions existantes. Aucun ajout de fonctionnalité, changement de modèle ML ou modification de la configuration LAN.

## 1. Corrections réalisées

|Parcours|Problème constaté avant correction|Résultat et preuve|
|---|---|---|
|Modules → Meilleure moyenne|Le tri disposait de moyennes dans les tests de widgets. L'API réelle omettait average et Dart le perdait même lorsqu'il était fourni. Les égalités étaient départagées par nom.|GET /modules/ calcule les moyennes par compte avec une jointure externe et une agrégation. GET /modules/{id} renvoie aussi la moyenne. Flutter transmet la valeur au tri et à la fiche. Un module sans note garde une moyenne nulle au sens JSON, distincte de 0/20.|
|Modules → Fiche → Retour|La liste n'était chargée qu'une fois et conservait ses anciennes valeurs après passage dans le détail.|La liste est relue au retour si l'écran existe encore. La feuille peut utiliser la hauteur disponible et tient compte des zones système en haut et sur les côtés. Test de navigation jusqu'au détail puis retour.|
|Séances après suppression|Le contrôleur gardait l'identifiant d'un module absent de la nouvelle liste.|Au rechargement, seul le filtre devenu invalide est annulé.|
|Statistiques après suppression|Le serveur renvoyait 404 pour le module sélectionné. L'écran d'erreur masquait le sélecteur et Réessayer renvoyait la même requête.|Le client revient aux statistiques globales en conservant la période et restaure les filtres. Les erreurs de connexion et de serveur conservent le parcours de reprise.|
|Retour rapide depuis la fiche ou les analyses|Les tests ont reproduit des notifications sur des contrôleurs Flutter déjà libérés, y compris pendant un entraînement.|Les résultats tardifs ne déclenchent plus de notification après fermeture. L'écran IA fermé ne lance plus le rafraîchissement suivant l'entraînement. L'opération serveur déjà engagée reste indépendante.|
|Ouverture des analyses IA|Le client demandait successivement statut, synthèse, arbre et groupes. La synthèse FastAPI calcule et contient les quatre éléments.|Une seule requête /ai/insights pour ces éléments. Le catalogue des modules, les prédictions à la demande et l'entraînement manuel restent séparés.|
|Ouverture de l'application|L'initialisation de tous les onglets déclenchait des lectures pour des écrans invisibles, suivies de nouvelles lectures à leur ouverture.|Premier montage à la visite, conservation des onglets visités et suspension des animations Flutter pilotées par TickerMode quand ils sont masqués. Le test de navigation exclut les requêtes modules, séances et statistiques à la connexion.|

### Fichiers de code concernés

- Backend dans backend/app — api/modules.py et services/module_service.py. Aucun changement de schéma SQLite.
- Flutter dans frontend/ai_learning_dashboard/lib — main.dart, widgets/motion_indexed_stack.dart, models/api/module_model.dart, services/modules_repository.dart, screens/modules_screen.dart et controllers/module_details_controller.dart.
- Séances et statistiques — controllers/study_sessions_controller.dart, screens/statistics_screen.dart, services/statistics_repository.dart et services/fast_api_statistics_repository.dart.
- IA — controllers/ai_insights_controller.dart et services/fast_api_ai_insights_repository.dart.
- Tests — backend/tests/test_modules.py et, dans le dossier test de Flutter, ai_insights_repository_test.dart, assistant_chat_test.dart, auth_navigation_test.dart, bonus_ui_test.dart, module_details_screen_test.dart, modules_repository_test.dart, modules_screen_test.dart, statistics_screen_test.dart et study_sessions_screen_test.dart.

## 2. Résultats des tests

|Contrôle|Phase 1.1|Résultat final|
|---|---|---|
|pytest|143 réussis|144 réussis et 2 sous-tests réussis en 42,00 s|
|flutter analyze|Aucune anomalie|Aucune anomalie en 4,4 s|
|flutter test|145 réussis|155 réussis en 39 s|
|Sonde Flutter sur API et SQLite temporaires|Hors comparaison|1 test intégré réussi, séparé des 155|

Aucun échec ni test ignoré signalé. Le gain de couverture correspond à un test backend et dix tests Flutter supplémentaires, avec des scénarios existants également enrichis.

Les tests de reproduction ont d'abord mis en évidence le champ absent côté serveur, la valeur perdue dans Flutter, la liste non rafraîchie, les filtres orphelins et les erreurs de cycle de vie. Les vérifications finales incluent ces régressions. Une première version du test des suggestions IA avait omis les ressources de traduction dans le montage du widget. Le test a été corrigé pour utiliser les traductions de l'application.

Commandes principales depuis backend et frontend/ai_learning_dashboard respectivement, avec le venv existant et sans téléchargement de dépendances.

```powershell
venv/Scripts/python.exe -B -m pytest -q -p no:cacheprovider --tb=line --basetemp "$d/pytest"
flutter --no-version-check analyze --no-pub
flutter --no-version-check test --no-pub -r expanded
```

Les procédures de test ont utilisé des chemins temporaires distincts pour la base académique, le chat et les imports, un secret de test et les clés Gemini neutralisées. La sonde externe a lancé un seul serveur temporaire sur un port libre de boucle locale et redirigé les artefacts personnels vers un répertoire isolé. Aucun appel payant ni migration sur les bases réelles. L'index Git conserve uniquement les quatre retraits autorisés antérieurement. Les copies locales ont toujours les mêmes empreintes SHA-256.

### Vérification Flutter → FastAPI → SQLite

Un test Dart éphémère exécuté avec flutter test --no-pub utilise les services et repositories Flutter contre la vraie API HTTP. Il ne pilote pas un appareil.

1. Inscription synthétique, jeton et création de deux modules. Une requête SQLite indépendante a confirmé la présence du module MAT.
2. Analyse, coefficient 2, reçoit 10 et 14. Data, coefficient 1, reçoit 18. Le repository des modules retourne 12 et 18. La fiche Analyse donne 12. La pondération donne (12 × 2 + 18) / 3 = 14/20, confirmé par le tableau de bord et les statistiques. Le filtre du premier jour retourne 10.
3. Les 30 minutes associées à la première note et les 45 minutes manuelles donnent 75 minutes sur deux séances. L'assistant étudiant affiche 14/20, 75 minutes et trois évaluations.
4. Les recommandations et la synthèse IA sont décodées. Le module ayant deux notes reçoit une estimation de 13,5/20. Celui n'ayant qu'une note signale que la prédiction est indisponible.
5. Renommage d'un fil, import d'un PDF texte synthétique, question sur la photosynthèse avec au moins une référence, question hors sujet sans référence. Suppression du PDF puis du fil de test et contrôle des listes vides. Le fournisseur distant était bloqué.
6. Modification de 30 à 15 minutes puis suppression de la note liée. Le cumul passe de 75 à 60 puis 45 minutes. La fiche Analyse passe à 14/20 et la moyenne générale à 15,33/20.

## 3. Fonctions vérifiées et limites

|Ensemble|Contrôles réalisés|Limite avant présentation|
|---|---|---|
|Connexion et inscription|Validation des champs vides, ouverture et retour depuis l'inscription, connexion et déconnexion, erreurs réseau et délai|Reprise après fermeture complète du processus Android à contrôler|
|Navigation|Six destinations à 390 × 844, barre mobile, rail adaptatif, retour de sous-route et conservation de saisie|Gestes système et clavier physique non observés|
|Modules, notes, séances|Création, modification, suppression, recherche, tri, formulaires, confirmations et cohérence des totaux|Tester le rythme de saisie sur le téléphone du TP|
|Statistiques|Périodes, filtres, comparaison, zoom, réinitialisation, menu des deux CSV et du PDF à 360 pixels. Tests de génération des fichiers|Choix du dossier et ouverture par Android non vérifiés|
|IA et recommandations|Chargement, entraînement manuel, prédiction par module, conseils par règles, manque de données et reprise après erreur|La qualité prédictive individuelle dépend de l'historique|
|Assistant|Bouton de question, trois suggestions, envoi, citation, renommage, annulation et confirmation de suppression, lecture académique et PDF|Sélecteur natif et génération Gemini réelle non testés|
|Profil et paramètres|Tests de formulaire, préférences, thèmes, langues, sauvegarde et erreurs, avatar|Galerie, permissions et réception effective des rappels restent à vérifier sur téléphone|

Revue des branchements de boutons, menus, sélecteurs et formulaires dans lib/screens, lib/widgets et main.dart. Les 142 occurrences de gestionnaires repérées dans screens et widgets incluent des composants réutilisables. Ce nombre ne représente pas 142 clics exécutés. ADB n'a listé aucun appareil. La couverture combine lecture du code, tests de widgets, API et chaîne HTTP. Elle ne certifie pas tous les gestes natifs ni toutes les tailles d'écran.

### Machine Learning et assistant

Les tests backend vérifient l'apprentissage de l'arbre local sur des priorités issues de règles, la régression chronologique sans fuite de notes futures, le bornage des prédictions, K-Means et l'interprétation des centroïdes, les replis OULAD et les historiques insuffisants. Aucun algorithme modifié. Pour le TP, expliquer que le classement des modules découle des notes, que la prédiction reste une estimation et que les groupes sont descriptifs.

Le RAG testé associe recherche lexicale et citations. En mode local, montrer les passages retrouvés et le refus sur une question hors document. Ne pas promettre de résumé généré si le fournisseur est indisponible. Les tests de chat couvrent également l'isolation entre comptes et le retrait des citations après suppression.

## 4. Fluidité et améliorations visuelles recommandées

Les requêtes redondantes et le montage anticipé des écrans ont été corrigés. Le nombre d'appels pour les résultats IA passe de quatre à un. Aucune mesure de FPS, mémoire ou temps de démarrage sur appareil. Les durées des tests ne mesurent pas la fluidité Android.

- **Modules et évaluations** — Vérifier que les actions restent visibles avec une description longue, une police agrandie et le clavier ouvert. Tester le tri avec des noms dont l'ordre alphabétique diffère des moyennes.
- **Statistiques** — Privilégier une période qui contient les notes de démonstration. Contrôler les axes des graphiques et les titres d'export sur petit écran.
- **IA et chat** — Distinguer visuellement source documentaire, réponse académique et estimation. Vérifier la lisibilité des références et la dernière ligne au-dessus du clavier.
- **Temps de réponse** — Les statistiques effectuent encore deux à trois lectures successives et le chat peut attendre le fournisseur distant. Si une lenteur subsiste, mesurer d'abord en mode Profile sur appareil avec un environnement réseau compatible. Éviter de conclure à partir du seul mode Debug.

## 5. Propositions soumises à validation

|Idée|Intérêt pour le module mobile|Effort indicatif|
|---|---|---|
|Préremplir un rappel depuis un conseil|Navigation entre écrans, formulaire et notification locale|0,5 à 1 jour|
|Partager le rapport PDF depuis le téléphone|Interaction avec la feuille de partage Android et réutilisation de l'export existant|0,5 à 1 jour|
|Simuler une prochaine note sans l'enregistrer|Gestion d'état, validation et mise à jour immédiate de la moyenne|1 à 2 jours|

Aucune de ces propositions n'est implémentée. Si la présentation est proche, conserver le périmètre actuel.

## 6. Plan avant la présentation

1. **15 minutes.** Charger les versions actualisées de FastAPI et Flutter avec le même API_BASE_URL LAN. Ne pas utiliser l'ancienne API pour démontrer le tri. Contrôler la connexion et la navigation sur le téléphone.
2. **20 minutes.** Avec un compte de démonstration, créer deux modules, trois notes et une séance manuelle. Vérifier la moyenne, le temps, le tri, la correction d'une note et le retour depuis le détail.
3. **10 minutes.** Ouvrir les statistiques, zoomer, exporter, afficher un conseil et une prédiction. Comparer la moyenne du chat au tableau de bord, puis interroger un PDF texte d'une page.
4. **5 minutes.** Répéter la présentation sans dépendre d'une réponse Gemini. Prévoir un document local et des données de démonstration sans information personnelle.
