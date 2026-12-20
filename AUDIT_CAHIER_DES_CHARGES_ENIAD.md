# Audit de conformité du mini-projet 10

**ENIAD Berkane · Filière IA · Développement mobile multiplateforme · 2026–2027**  
Pr. Mohamed Boudchiche · Audit du 14 décembre 2026 · Application AI Learning Dashboard

## Suivi après l’audit

**Seuil actuel de réussite · 12/20.** À la demande de l’utilisateur, le seuil de 10/20 du sujet initial a été relevé. Une moyenne strictement inférieure à 12 déclenche désormais une priorité forte. À 12 ou plus, la moyenne seule ne déclenche plus d’alerte. Une baisse reste un motif de révision. Les formules des moyennes et la pondération par coefficient restent identiques. Les constats historiques des sections 1 à 8 décrivent l’ancien seuil.

Les sections ci-dessous décrivent la situation au moment de l’audit initial. Le [rapport de conformité](FINAL_COMPLIANCE_REPORT.md) documente les corrections M1 et M2 ainsi que le test permanent S1. La recette Android M3 reste ouverte.

| Tâche complémentaire | État de l’interface Flutter |
|---|---|
| S2 · Recommandations | Un compte sans module est invité à en créer un. Sans note, la carte explique le manque de données. Pour un module avec 14, 11, 11, le filtre du module affiche « Aucun conseil prioritaire » et explique la stabilité des résultats. |
| S3 · Hors ligne | Le bandeau précise la lecture seule et la date et l’heure locales du dernier chargement de données réussi de la session. Les pages peuvent avoir des dates différentes. Si la date est inconnue, le bandeau le précise. Le message de connexion explique la nécessité de joindre le serveur. Aucune écriture différée. |
| S4 · Modules faibles | Sur le Dashboard et dans Mes modules, une moyenne strictement inférieure à 12/20 porte une mention textuelle avec le seuil. Le lecteur d’écran reçoit aussi le nom du module. Une moyenne absente ne déclenche aucune alerte. |

Après S2, S3 et S4, **167 tests Flutter réussis** et aucune anomalie à l’analyse statique. Les tests utilisent des réponses simulées. Le backend est inchangé et sa suite n’a pas été relancée pour ces trois tâches.

## Décision

Le parcours pédagogique fonctionne de bout en bout côté API. L’étudiant peut enregistrer ses notes, repérer une baisse, consulter sa justification et constater les effets d’une correction. Les cinq blocs fonctionnels obligatoires sont présents. La conformité intégrale de l’interface reste à établir sur deux points.

1. Les recommandations fondées sur des règles ne portent pas la mention illustrative explicitement demandée.
2. La saisie depuis le tableau de bord permet de renseigner la durée. Depuis les détails d’un module, cette donnée manque à l’ajout et à la correction. Une séance de travail peut donc manquer au total.

Le premier point est une exigence textuelle du sujet. Le second est une incohérence entre deux parcours, à corriger en priorité pour fiabiliser le suivi du temps. Le cahier des charges ne demande ni connexion hors ligne ni modèle prédictif entraîné.

## Méthode et portée

L’audit porte sur le code présent dans le répertoire de travail, modifications locales comprises. Il associe lecture des écrans et des services, tests automatisés et requêtes supplémentaires via le client de test FastAPI sur une base SQLite isolée. Aucun compte réel ni doublon existant n’a été modifié. Les scénarios supplémentaires sont consignés ci-dessous. Ils ne font pas partie de la suite permanente.

« Vérifié » indique un comportement couvert par un test ou une mesure. « Présent » indique une fonctionnalité identifiée dans le code. « Partiel » signale un écart précis. Aucun pourcentage arbitraire ne remplace les critères de validation.

## 1. Scénario et écrans attendus

| Écran | État | Travail accompli et preuve |
|---|---|---|
| Dashboard | Vérifié | [Tableau de bord](frontend/ai_learning_dashboard/lib/screens/dashboard_screen.dart) avec moyenne pondérée, temps, courbe chronologique, cartes des modules, notes et séances récentes. Les [cartes](frontend/ai_learning_dashboard/lib/widgets/module_card.dart) distinguent les moyennes faibles et affichent les écarts disponibles. |
| Mes modules | Vérifié | [Liste et recherche](frontend/ai_learning_dashboard/lib/screens/modules_screen.dart), ajout, modification et suppression. Les [tests des modules](backend/tests/test_modules.py) couvrent les doublons par nom ou code, y compris la casse et les espaces. |
| Saisir un résultat | Partiel | [Formulaire du Dashboard](frontend/ai_learning_dashboard/lib/screens/dashboard_screen.dart#L1270) avec module, titre, note, date et durée. Le [dialogue des détails](frontend/ai_learning_dashboard/lib/screens/module_details_screen.dart#L939) utilise le module courant et omet la durée. Un dialogue satisfait la fonction sans imposer une page séparée. |
| Détails | Vérifié | [Historique et courbe](frontend/ai_learning_dashboard/lib/screens/module_details_screen.dart#L248), actions de modification et de suppression, demande d’une seconde note quand la tendance est inconnue. Voir les [tests de l’écran](frontend/ai_learning_dashboard/test/module_details_screen_test.dart). |
| Recommandations | Partiel | [Période, module, priorités, motifs et actions](frontend/ai_learning_dashboard/lib/screens/recommendations_screen.dart). Le principe des règles et la limite pédagogique sont expliqués. Le libellé illustratif requis reste absent. |
| Statistiques | Vérifié | [Filtres](frontend/ai_learning_dashboard/lib/screens/statistics_screen.dart) sur 7 jours, 30 jours, 3 mois, tout l’historique ou dates personnalisées, choix du module et graphiques. [Tests de l’API](backend/tests/test_statistics.py). |

**Interprétation de la progression.** La courbe globale montre des notes successives qui peuvent appartenir à des matières différentes. Pour juger d’un progrès en Dart, lire l’écart sur sa carte ou ouvrir son historique. La courbe générale ne mesure pas une progression à matière constante.

## 2. Exigences obligatoires et étapes réalisées

| Exigence du MVP | Résultat | Preuve |
|---|---|---|
| Créer, modifier et supprimer une note entre 0 et 20 inclus | Vérifié | [Validation du schéma](backend/app/schemas/assessment.py), [tests des opérations et de la durée](backend/tests/test_assessments.py). |
| Moyenne par module et écart des deux dernières évaluations | Vérifié | [Calculs](backend/app/services/calculation_service.py) et [tests](backend/tests/test_calculations.py). La moyenne globale tient compte des coefficients et exclut les modules sans note. |
| Filtrer par période et module, présenter des cartes ou barres | Vérifié | Statistiques et recommandations filtrables. Le Dashboard reste une synthèse globale. Les dates limites sont incluses. |
| Expliquer les priorités par des seuils | Vérifié | [Moteur](backend/app/services/recommendation_service.py) et [tests des règles](backend/tests/test_recommendations.py). Les motifs peuvent se cumuler dans une même recommandation. |
| Gérer absence de note et note unique | Vérifié | Sans note, moyenne absente et invitation à commencer. Avec une note, moyenne disponible et tendance absente. La valeur zéro reste réservée à un écart effectivement nul. |

Les cinq étapes de réalisation ont des éléments vérifiables. Les [supports de démonstration](demonstration/README.md) et les données fictives des tests couvrent la préparation du jeu d’essai. Les formulaires et modèles couvrent la saisie. Les services calculent moyenne, évolution et priorité. Les écrans exposent filtres, graphiques et conseils. Les tests permanents et le scénario ci-dessous couvrent les cas limites, dont les notes égales.

## 3. Contrôle expérimental du scénario ENIAD

Deux modules de même coefficient 2,5 ont été créés. Chaque évaluation dure 60 minutes. Les dates sont les 1er, 2 et 3 mai 2026 pour Dart et les 1er et 2 mai pour Flutter. Les résultats sont lus sur les routes du Dashboard et des recommandations après écriture.

| Manipulation | Résultat observé | Conclusion |
|---|---|---|
| Dart, première note 14 | Moyenne 14, tendance absente, motif ONE_GRADE, 60 min | Aucune progression inventée |
| Dart, 14 puis 11 puis 8 | Moyenne 11, écart −3, priorité forte, motifs BELOW_TWELVE et DECLINE | La baisse de trois points explique la priorité forte malgré une moyenne supérieure à 10 |
| Flutter, 13 puis 16 | Moyenne 14,5, écart +3, priorité faible, motif PROGRESS | Progression positive |
| Bilan des cinq notes | Moyenne générale 12,75 et 300 min | Les deux moyennes de modules ont le même poids |
| Correction avec −1 puis 21 | HTTP 422 dans les deux cas | Valeurs interdites refusées |
| Correction avec 0 puis 20 | HTTP 200 dans les deux cas | Bornes acceptées |
| Dernière note Dart remplacée par 11 | Moyenne Dart 12, écart 0, moyenne générale 13,25. Seule la recommandation Flutter reste affichable | Stabilité correctement calculée. Aucune règle active pour Dart |
| Dernière note Dart remplacée par 17 | Moyenne Dart 14, écart +6, moyenne générale 14,25, priorité faible, toujours 300 min | Recalcul à la lecture suivante sans doubler les séances |
| Filtre Dart jusqu’au 2 mai inclus après correction | Une recommandation forte | La note du 3 mai est exclue. La baisse de 14 à 11 redevient visible |

Les quatre tests de validation demandés sont satisfaits pour les comportements contrôlés. L’API recalcule les valeurs dès la requête suivante. Le [contrôleur de détails](frontend/ai_learning_dashboard/lib/controllers/module_details_controller.dart) recharge après mutation. Les [onglets](frontend/ai_learning_dashboard/lib/main.dart#L321) actualisent leurs données à leur sélection. Une mise à jour simultanée de tous les onglets masqués n’a pas été démontrée.

## 4. IA, explicabilité et limites

| Condition | Effet pédagogique |
|---|---|
| Moyenne inférieure à 10 | Priorité forte |
| Moyenne comprise entre 10 inclus et 12 exclu | Priorité moyenne si aucun motif plus fort |
| Dernière note en baisse | Révision ciblée, priorité moyenne, forte dès 3 points perdus |
| Moyenne au moins égale à 14 et tendance stable ou positive | Encouragement de priorité faible |
| Données insuffisantes | Motif informatif. Une note faible peut aussi déclencher un conseil sur la moyenne |
| Aucun seuil actif | Aucune recommandation pour le module, notamment à 12 avec deux dernières notes égales |

La priorité la plus élevée est retenue. Les coefficients interviennent dans la moyenne générale. Leur utilisation pour classer les conseils est facultative. Les règles repèrent une matière à retravailler. Sans étiquetage des exercices par notion, elles ne permettent pas d’attribuer la baisse à un chapitre précis ni de poser un diagnostic.

L’application comporte également un [service de modèles prédictifs](backend/app/ml/prediction/ml_service.py) distinct. Sa présence ne prouve pas qu’un modèle est exécuté pour une recommandation donnée. La [traduction française](frontend/ai_learning_dashboard/lib/l10n/app_fr.arb#L390) prévoit une mention illustrative. L’[écran de recommandations](frontend/ai_learning_dashboard/lib/screens/recommendations_screen.dart#L247) utilise un badge sur les règles et une explication, sans afficher cette mention. Préférer « Résultat illustratif · conseil fondé sur des règles pédagogiques » puisque le calcul est effectué sur le serveur.

## 5. Données et organisation

| Élément suggéré | Équivalent observé |
|---|---|
| LearningModule | [Modèles de modules](frontend/ai_learning_dashboard/lib/models/module_models.dart), identifiant, nom et coefficient, avec code supplémentaire |
| Assessment | [Modèle API](frontend/ai_learning_dashboard/lib/models/api/assessment_model.dart), note, date, module et durée. La conversion vers le [modèle des détails](frontend/ai_learning_dashboard/lib/services/module_details_repository.dart) perd la durée dans la représentation locale |
| LearningRecommendation | [Modèle de recommandation](frontend/ai_learning_dashboard/lib/models/api/recommendation_model.dart), module, priorité, motifs, moyenne et tendance |
| Structure et état | [lib](frontend/ai_learning_dashboard/lib) contient main.dart, models, screens, widgets et data. Les contrôleurs ChangeNotifier et les StatefulWidget séparent état partagé et interactions locales. Les services FastAPI centralisent les règles et SQLite conserve les données |

Cette organisation respecte les responsabilités demandées. Elle implique une dépendance au serveur pour la connexion et les écritures. Le [cache de session](frontend/ai_learning_dashboard/lib/core/network/session_read_cache.dart) permet certaines relectures après connexion. Il est limité à 20 réponses et 200 000 caractères sérialisés. Il ne garantit ni la disponibilité de tous les écrans ni la fraîcheur des chiffres.

## 6. Valeur ajoutée au-delà du minimum

| Fonction réalisée | Bénéfice pour l’étudiant | Limite ou preuve |
|---|---|---|
| Authentification et séparation des comptes | Deux étudiants peuvent suivre les mêmes matières sans mélanger leurs notes | [Tests d’authentification](backend/tests/test_auth_registration.py) et calculs isolés par utilisateur |
| Contrôle des doublons par utilisateur | Évite de disperser les résultats entre deux fiches presque identiques | [Service modules](backend/app/services/module_service.py). Les doublons historiques restent présents |
| Séances indépendantes ou liées à une évaluation | Permet de suivre le temps même sans quiz et de corriger une durée liée | [Tests des séances](backend/tests/test_study_sessions.py) |
| Exports PDF et CSV | Permet de conserver ou comparer un bilan hors application | [PDF](frontend/ai_learning_dashboard/test/statistics_pdf_test.dart) et [CSV](frontend/ai_learning_dashboard/test/statistics_csv_test.dart) |
| Français, arabe et anglais, interface adaptative | Facilite la lecture et la navigation sur plusieurs formats | [Localisation](frontend/ai_learning_dashboard/test/localization_test.dart) et [tests adaptatifs](frontend/ai_learning_dashboard/test/dashboard_responsive_test.dart) |
| Assistant conversationnel et analyses prédictives | Offre une autre façon d’interroger ses résultats | [Tests de contexte](backend/tests/test_chat_context.py) et [tests IA](backend/tests/test_ai.py). Qualité pédagogique réelle et disponibilité des fournisseurs externes non mesurées |
| Consultation hors ligne partielle | Permet de relire certaines données lors d’une coupure | [Client réseau](frontend/ai_learning_dashboard/lib/core/network/api_client.dart). Un premier login exige FastAPI |

## 7. Tâches restantes par priorité

Les priorités ci-dessous sont une proposition de livraison. Seul M1 correspond à un libellé explicitement imposé et manquant. M2 vise la cohérence du parcours. M3 est un contrôle de recette.

| Priorité | Tâche | Critère pour la clôturer |
|---|---|---|
| Must have · M1 | Afficher la mention illustrative sur les conseils sans modèle exécuté et vérifier les autres modes de repli | Badge visible près du résultat, traduit, testé avec et sans modèle. L’explication des seuils reste visible |
| Must have · M2 | Harmoniser la durée entre Dashboard et Détails | Créer une note de 25 min depuis Détails, la corriger à 40 min, changer uniquement le score, puis supprimer. Vérifier successivement 25, 40, 40 et 0 min sur un module vierge |
| Must have · M3 | Valider le parcours complet sur téléphone connecté à FastAPI | Rejouer les cinq notes, corriger 8 en 17, revenir au Dashboard et vérifier 14,25, +6 pour Dart et le conseil actualisé sans relance manuelle |
| Should have · S1 | Conserver le scénario ENIAD comme test automatisé transversal | Une commande vérifie les valeurs de la section 3, y compris l’écart nul et le filtre après correction |
| Should have · S2 | Distinguer « aucun conseil prioritaire » et « aucune donnée » | Un module avec 14, 11, 11 reste consultable avec un message de stabilité même si le moteur ne renvoie aucun conseil |
| Should have · S3 | Clarifier la lecture hors ligne | Afficher la date de dernière synchronisation et expliquer pourquoi l’authentification ou l’enregistrement exige le serveur |
| Nice to have · N1 | Associer des notions aux quiz | Distinguer deux chapitres d’un même module et justifier un conseil sur les résultats du chapitre concerné |
| Nice to have · N2 | Transformer un conseil en séance planifiée | Préremplir le module et l’objectif, laisser l’étudiant choisir la date et confirmer |
| Nice to have · N3 | Comparer deux périodes de même durée | Afficher les deux moyennes, le nombre de notes et l’écart, avec état explicite si une période est vide |

## 8. Contrôles exécutés et limites

- FastAPI, depuis backend avec le Python de venv et pytest sur tests, répertoire temporaire dédié. **197 tests et 2 sous-tests réussis**.
- Flutter, depuis frontend/ai_learning_dashboard avec `flutter test --no-pub -r expanded`. **161 tests réussis**.
- Analyse statique avec `flutter analyze --no-pub`. **Aucun problème signalé**.
- Vérification complémentaire sur base temporaire avec les valeurs du sujet, détaillée en section 3.
- Aucun essai physique Android ou iOS pendant cet audit. Les tests Flutter et FastAPI ont été lancés séparément. Ils ne garantissent pas le fonctionnement du réseau entre le téléphone et la machine hôte. Les supports existants ne remplacent pas une nouvelle recette.

**Ordre conseillé pour la soutenance.** Montrer d’abord la chute de Dart et la progression de Flutter. Filtrer les dates, corriger la note et revenir à la synthèse. Conclure par le temps de travail inchangé et la disparition de l’alerte forte sur la période complète. Présenter ensuite les exports et l’assistant comme des compléments.
