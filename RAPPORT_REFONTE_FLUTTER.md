# AI Learning Dashboard : refonte Flutter pour le jury

## Audit initial

- La navigation inférieure restait visible même sur grand écran. Le projet avait déjà des transitions, du zoom et des réglages d’accessibilité ; je les ai conservés au lieu de réimplémenter ces fonctions.
- L’accueil contenait les indicateurs, le graphique et les activités, mais empilait la plupart des sections avec une priorité visuelle proche. Le chatbot affichait jusque-là surtout du texte brut.
- Les écrans utilisaient déjà en grande partie des couleurs sémantiques ; le travail n’était donc pas de remplacer en masse des couleurs codées en dur. Il a surtout harmonisé les surfaces, l’espacement et la typographie des écrans exposés au jury.
- La refonte a mis à jour les tests pour distinguer la barre mobile et le rail desktop. Le premier essai a révélé un mauvais seuil en fenêtre rétrécie ; le choix de la navigation suit désormais les contraintes réelles du composant.

## Design system

Material 3, formes arrondies, surfaces sobres, icônes cohérentes. Les états pédagogiques gardent leurs couleurs **et** des libellés, pour ne pas dépendre de la couleur seule.

| Usage | Clair | Sombre |
|---|---|---|
| Fond | `#F7F8FC` | `#0B1120` |
| Carte | `#FFFFFF` | `#111827` |
| Accent indigo | `#4F46E5` | `#A5B4FC` |
| Surface teintée | `#EDEEFF` | `#25234B` |

Typographie Material 3 et police de plateforme : titres plus nets, interligne du corps à 1,45. Pas de nouvelle police distante. Les variantes d’accent, le contraste renforcé et la taille de texte par compte sont conservés.

## Parcours améliorés

| Parcours | Changement |
|---|---|
| Navigation | Barre du bas sous 768 px ; rail compact à partir de 768 px et étendu à 1 100 px. Le changement de taille conserve l’onglet sélectionné. L’assistant se place dans le rail sur grand écran. |
| Connexion, inscription, profil | Formulaires centrés et défilables sur petit écran, composition en deux zones sur grand écran, accès au mot de passe et informations du profil mieux hiérarchisés. |
| Accueil | Accueil personnalisé à partir du profil réel lorsqu’il est disponible, moyenne et actions au premier plan, graphique et activités regroupés sur grand écran. Réutilise les statistiques existantes. |
| Modules et séances | Tri des modules, cartes et historique plus lisibles, détails adaptatifs, périodes de révision avec totaux calculés à partir des réponses de l’API. |
| Statistiques, recommandations, AI Insights | Indicateurs adaptatifs, priorités explicites, zoom et comparaison préservés. Les notes estimées sont présentées comme telles, sans score de confiance inventé. |
| Chatbot | Panneau plus lisible, suggestions, raccourci Ctrl/Cmd+Entrée, citations consultables, gras, listes, code et tableaux rendus localement. Aucun rendu HTML externe. |

## Fichiers principaux

Dans `frontend/ai_learning_dashboard` :
- Coquille et navigation : `lib/main.dart`, `lib/widgets/app_bottom_nav.dart`.
- Thème et compte : `lib/theme/app_theme.dart`, `lib/widgets/study_auth_frame.dart`, `lib/screens/login_screen.dart`, `register_screen.dart`, `settings_screen.dart`.
- Accueil et parcours académique : `lib/screens/dashboard_screen.dart`, `modules_screen.dart`, `module_details_screen.dart`, `study_sessions_screen.dart`, `lib/widgets/stat_card.dart`, `module_card.dart`.
- Analyse : `lib/screens/statistics_screen.dart`, `recommendations_screen.dart`, `ai_insights_screen.dart`.
- Assistant : `lib/screens/assistant_chat_sheet.dart`, `lib/widgets/assistant_markdown.dart`.
- Tests : scénarios existants et tests ciblés pour le tableau de bord adaptatif, la connexion, le Markdown et les six largeurs de navigation.

Aucune migration, donnée réelle, clé API, route FastAPI, règle de calcul ni configuration GitHub n’a été changée pendant cette refonte.

## Validation

- `flutter analyze --no-pub` : aucune anomalie. Analyse Dart ciblée des derniers ajustements de la navigation : aucune anomalie.
- `flutter test --no-pub` : **145 tests réussis**. Les scénarios ciblés rejoués après les derniers ajustements de la navigation, du profil et du RTL passent également.
- Six tailles vérifiées en tests de widgets : **360, 390, 430, 768, 1024 et 1440 px**. Contrôles ciblés du thème sombre, du texte agrandi, du clavier simulé, de l’ajout/modification/suppression d’évaluations, des filtres et des citations.
- API de validation isolée : les réponses FastAPI contenaient les chiffres attendus et la base réelle n’a pas été touchée. Les tests de widgets utilisent des fixtures, pas un téléphone ni un navigateur en production.
- Pas de nouvelles captures avant/après : la prévisualisation Web ne répondait pas et l’ouverture du navigateur a expiré. Les captures du dossier `demonstration/` sont antérieures à cette refonte. Pas de validation sur téléphone physique ni de session complète Web.

## Avant le jury

1. Relancer Flutter depuis le dossier du projet, pas depuis l’ancien ZIP de rendu.
2. Sur l’appareil prévu, se connecter, ajouter une note, revenir à l’accueil, puis montrer le zoom d’un graphique.
3. Dans le chatbot, demander « Mes moyennes par module » ou ouvrir une citation d’un PDF non confidentiel. S’assurer que le clavier ne gêne pas le champ en conditions réelles.

Une répétition sur l’appareil de présentation reste préférable à l’ajout de nouvelles animations.
