# AI Learning Dashboard · Refonte mobile du 13 décembre 2026

## 1. Résumé

La refonte porte sur la présentation Flutter. La première vue du tableau de bord met la moyenne pondérée et le temps de travail au premier plan. Les modules en difficulté se repèrent par un pictogramme et une bordure. Le chat vide garde son accueil visible à l’ouverture. Les calculs, les données, les routes et les services restent inchangés.

Les priorités reprennent UI_UX_AUDIT.md et MOBILE_PROJECT_FINALIZATION.md. Aucun ajout fonctionnel, changement réseau, appel payant, déploiement ou accès de test aux bases réelles.

## 2. Direction artistique

Le fond gris bleuté sépare les surfaces sans multiplier les ombres. Un bandeau indigo à motif orbital dessiné en Flutter signale les informations principales. Des icônes sur fond teinté structurent les informations secondaires. Les chiffres importants se lisent avant les explications.

## 3. Design System

- Le thème Material partage la typographie, les états de sélection, boutons, champs, menus, dialogues, barres et surfaces. Les couleurs sémantiques distinguent succès, attention et difficulté selon le thème.
- En clair, le fond utilise `#F5F7FC`, le texte principal `#0F172A`, l’indigo `#4547CF` et le violet `#7C3AED`.
- Les repères de Studio sont une marge de 16 pixels logiques, un rayon de 14 pour les champs et de 20 pour les surfaces. Les variantes sombres et à contraste élevé restent disponibles.
- Les écrans gardent leurs messages de validation, de réseau indisponible, de recherche vide et d’historique insuffisant. Les états de chargement partagent le style des panneaux. Aucun résultat de substitution dans l’application.

## 4. Interfaces et surfaces recensées

| Ensemble | Traitement |
|---|---|
| Connexion et inscription | Cadre commun, identité de l’application, hiérarchie du formulaire et marges adaptatives |
| Tableau de bord | Moyenne sur 20, compteurs, durée, courbe et action compacte |
| Catalogue et détail des modules | Recherche, tri actif, visibilité des difficultés, en-tête et progression |
| Évaluations | Ajout en feuille, édition en dialogue et confirmations via le thème commun |
| Séances et rappels | Synthèse du temps, séparation des informations, liste et état vide |
| Statistiques | En-tête, courbes et infobulles. Filtres de période, zoom et export conservés |
| Accueil IA et analyses | Entrées distinctes, repères pour arbre de décision, régression et K-Means, disponibilité et estimations. Les métriques restent celles du moteur |
| Recommandations | Priorités HIGH, MEDIUM et LOW, badge et conseil mis en évidence |
| Assistant | Lanceur, bulles directionnelles, saisie, suggestions, pièces jointes et citations. Le mode indique le contexte choisi. Seules les citations attestent des sources affichées |
| Profil et préférences | Avatar, action de modification, sections et contrôles thématisés |

Les menus contextuels, sélecteurs de date, formulaires de module, séance, profil et préférences, historique du chat et confirmations réutilisent les styles communs. Le sélecteur d’avatar, le rendu Markdown, le filtre de dates et la vue de zoom gardent leur logique propre. Les écrans de connexion et d’inscription héritent du cadre partagé.

## 5. Avant et après

| Avant | Après |
|---|---|
| Moyenne et indicateurs de poids visuel proche | Jauge sur 20 et moyenne dans le bandeau. À 390 pixels, la durée complète et le début de la courbe sont visibles ensemble |
| Repérage des notes faibles par lecture des chiffres | Signal complémentaire sous 10/20, avec la note toujours visible |
| Courbe lissée et extrémités rognées | Segments entre mesures et points extrêmes entiers |
| Accueil du chat défilant vers les suggestions même sans message | Retour en haut si la conversation est vide, dernier message si elle est remplie |
| Texte d’accueil corrompu en français et en arabe | Ponctuation française et question arabe rétablies |

## 6. Composants réutilisables

StudioBanner et StudioIcon portent le langage visuel. StudyAuthFrame mutualise l’authentification. StatCard, ModuleCard et ProgressChart présentent les données. AppBottomNav et AppLoadingSkeleton harmonisent la navigation et l’attente.

## 7. Animations et interactions

Les transitions de sélection et du graphique de progression utilisent la préférence de réduction des animations. Le chat adapte également son défilement. Chargement différé des onglets, conservation des vues et TickerMode sont préservés. Aucun appel réseau décoratif ni dépendance supplémentaire.

## 8. Adaptation et accessibilité

Cinq tests rendent chacun le tableau de bord, les modules et l’accueil IA avec navigation. Ils contrôlent les exceptions de rendu, la direction et la présence de repères fonctionnels, animations désactivées.

| Taille logique | Langue | Affichage | Texte |
|---|---|---|---|
| 320 × 690 | FR | Clair | 100 % |
| 360 × 780 | AR, RTL | Sombre, contraste élevé | 130 % |
| 390 × 844 | EN | Clair, contraste élevé | 120 % |
| 430 × 900 | FR | Sombre | 100 % |
| 740 × 360 | AR, RTL | Paysage clair | 100 % |

Le sixième test ouvre le chat arabe sombre en 320 × 640 avec 275 pixels réservés au clavier. Il vérifie l’accueil, la zone tactile de saisie et l’entrée d’une question. Ces scénarios ne couvrent pas toutes les combinaisons d’écrans et de préférences.

## 9. Fichiers de cette intervention

Sous `frontend/ai_learning_dashboard`, les sources Dart travaillées sont regroupées ci-dessous.

- `lib/main.dart`
- `lib/theme/app_theme.dart`
- `lib/widgets/studio_surface.dart`, `lib/widgets/study_auth_frame.dart`, `lib/widgets/module_card.dart`, `lib/widgets/progress_chart.dart`, `lib/widgets/stat_card.dart`, `lib/widgets/app_bottom_nav.dart`, `lib/widgets/app_loading_skeleton.dart`
- `lib/screens/dashboard_screen.dart`, `lib/screens/modules_screen.dart`, `lib/screens/module_details_screen.dart`, `lib/screens/statistics_screen.dart`, `lib/screens/ai_home.dart`, `lib/screens/ai_insights_screen.dart`, `lib/screens/assistant_chat_sheet.dart`, `lib/screens/recommendations_screen.dart`, `lib/screens/settings_screen.dart`, `lib/screens/study_reminders_screen.dart`, `lib/screens/study_sessions_screen.dart`
- `test/mobile_design_test.dart`
- Dans `lib/l10n`, les fichiers `app_fr.arb`, `app_en.arb`, `app_ar.arb` et leurs sorties `app_localizations_{fr,en,ar}.dart` portent les indications de recherche abrégées.
- À la racine, ce rapport et les huit PNG de la section 11. Les autres changements préexistants du dépôt sont hors de cette liste.

## 10. Validation finale

| Commande | Référence | Résultat |
|---|---|---|
| flutter analyze --no-pub | Aucune anomalie | Aucune anomalie |
| flutter test --no-pub | 155 réussis | 161 réussis en 59 s, dont 6 nouveaux |
| pytest avec le venv existant | 144 réussis | 144 réussis et 2 sous-tests réussis en 75,48 s |

Aucune régression détectée par ces suites. Les tests backend ont utilisé des emplacements temporaires et Gemini désactivé. Le test de chat a employé un client HTTP simulé. La génération des captures est séparée du décompte.

## 11. Captures comparatives

Rendus Flutter de widgets en français, 390 × 844, thème clair, avec les mêmes données de test sur chaque paire. Les écrans sont isolés de la coque principale et de son lanceur flottant. Les polices et les marges système peuvent varier sur Android.

| Interface | Avant | Après |
|---|---|---|
| Connexion | [Avant](UI_UX_CAPTURES/avant_login.png) | [Après](UI_UX_CAPTURES/apres_login.png) |
| Tableau de bord | [Avant](UI_UX_CAPTURES/avant_dashboard.png) | [Après](UI_UX_CAPTURES/apres_dashboard.png) |
| Modules | [Avant](UI_UX_CAPTURES/avant_modules.png) | [Après](UI_UX_CAPTURES/apres_modules.png) |
| Accueil IA | [Avant](UI_UX_CAPTURES/avant_ia.png) | [Après](UI_UX_CAPTURES/apres_ia.png) |

## 12. Limites

Aucun téléphone ou émulateur disponible au moment du contrôle. Les captures ne valident donc ni le clavier système, ni les gestes, ni la coexistence des boutons flottants sur le téléphone. Les menus et dialogues n’ont pas tous été ouverts manuellement. Les tests de rendu peuvent manquer une troncature sans exception. Aucun relevé de FPS, audit TalkBack complet ou contrôle exhaustif des ratios de contraste. La communication LAN réelle et les réponses payantes n’ont pas été sollicitées pendant cette phase.

## 13. Vérification sur téléphone Android avant présentation

Sur un compte de démonstration et une base de test isolée, conserver la configuration LAN habituelle.

- [ ] Ouvrir connexion et inscription, faire apparaître le clavier, vérifier les erreurs et l’accès au dernier champ.
- [ ] Parcourir les onglets, revenir à une liste défilée, vérifier retour Android et absence de chevauchement entre assistant, ajout et navigation.
- [ ] Rechercher un module, changer le tri, ouvrir le détail, les formulaires et le calendrier puis annuler.
- [ ] Contrôler les durées des séances et les rappels, filtrer les statistiques, zoomer et tester l’export.
- [ ] Comparer prédictions, historique insuffisant et priorités des conseils.
- [ ] Ouvrir une conversation vide puis une conversation avec sources, vérifier clavier, historique et sélecteur de document sans requête payante.
- [ ] Passer en arabe puis en anglais, agrandir le texte, essayer contraste élevé, thème sombre et animations réduites.
- [ ] Vérifier les encoches, la navigation gestuelle, le paysage et le rail si la largeur le permet. Contrôler les libellés TalkBack et l’accès aux actions avec une seule main.
