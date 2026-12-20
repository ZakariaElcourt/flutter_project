# Rapport final — Analyses intelligentes

## Résumé

L’écran étudiant s’appelle **Mes analyses intelligentes**. Il présente les priorités de révision, une estimation de prochaine note et l’évolution observée, les groupes de modules similaires et des conseils produits par le service de recommandations existant. Le chatbot Gemini et le RAG, déjà validés sur Android, n’ont pas été touchés. Aucun appel Gemini ni déploiement n’a été effectué.

## Cause du problème K-Means

1. L’ancien parcours entraînait et sauvegardait K-Means uniquement avec `POST /ai/train`.
2. À la lecture, la présence d’un fichier d’entraînement suffisait pour annoncer le modèle comme disponible. Les lectures transformaient les modules actuels avec l’ancien scaler et leur attribuaient des labels à partir des anciens centroïdes, sans réajuster le modèle à la liste actuelle. Même un compte sans module éligible pouvait donc recevoir `available: true` sans aucune affectation. Sans fichier initial et sans entraînement manuel, le parcours ne produisait aucun groupe, même avec assez de données. Le problème concernait donc la disponibilité et la fraîcheur du résultat, pas un simple problème de rendu.
3. Flutter affichait d’abord le statut technique; les affectations et les centroïdes étaient plus bas et nommés par leurs identifiants. Le statut pouvait donc être confondu avec un résultat disponible.

Le test de régression recrée un artefact puis retire **uniquement dans une base jetable** les données nécessaires : le nouvel état renvoie `available: false`, la raison `no_grades`, aucune affectation et aucune métrique, sans effacer l’archive.

## Calcul réel et données

Constat en lecture seule sur le dossier local associé aux archives existantes : 5 modules notés, dont 4 avec au moins deux notes, et 18 séances enregistrées. Ce sont des agrégats, pas un entraînement de vérification sur ce dossier. La validation mesurée ci-dessous utilise exclusivement une base synthétique.

- Les modules, notes et séances viennent de la SQLite académique du compte authentifié. L’identifiant utilisateur borne les lectures; un deuxième compte synthétique a été testé. Aucune donnée du second compte n’est retournée au premier.
- Une ligne par module ayant au moins deux notes : **moyenne**, **variation des deux dernières notes**, **total de minutes enregistré dans les séances**, **nombre d’évaluations**, **écart-type des notes**. Les identifiants, noms et coefficients ne sont pas des entrées du clustering; la durée saisie sur une évaluation n’est pas sommée une seconde fois.
- Sur `GET /ai/clusters` et `GET /ai/insights`, le calcul se fait en lecture seule d’après l’état actuel : `StandardScaler`, puis le vrai `KMeans.fit_predict` de scikit-learn, avec graine 42 et 10 initialisations. Le parcours normal ne crée pas de fichier de modèle; le point d’entrée manuel existant reste disponible pour les outils techniques. Le nombre de groupes est ajusté au nombre de lignes et de profils distincts (2 ou 3 dans le parcours normal). Pour le point d’entrée manuel : `min(k demandé, profils distincts, max(2, ⌊n/2⌋))`. Il faut au moins **3 modules éligibles et 2 profils distincts**; sinon aucun groupe n’est inventé. Les cinq variables standardisées servent à former les groupes, puis les centres sont reconvertis dans les unités d’origine pour les interpréter.
- Le nombre d’affectations correspond aux modules éligibles; seules les partitions non vides sont admises. La silhouette n’est calculée que si le nombre de labels est compris entre 2 et le nombre d’échantillons moins 1. Les intitulés se fondent sur les résultats et sur le temps **saisi par évaluation** comparé entre groupes. Zéro minute enregistrée n’est pas interprété comme une absence de travail.
- Les détails techniques restent dans l’API et les tests. `/ai/insights` ajoute les observations nécessaires à Flutter : moyenne, évolution, nombre de séances, total de minutes et dernières notes ordonnées (jusqu’à huit). Les points d’entrée existants restent compatibles avec les champs qu’ils exposaient.

## État des trois modèles

Les trois archives locales existaient déjà, datées du 12 décembre 2026 à 23 h 54 UTC; elles n’ont pas été réentraînées ni remplacées. Leur métadonnée indique un **arbre personnalisé sur 5 modules** (100 % d’accord avec ses propres classes d’entraînement provisoires, pas une exactitude externe), une **régression personnalisée sur 17 transitions** (MAE chronologique 2,56/20, RMSE 2,71/20) et un **K-Means sur 4 modules et 3 groupes** (inertie 0,886, silhouette 0,271; cette répartition implique au moins deux groupes d’un seul module). Cela confirme qu’un ancien ajustement avait réellement eu lieu, mais ne prouve pas que ses groupes décrivent les données courantes. L’arbre et la régression personnalisés gardent la priorité lorsqu’ils existent; les artefacts partagés ci-dessous ont été testés sur un compte synthétique sans archive personnelle.

| Modèle | État vérifié | Variables et portée |
|---|---|---|
| Arbre de décision | Artefact partagé OULAD lu et utilisé sur le compte synthétique, à défaut d’un artefact individuel. 12 575 exemples d’entraînement. Exactitude équilibrée 65,0 %, précision des alertes 37,9 %, rappel 51,2 % sur le test OULAD du modèle livré. | Le modèle partagé utilise la moyenne des deux premières notes. Le résultat est un signal de révision, pas une probabilité d’échec. L’arbre personnalisé utilise les cinq mêmes variables de module que K-Means; ses classes d’entraînement viennent de règles pédagogiques. Ce parcours n’a pas été réentraîné ni modifié. |
| Régression linéaire | Artefact partagé OULAD lu et utilisé sur le compte synthétique, à défaut d’un artefact individuel. 78 105 exemples d’entraînement; MAE test 2,55/20 (référence dernière note : 2,98/20). | Rang de l’évaluation à venir, dernière note, moyenne des notes précédentes. Au moins deux notes dans le module. C’est une estimation; précision non validée sur la population de l’ENIAD. |
| K-Means | Un vrai regroupement calculé sur les modules courants lorsque les données suffisent. Il peut être indisponible pour un autre compte ou après modification du dossier. | Analyse descriptive non supervisée, sans diagnostic de l’étudiant. Les anciens fichiers de modèle présents ont été conservés; ils ne dictent plus les groupes courants. |

## Résultats mesurés sur un compte synthétique

FastAPI a servi les résultats du compte de test et du service de recommandations, puis les vrais repositories Flutter ont désérialisé ces réponses pour afficher l’écran. Ensemble de **6 modules, 12 notes, 6 séances**, avec **3 groupes**. Inertie : **1,908994**; silhouette : **0,716227**. Ces chiffres concernent uniquement ce scénario de test, pas des étudiants réels.

| ID technique | Description | Modules | Moyenne /20 | Évolution (points) | Minutes saisies | Nb notes | Écart-type |
|---|---|---|---:|---:|---:|---:|---:|
| 0 | Résultats à consolider | Bases de données, Vision artificielle | 12,25 | +0,50 | 105 | 2 | 0,25 |
| 1 | Résultats solides, plus de temps par évaluation | Développement mobile, Intelligence artificielle | 17,50 | +2,00 | 195 | 2 | 1,00 |
| 2 | Résultats à renforcer, moins de temps par évaluation | Algorithmique, Réseaux | 7,50 | +2,00 | 42,50 | 2 | 1,00 |

Les six prochaines notes estimées par le modèle partagé sont respectivement **10,35**, **10,96**, **13,25**, **13,62**, **16,40** et **17,00** (Algorithmique, Réseaux, Bases de données, Vision artificielle, Développement mobile, Intelligence artificielle). Ces prédictions ne sont pas des notes cibles ni une nouvelle validation du modèle. Les groupes restent identiques sur deux lectures successives. Un autre compte, avec un seul module éligible, n’obtient aucun groupe. Les profils identiques et l’absence de séances sont aussi testés séparément.

## Interface étudiante et captures

- **Priorités** : modules et moyenne actuelle, niveau, explication et conseil; aucun pourcentage de risque.
- **Prochaines performances** : choix d’un module, estimation sur 20 si disponible, variation et tracé des notes réellement saisies lorsque l’historique suffit.
- **Profil d’apprentissage** : groupes nommés à partir de leurs caractéristiques, modules associés et conseil. Si rien n’est calculable, un message indique ce qui manque.
- **Conseils personnalisés** : résultats du service existant, sans avis inventé si la source est vide ou inaccessible.
- Le statut d’entraînement, le bouton technique d’entraînement, dates, tailles d’échantillons, méthodologie, métriques, importances, codes, identifiants de groupe, libellés FastAPI/SQLite et détails internes ne sont plus visibles côté étudiant. Les états de chargement, absence de notes, absence de séances, données insuffisantes et erreur serveur utilisent des messages locaux. Les trois langues et les thèmes de l’application restent disponibles.

Captures de widgets Flutter en largeur téléphone **420 × 880**, en français. Ce ne sont pas des captures issues d’un téléphone physique. « Avant » utilise le jeu de réponses fictives des tests de l’écran historique, « après » les réponses de FastAPI sur une base SQLite temporaire. Aucune donnée de compte réelle n’est dans les images.

| Avant : statuts et méthodologie | Après : vue étudiante |
|---|---|
| ![Ancien écran](docs/ml_validation/avant-statuts.png) | ![Nouvel écran](docs/ml_validation/apres-priorites.png) |

- [Avant — détails techniques K-Means](docs/ml_validation/avant-kmeans.png)
- [Après — prochaine note et courbe](docs/ml_validation/apres-performances.png)
- [Après — profil de modules](docs/ml_validation/apres-profil.png)
- [Après — conseils](docs/ml_validation/apres-conseils.png)

## Fichiers modifiés

- Backend : `backend/app/api/ai.py`, `backend/app/ml/prediction/ml_service.py`, `backend/app/ml/preprocessing/data_preprocessor.py`, `backend/app/ml/training/kmeans.py`, `backend/app/schemas/ai.py`.
- Tests backend : `backend/tests/test_ai.py`, `backend/tests/test_kmeans_current.py`.
- Flutter (dans `frontend/ai_learning_dashboard`) : `lib/screens/ai_insights_screen.dart`, `lib/controllers/ai_insights_controller.dart`, `lib/models/api/ai_models.dart`, `lib/main.dart` pour l’injection des conseils, `test/ai_insights_repository_test.dart` et `test/widget_test.dart` (navigation vers le nouvel écran).
- Traductions Flutter : `lib/l10n/app_fr.arb`, `app_en.arb`, `app_ar.arb` et les quatre fichiers générés `app_localizations*.dart`.
- Documentation : ce rapport et les six images de `docs/ml_validation/`.

## Vérifications

- `pytest` : **183 tests et 2 sous-tests réussis** (127,05 s, code de sortie 0), avec bases et modèles de test redirigés en temporaire. Le transport Gemini réel était bloqué.
- `flutter analyze --no-pub` : **aucune anomalie**.
- `flutter test --no-pub` : **161 tests réussis** (1 min 58 s, code de sortie 0). Le test de navigation a été adapté au nouveau titre et au nouveau message lorsqu’une erreur survient. Les tests ciblés couvrent aussi l’arabe RTL avec thème sombre et texte agrandi, les conseils, la lecture des résultats disponibles, et les états vides.
- Capture sur widget : **six fichiers PNG vérifiés**, dont quatre rendus du nouvel écran via les repositories Flutter et les réponses FastAPI synthétiques. Pas de test physique Android.

## Limites et validation attendue

La composition des groupes peut changer quand des notes ou séances sont ajoutées. Si les séances ne sont pas saisies, le temps étudié n’est pas connu : les conseils ne doivent pas en déduire un manque d’effort. L’arbre partagé est binaire et n’invente pas une classe moyenne; le niveau « moyenne » est affiché lorsqu’il est réellement fourni par le parcours de classification. Le seuil de trois modules permet de lancer une analyse descriptive, pas d’établir une validité scientifique. Les métriques OULAD ne mesurent pas les performances sur les dossiers ENIAD.

Aucune base réelle ni aucun artefact local existant n’a été modifié par les tests. Aucune installation ou validation de cette refonte sur Android n’a été effectuée. Prochain contrôle : ouvrir l’écran avec FastAPI et Flutter mis à jour; vérifier les priorités, l’estimation, le profil et les conseils sur le téléphone.

