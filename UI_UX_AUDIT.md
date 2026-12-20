# Audit des interfaces Flutter · 13 décembre 2026

## Portée des observations

Lecture des treize fichiers lib/screens, de main.dart, des composants partagés et résultats de flutter test. Les tests de widgets exécutent Flutter en environnement de test. Aucun téléphone ADB, aucune capture de cette exécution et aucune inspection visuelle Android. Les points de design décrivent les choix du code. Les risques de recouvrement, contraste et lisibilité restent à mesurer. Aucun débordement signalé par les tests réussis ne permet de conclure sur toutes les tailles.

**Socle.** lib/theme/app_theme.dart utilise Material 3 et ColorScheme.fromSeed avec bleu sémantique. main.dart fournit thèmes clair, sombre et variantes à contraste élevé. Ressources FR, EN, AR. Vérifier les couleurs explicites comme Colors.white sur les boutons, les libellés français du backend en interface arabe et la cohérence des chiffres, unités et dates. Les tests ne donnent aucun rapport de contraste mesuré.

|Interface|Fonctionnement|Design|Responsive|Accessibilité|Bugs ou risque à vérifier|Amélioration prioritaire|
|---|---|---|---|---|---|---|
|Démarrage, main.dart|SessionLoadingScreen, erreur, connexion ou shell|Transition d'état directe|À tester au lancement à froid|Annoncer reprise|Pas de tutoriel dédié repéré|Présenter une première action sur état vide|
|login_screen|Formulaire, validation, authentification|StudyAuthFrame partagé|Test 1280 × 800 en deux parties|Vérifier ordre du focus|Clavier réel inconnu|Action suivant et annonce de l'erreur sous le champ|
|register_screen|Nom, courriel, mot de passe|Même cadre et rythme|360 × 740, clavier simulé, sombre testé|Scroll, SafeArea du cadre|Grande police non couverte par ce cas|Garder la règle du mot de passe visible pendant la saisie|
|Navigation main, app_bottom_nav|Onglets conservés et routes Navigator|Rail ou barre, animation 180 ms|Seuil workspaceRailBreakpoint|Réduction du mouvement testée|Empilement et retour système à contrôler|Tester retour prédictif et conservation du filtre|
|dashboard_screen|Chargement, vide, erreur, reprise, données|StatCard, ProgressChart et cartes module|360, 390, 430, 768, 1024, 1440 × 950 testés|Semantics et squelette annoncé|Longs titres et très gros texte à vérifier|Prioriser moyenne, période et prochaine action|
|modules_screen|Parcourir, créer, modifier, supprimer|ModuleCard et feuilles modales|LayoutBuilder, SafeArea, viewInsets|Libellés sémantiques présents|Clavier et confirmation sur petits écrans|Nommer les notes et séances concernées avant suppression|
|module_details_screen|Notes, durée, historique et dialogues|Regroupement par module|LayoutBuilder et défilement|Vérifier lecture des tendances|Dialogues avec clavier réel non testés|Associer note, date, durée et origine de la séance|
|Saisie d'évaluation|Score, date, temps et notes|Dialogue dans module_details_screen|Tester largeur 320 et paysage|Énoncer bornes et unités|Vérifier virgule décimale et focus après erreur|Exemple localisé et aperçu du temps ajouté|
|study_sessions_screen|Gestion des séances et filtres|Liste et dialogues|LayoutBuilder et défilement|Semantics présent|Confusion possible entre temps manuel et lié|Badge lié à une évaluation et accès à celle-ci|
|statistics_screen|Période, module, export|Courbes et StatisticsChartZoom|LayoutBuilder, défilement|Compléter par valeurs tabulaires|Axes denses et périodes vides à vérifier|Afficher unités, effectif, plage et résumé vocal|
|recommendations_screen|Conseils généraux et ciblés|Liste hiérarchisée|ListView|Semantics présent|Longueur des conseils traduits|Montrer le critère et proposer une séance|
|ai_home|Entrées vers les aides IA|Dégradé, icônes et grandes actions|Zone défilante plafonnée à 490|Tester contraste et focus|Espace inutilisé possible sur tablette|Comparer les objectifs des outils en une ligne chacun|
|ai_insights_screen|Statut, apprentissage, prédiction|Plusieurs blocs de résultats|ListView, pas de LayoutBuilder local repéré|Vérifier lecture des valeurs|Confusion possible entre règle et prédiction|Indiquer modèle, effectif, erreur et raison d'indisponibilité|
|Lanceur IA, main.dart|Ouvre AssistantChatSheet, raccourci depuis AiHome|Bouton circulaire avec tooltip|Pas de bouton flottant si rail ou index 4|Tooltip localisé|Recouvrement du dernier élément à tester|Vérifier accès équivalent dans le rail et sous-routes|
|assistant_chat_sheet|Fils, fichiers, messages, citations|AssistantMarkdown, dialogues et listes|SafeArea et viewInsets|Tester ordre citation puis retour|Réponse longue, attente et clavier|Annoncer mode local ou distant avant envoi, afficher page et état d'import|
|settings_screen|Profil, préférences, avatar|Sections de formulaire et AvatarPickerField|LayoutBuilder, scroll|Semantics présent|Sélecteur et refus de permission non vérifiés|Garder la dernière valeur validée et signaler les modifications en attente|
|study_reminders_screen|Planification locale et annulation|Liste|Contrôler paysage et sélecteur système|Tester heure lue avec TalkBack|Livraison native non vérifiée|Expliquer refus et heure locale du prochain rappel|
|Menus, dialogues, DateRangeFilter|Confirmation, période et reprise|Composants partagés et dialogues locaux|Vérifier encoches et clavier|Focus à restaurer après fermeture|Pas de test transversal de toutes les modales|Uniformiser libellés, action destructive et annulation|

## Contrôles avant présentation

1. Rejouer les deux scénarios integration_test sur appareil dédié. Capturer démarrage, création, changement de thème, formulaire ouvert, graphique vide, PDF cité et déconnexion. Masquer les identifiants.
2. Vérifier largeur 320, téléphone standard et tablette en portrait et paysage, texte à 200 %, FR et AR, thèmes clair et sombre. Exiger zéro RenderFlex overflow, défilement possible jusqu'à la dernière action et aucun bouton caché par clavier ou navigation système.
3. Mesurer les contrastes avec cibles de projet de 4,5:1 pour texte courant et 3:1 pour grands éléments. Tester cibles tactiles de 48 dp, TalkBack, parcours clavier, valeurs de graphiques sans couleur et réduction des animations.
4. Couper uniquement le réseau de l'environnement de test lors d'un changement de période. Vérifier que date du cache et état hors connexion restent explicites. Réessayer sans dupliquer l'écriture.

Les preuves ciblées sont dans test/study_auth_layout_test.dart, dashboard_responsive_test.dart, bonus_ui_test.dart, widget_test.dart, settings_screen_test.dart, assistant_chat_test.dart et les tests d'écrans. Aucune affirmation de conformité visuelle globale.
