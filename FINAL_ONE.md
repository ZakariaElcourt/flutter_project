# FINAL ONE · Audit final de AI Learning Dashboard

**ENIAD Berkane · Mini-projet 10 · Développement mobile multiplateforme · Filière IA**  
14 décembre 2026 · Version locale Windows · Référence Git locale `dbaed60` avec changements non enregistrés dans ce commit

## 1. Décision de clôture

**Conserver le gel du développement.** Le code examiné couvre les cinq blocs fonctionnels du MVP et les six interfaces attendues. Les résultats automatisés consignés sont favorables. La dernière version reste à valider sur Android physique avant de déclarer le parcours mobile opérationnel sur le téléphone de soutenance.

Deux précautions comptent pour la présentation.

1. **Utiliser la copie locale identifiée.** Le dernier commit local ne suffit pas à reproduire le projet examiné. Plusieurs fichiers indispensables sont hors suivi Git.
2. **Annoncer le seuil personnalisé.** Le sujet propose 10/20 comme exemple. L’application signale une moyenne strictement inférieure à 12/20. Cette adaptation doit être expliquée au jury.

Aucun défaut bloquant supplémentaire n’a été identifié dans les parcours examinés en lecture statique. Cet audit ne certifie ni une livraison en production ni la validité prédictive des modèles sur les étudiants de l’ENIAD.

## 2. Portée et niveau de preuve

| Vérification | Résultat | Origine |
|---|---|---|
| Syntaxe Python | 67 fichiers applicatifs et 25 fichiers de tests analysés sans erreur de syntaxe | Lecture des fichiers et analyse AST pendant cet audit, sans exécuter l’application |
| Inventaire Flutter | 91 fichiers Dart sous lib, 37 sous test et 2 sous integration_test | Comptage local, fichiers de support inclus |
| Traductions | 469 clés de messages par langue. Aucune clé française absente en anglais ou en arabe | Lecture des trois fichiers ARB et contrôle des trois messages du seuil |
| Backend | 209 tests et 2 sous-tests réussis | Dernier passage consigné dans le [rapport de conformité](FINAL_COMPLIANCE_REPORT.md) |
| Flutter | 168 tests réussis, analyse statique sans anomalie | Même rapport, exécution antérieure |
| Téléphone Android | Validation de la dernière version en attente | Aucune nouvelle exécution physique |
| Gemini | Disponibilité réelle, quotas et qualité des réponses non vérifiés | Aucun appel externe |

Les suites pytest, flutter test et flutter analyze n’ont pas été relancées pendant ce dernier audit documentaire. Les résultats antérieurs ne constituent pas une validation indépendante du porteur du projet. Les comparaisons de clés ne garantissent pas la qualité linguistique ni la mise en page sur un téléphone.

## 3. Conformité au cahier des charges

| Parcours | Éléments retrouvés | Point de contrôle en démonstration |
|---|---|---|
| [Dashboard](frontend/ai_learning_dashboard/lib/screens/dashboard_screen.dart) | Moyenne pondérée, courbe, temps, cartes et séances récentes | Vérifier la moyenne globale après correction. La courbe peut mélanger plusieurs matières |
| [Mes modules](frontend/ai_learning_dashboard/lib/screens/modules_screen.dart) | Recherche, création, édition, suppression et [contrôle des doublons](backend/app/services/module_service.py) par compte | Saisir un nom existant avec une casse différente et un autre code |
| Saisir un résultat | Formulaires depuis le Dashboard et les [détails](frontend/ai_learning_dashboard/lib/screens/module_details_screen.dart), note, date, module et durée | Vérifier le préremplissage de la durée et la conservation de 11,99 |
| Détails | Historique, courbe, modification et suppression | Une seule note doit produire une tendance indisponible |
| [Recommandations](frontend/ai_learning_dashboard/lib/screens/recommendations_screen.dart) | Priorités, motifs, actions, filtres, mention illustrative et actualisation au retour des détails | Distinguer un module vide, un module stable et une baisse |
| [Statistiques](frontend/ai_learning_dashboard/lib/screens/statistics_screen.dart) | Périodes, dates personnalisées, module et graphiques | Exclure la dernière évaluation par la date de fin |

Les cinq exigences du MVP sont couvertes par les [validations des notes](backend/app/schemas/assessment.py), les [calculs](backend/app/services/calculation_service.py), les filtres et cartes, les [règles explicables](backend/app/services/recommendation_service.py) et la gestion des historiques incomplets. Les formulaires sont intégrés aux écrans concernés.

### Calculs à défendre devant le jury

- Une note valide appartient à [0, 20]. Zéro est une note réelle. Sans note, la moyenne est absente.
- La moyenne d’un module est la moyenne arithmétique de ses notes. La moyenne générale vaut la somme des moyennes multipliées par les coefficients divisée par la somme des coefficients des modules évalués.
- La tendance compare les deux dernières évaluations de la sélection. Deux notes identiques donnent 0. Une seule note ne permet pas de calculer cette différence.
- Le [service des évaluations](backend/app/services/assessment_service.py) synchronise la séance liée. Le total additionne les séances et ne recompte pas la durée de la note.
- Les [cartes](frontend/ai_learning_dashboard/lib/widgets/module_card.dart) signalent les modules sous 12 avec un texte accessible. Le [formatage](frontend/ai_learning_dashboard/lib/models/dashboard_models.dart) conserve les centièmes utiles.

### Seuil et cas limites

| Moyenne | Comportement attendu pour la moyenne seule |
|---|---|
| Absente | Information sur les données manquantes, aucune alerte de moyenne faible |
| 0, 9,99, 10 ou 11,99 | Priorité forte |
| 12, 12,01 ou 20 | Aucune alerte de moyenne faible. Avec une seule note, information sur l’historique insuffisant |

Une perte de moins de 3 points motive une priorité moyenne, sauf motif plus fort. Une perte d’au moins 3 points motive une priorité forte, même au-dessus de 12. Une moyenne d’au moins 14 avec une variation positive ou nulle donne lieu à un encouragement. Le code historique `BELOW_TEN` sert à lire d’anciennes réponses. Il ne fixe pas le seuil actuel. Les messages de l’interface ont été contrôlés dans les [ressources FR, EN et AR](frontend/ai_learning_dashboard/lib/l10n).

## 4. Scénario de référence ENIAD

Deux coefficients de 2,5, cinq évaluations de 60 minutes. Flutter conserve 13 puis 16, soit 14,5 de moyenne et +3. Les valeurs suivantes sont les résultats attendus recalculés à partir des notes et couverts par le [test permanent](backend/tests/test_assessments.py).

| Notes Dart | Moyenne Dart | Variation | Moyenne générale | Conseil Dart |
|---|---:|---:|---:|---|
| 14, 11, 8 | 11 | −3 | 12,75 | Forte, deux motifs |
| 14, 11, 11 | 12 | 0 | 13,25 | Aucun conseil prioritaire |
| 14, 11, 17 | 14 | +6 | 14,25 | Encouragement |

Le temps reste à 300 minutes pour les trois étapes. En filtrant Dart sur les deux premières dates, la moyenne redevient 12,5 et la variation −3 rétablit une priorité forte. Le passage de 10 à 12 ajoute un motif à la première étape sans changer les priorités finales de ce scénario.

## 5. Architecture et valeur ajoutée

Flutter gère les écrans, contrôleurs, dépôts et appels HTTP. FastAPI vérifie la session, applique les règles et filtre les données du compte. SQLAlchemy assure la persistance dans SQLite. Les tests existants couvrent notamment l’isolation entre comptes, les opérations sur les résultats et la synchronisation des séances.

| Composant | Valeur pour l’étudiant | Limite à expliquer |
|---|---|---|
| Règles pédagogiques | Justification immédiate à partir des notes | Indicateurs illustratifs. Une moyenne seule ne permet pas d’identifier un chapitre précis |
| [Arbre de décision](backend/app/ml/pretrained/oulad_first_two_tree.json) | Signal de révision précoce | L’arbre partagé compare les deux premières notes à un seuil appris de 14,25. Exactitude équilibrée enregistrée de 64,96 % sur OULAD |
| [Régression linéaire](backend/app/ml/pretrained/oulad_next_grade.json) | Estimation de la prochaine note | Erreur absolue moyenne enregistrée de 2,55 points sur OULAD. Aucune garantie individuelle |
| [K-Means](backend/app/ml/training/kmeans.py) | Regroupement dynamique des matières selon cinq variables | Au moins trois modules ayant chacun deux notes et au moins deux profils distincts. Les deux matières du scénario officiel ne suffisent pas |
| [Orion](backend/app/api/chat.py) et [recherche documentaire](backend/app/services/chat_documents.py) | Questions sur les données du compte et les documents, réponses générales via Gemini | Les calculs étudiants ont lieu sur FastAPI. L’envoi documentaire dépend du mode et de la configuration. Vérifier les citations |
| [Cache de session](frontend/ai_learning_dashboard/lib/core/network/session_read_cache.dart) | Relecture partielle après une connexion réussie | Premier login et écritures dépendants du serveur. Le dernier chargement réussi ne garantit pas la fraîcheur de chaque écran |
| Exports, langues et accessibilité | PDF, CSV, français, anglais, arabe et indications textuelles | Lecture des exports et rendu arabe à confirmer sur l’appareil de présentation |

Les chiffres OULAD proviennent des fichiers JSON relus pendant cet audit. Aucun entraînement ni calcul de performance supplémentaire. Un modèle personnel utilisable peut primer sur le modèle partagé. Le [guide de présentation IA](GUIDE_PRESENTATION_IA.md) décrit les deux chemins et les questions possibles du jury.

## 6. Risques résiduels et reproductibilité

| Priorité | Constat | Conséquence pratique |
|---|---|---|
| Haute | Validation Android physique de la dernière version encore ouverte | La connexion au PC, le clavier, le rendu et la navigation réelle restent à confirmer |
| Haute | Avant création de ce rapport, Git signalait 127 entrées modifiées, 4 suppressions indexées, 3 suppressions non indexées et 83 entrées non suivies, dossiers inclus | Une copie du seul commit local omet des éléments utilisés par l’application. L’état du dépôt distant n’a pas été vérifié |
| Moyenne | Les deux JSON OULAD, le cache de session, des services Flutter et le dossier integration_test sont notamment hors suivi | Pour la soutenance, identifier la copie locale validée. Ne pas supposer que la sauvegarde stable est identique |
| Moyenne | Le mode debug Android autorise HTTP local | Tester avec un compte fictif sur un réseau de confiance. Une réussite en debug ne valide pas une compilation de production |
| Faible pour une démonstration individuelle | La prévention des doublons normalisés repose sur le service. La [contrainte SQL](backend/app/models/module.py) porte sur le code exact par compte | Les doublons historiques ne sont pas fusionnés. L’unicité des noms normalisés en cas d’écritures simultanées n’est pas garantie |

Les quatre suppressions déjà indexées concernent des archives SQLite. Les trois suppressions restantes concernent un ancien écran de saisie, son service et un test. Aucune référence Dart aux deux anciens fichiers applicatifs n’a été trouvée dans la recherche ciblée. Aucun fichier supprimé n’a été restauré ou retiré pendant cet audit.

## 7. Suivi final et fiche de validation Android

M1 et M2 sont présents dans le code. S1 à S4 sont documentés dans le [suivi de conformité](AUDIT_CAHIER_DES_CHARGES_ENIAD.md). La seule ligne S4 conservée dans ce suivi utilise 12/20. Les options N1 à N3 restent hors périmètre. **M3 demeure la condition de validation physique.**

Utiliser les [commandes de reconstruction et de test](FINAL_COMPLIANCE_REPORT.md#7-reconstruction-et-recette-sur-android-physique) avec une base temporaire et un compte fictif. Laisser les cases ouvertes jusqu’à observation sur l’appareil.

- [ ] Noter le modèle du téléphone, la version Android, la date et la copie de l’application utilisée.
- [ ] Vérifier la réponse de /health depuis le téléphone, puis la connexion et l’isolation de deux comptes fictifs.
- [ ] Tester un module vierge, une seule note, une note à 11,99 puis à 12. Vérifier la valeur après réouverture du formulaire.
- [ ] Sur un module vierge, vérifier 25 → 40 → 40 → 0 minutes après création, correction de durée, correction du score seul et suppression.
- [ ] Rejouer le tableau ENIAD de la section 4, revenir au Dashboard et aux conseils sans redémarrer, puis filtrer la période.
- [ ] Passer en langue arabe et contrôler le sens de lecture, le badge illustratif, la saisie et les alertes.
- [ ] Vérifier la consultation hors ligne d’une page déjà chargée, puis la reprise après retour du serveur.
- [ ] Vérifier les exports et la question étudiante « Mes recommandations » sur le compte fictif. Un appel Gemini réel n’est pas nécessaire pour cette recette.

**Résultat physique à renseigner** · Appareil ______ · Android ______ · Date ______ · Verdict ______ · Observations ______

**Clôture.** Ce dernier passage a créé uniquement `FINAL_ONE.md`. Aucun changement applicatif, accès aux données réelles, appel Gemini, réentraînement, commit, publication ou modification de la sauvegarde stable. Développement gelé dans l’attente de la validation Android.
