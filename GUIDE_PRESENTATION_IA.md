# Présenter l’intelligence artificielle de AI Learning Dashboard

**ENIAD Berkane · Filière IA · Développement mobile multiplateforme · Mini-projet 10**  
Guide de soutenance · 8 minutes d’exposé, 3 minutes de démonstration, puis questions

> **Introduction à dire au jury**  
> « Un étudiant obtient 14, puis 11, puis 8 en Dart. Sa moyenne est de 11 sur 20. Que peut-il faire avec ce chiffre ? Notre application lui montre la baisse, explique pourquoi une révision est prioritaire et lui permet de vérifier comment le conseil évolue après une correction. Je vais distinguer ce que l’application calcule, ce que les modèles estiment et ce que l’assistant peut expliquer. »

## 1. Plan de l’exposé

| Temps | Diapositive | Idée à faire retenir |
|---|---|---|
| 0:00–0:40 | Le problème de l’étudiant | Partir de 14, 11, 8 et demander quelle matière réviser |
| 0:40–1:30 | Architecture et données | Les calculs et les modèles s’exécutent côté FastAPI |
| 1:30–2:20 | Recommandations explicables | Une priorité doit avoir un motif vérifiable |
| 2:20–3:35 | Arbre de décision | Distinguer signal précoce et situation actuelle |
| 3:35–4:35 | Régression linéaire | Estimer une note et expliquer l’erreur possible |
| 4:35–5:35 | K-Means | Regrouper les matières aux profils proches |
| 5:35–7:05 | Orion, Gemini et RAG | Choisir une source adaptée à la question |
| 7:05–8:00 | Évaluation et limites | Montrer ce qui a été mesuré et ce qui reste incertain |

Les paragraphes en citation peuvent être prononcés tels quels. Garder les formules, les métriques et les fichiers sources en réserve pour les questions.

## 2. Les cinq mécanismes à distinguer

| Question de l’étudiant | Mécanisme | Sortie |
|---|---|---|
| Où en suis-je ? | Calcul statistique | Moyenne, variation, temps de travail |
| Que dois-je revoir maintenant ? | Règles pédagogiques explicites | Priorité, motifs et action |
| Existe-t-il un signal de révision ? | Arbre de décision, classification supervisée | Classe ou signal selon le modèle utilisé |
| Quelle pourrait être ma prochaine note ? | Régression linéaire supervisée | Estimation numérique sur 20 |
| Quelles matières ont un profil proche ? | K-Means, apprentissage non supervisé | Groupes de modules et profils moyens |

Orion est l’interface conversationnelle qui donne accès aux données, aux documents et à un modèle génératif selon la demande. Les calculs statistiques et les règles fonctionnent indépendamment de Gemini.

## 3. De la saisie aux analyses

```mermaid
flowchart TD
    A[Étudiant dans Flutter] --> B[FastAPI et authentification JWT]
    B --> C[(SQLite du compte)]
    C --> D[Statistiques et historique chronologique]
    D --> E[Règles de recommandation]
    D --> F[Préparation des variables]
    F --> G[Arbre de décision]
    F --> H[Régression linéaire]
    F --> I[K-Means dynamique]
    E --> J[Conseils expliqués dans Flutter]
    G --> K[Mes analyses intelligentes]
    H --> K
    I --> K
    B --> L[Orion]
    L --> M[Calcul académique local]
    L --> N[Recherche dans les documents]
    L --> O[Gemini selon le mode et les autorisations]
```

> « Flutter collecte les notes et affiche les résultats. FastAPI identifie le compte, récupère les données dans SQLite et prépare les entrées adaptées à chaque modèle. Le téléphone reçoit les résultats au format JSON. »

**Trois étapes à connaître.** L’entraînement ajuste les paramètres à partir d’exemples. L’inférence applique ces paramètres à de nouvelles entrées. L’évaluation mesure les erreurs sur des exemples réservés lorsque le protocole le permet. Le rechargement d’un écran peut lancer une inférence sans réentraîner les modèles supervisés.

### Préparation des données

Le projet utilise Python, SQLAlchemy, pandas, NumPy et scikit-learn. Les notes sont ordonnées par date. Les séances liées à une évaluation et les séances indépendantes alimentent le temps total. Une durée associée à une note est comptée une seule fois via sa séance.

Pour l’arbre personnel et K-Means, chaque ligne représente **un module**. L’arbre personnel accepte une seule note et remplace alors la tendance manquante par zéro dans sa matrice numérique. C’est une limite du modèle, car il ne distingue plus ce cas d’une stabilité réelle. L’interface conserve la mention de tendance indisponible. K-Means demande au moins deux notes par module. Voici la ligne de Dart pour trois évaluations de 60 minutes chacune.

| Variable | Sens | Valeur Dart |
|---|---|---:|
| average_score | Moyenne des notes | 11 |
| trend | Dernière note moins l’avant-dernière | −3 |
| total_study_minutes | Minutes enregistrées dans les séances | 180 |
| assessment_count | Nombre d’évaluations | 3 |
| score_std | Écart-type de population, dispersion des notes | ≈ 2,45 |

La dispersion vaut √[(9 + 0 + 9) / 3] soit √6. Le nom, l’identifiant et le coefficient ne font pas partie de ces cinq variables. Le coefficient intervient dans la moyenne générale. La régression et l’arbre partagé utilisent d’autres entrées détaillées plus loin.

## 4. Le moteur de recommandations explicables

> « L’étudiant peut refaire le calcul lui-même. Dart a une moyenne de 11 et vient de perdre trois points. Chacun de ces deux motifs justifie une priorité forte. L’action proposée est de revoir les notions des dernières évaluations. »

| Condition | Effet |
|---|---|
| Aucune note | Indiquer le manque de données et proposer de commencer |
| Une note | Tendance indisponible. Une moyenne sous le seuil peut déjà déclencher une alerte |
| Moyenne strictement inférieure à 12/20 | Priorité forte |
| Baisse inférieure à 3 points en valeur absolue | Priorité moyenne si aucun motif plus fort |
| Perte d’au moins 3 points | Priorité forte |
| Moyenne ≥ 14 et variation positive ou nulle | Priorité faible, encouragement |
| Aucun motif actif | Aucun conseil prioritaire pour ce module |

Les motifs se cumulent et la priorité la plus élevée l’emporte. Une moyenne de 12 atteint le seuil. Une variation de 0 correspond à deux dernières notes égales. Une variation absente indique un historique insuffisant.

**Point à annoncer au professeur.** Le sujet propose 10/20 comme exemple. Le projet utilise désormais 12/20 par choix pédagogique. Les recommandations portent la mention « Résultat illustratif · Conseil fondé sur des règles pédagogiques ». La règle n’établit aucun diagnostic et ne permet pas d’identifier automatiquement le chapitre responsable d’une mauvaise note.

## 5. Arbre de décision · classifier

Un arbre pose des questions successives sur des variables. Chaque embranchement sépare les exemples. La feuille atteinte fournit une classe. Le backend cherche d’abord un modèle personnel exploitable, puis l’arbre partagé OULAD. Si aucun modèle ne peut être utilisé, le service indique son indisponibilité.

### A. Arbre partagé OULAD

OULAD signifie *Open University Learning Analytics Dataset*. Le [script d’entraînement](backend/scripts/train_oulad_first_two_tree.py) sélectionne les deux premières évaluations admissibles, convertit les notes sur 100 en notes sur 20 et construit une cible à partir du résultat final. La classe Fail est distinguée de Pass et Distinction. Les abandons ne sont pas inclus dans cette comparaison.

Le modèle partagé est un arbre de profondeur 1. Il a appris une seule séparation à partir de 12 575 exemples. Le fichier JSON embarque cette décision.

```text
Moyenne des deux premières notes ≤ 14,25 ?
├── Oui  → signal expérimental de révision
└── Non  → aucun signal précoce détecté
```

- Dart, 14 et 11 donnent 12,5. L’arbre partagé émet un signal.
- Flutter, 13 et 16 donnent 14,5. L’arbre partagé n’émet aucun signal.
- Corriger la troisième note de Dart ne modifie aucune des deux entrées de cet arbre.

> « Le seuil de 12 est une décision pédagogique sur la moyenne actuelle. Le seuil de 14,25 a été appris sur une autre population à partir des deux premières notes. Un étudiant peut donc atteindre 12 et recevoir encore un signal précoce. Ce signal invite à vérifier la situation. »

### B. Arbre personnel

L’arbre personnel utilise les cinq variables du tableau précédent. L’entraînement exige au moins trois modules éligibles et deux classes distinctes. La profondeur maximale est de 4. Les étiquettes sont construites à partir de règles provisoires. Dans le code actuel, la classe est forte sous 12 ou pour une perte d’au moins 3 points, moyenne pour une autre baisse, faible sinon.

**Limite importante.** Comme la moyenne et la tendance servent à fabriquer les étiquettes puis à entraîner l’arbre, un excellent accord avec ces règles sur les données d’entraînement ne démontre pas que le modèle prédit une difficulté future. Une archive personnelle antérieure au changement de seuil peut encore refléter les anciennes règles. Vérifier la source du modèle avant d’interpréter l’écran.

### C. Comment défendre les chiffres

Résultats enregistrés dans [l’arbre OULAD](backend/app/ml/pretrained/oulad_first_two_tree.json), sur la session 2014J tenue à l’écart avec séparation des étudiants, soit 6 821 exemples concernant 6 628 étudiants.

| Mesure | Valeur | Traduction orale |
|---|---:|---|
| Exactitude équilibrée | 64,96 % | Moyenne des taux de détection des deux classes |
| Précision de la classe échec | 37,93 % | Sur 100 alertes, environ 38 correspondent à un échec observé |
| Rappel de la classe échec | 51,19 % | Sur 100 échecs observés, environ 51 sont détectés |
| Vrais positifs / faux positifs | 707 / 1 157 | De nombreuses alertes concernent des étudiants qui ont réussi |

Le comparateur historique « moyenne des deux premières notes sous 10 » atteint 53,60 % d’exactitude équilibrée. Ce résultat ne compare pas l’arbre à la nouvelle règle de 12. Ces mesures concernent OULAD. Aucune précision équivalente n’a été établie sur les étudiants de l’ENIAD.

## 6. Régression linéaire · estimer une note

> « Pour prédire une valeur numérique, nous utilisons une régression linéaire. Elle combine le numéro de la prochaine évaluation, la dernière note et la moyenne des notes déjà connues. »

Pour apprendre à prédire la troisième note de Dart, on utilise le rang 3, la dernière note 11 et la moyenne antérieure 12,5. La note 8 est la cible. L’inclure dans la moyenne d’entrée créerait une fuite de données.

**Modèle partagé OULAD.** Les coefficients ci-dessous sont arrondis pour la présentation. Ils proviennent du [fichier de régression](backend/app/ml/pretrained/oulad_next_grade.json).

```text
Estimation = 6,13909 − 0,04725 × rang
                     + 0,12504 × dernière note
                     + 0,47942 × moyenne antérieure

Dart après 14, 11, 8
Estimation = 6,13909 − 0,04725 × 4 + 0,12504 × 8 + 0,47942 × 11
           ≈ 12,22 / 20
```

La sortie est bornée entre 0 et 20. Le service exige au moins deux notes pour afficher une estimation. Un modèle personnel valide passe avant le modèle partagé. La valeur affichée peut donc différer de cet exemple.

**Évaluation enregistrée.** Le modèle partagé a été entraîné sur 78 105 exemples. Le test porte sur 19 668 exemples de 3 338 étudiants réservés. La MAE, moyenne des écarts absolus entre notes estimées et observées, vaut 2,55 points contre 2,98 pour la référence enregistrée. Le gain moyen est d’environ 0,43 point. Une MAE de 2,55 ne garantit aucune marge fixe autour d’une prédiction individuelle.

**Modèle personnel.** Il faut au moins quatre transitions entre évaluations, plusieurs dates cibles et une séparation temporelle réalisable. Le code réserve les dates les plus récentes, environ 20 %, à la validation. Il mesure la MAE et la RMSE, qui pénalise davantage les grandes erreurs, puis réajuste le modèle final sur les exemples disponibles. Avec les seules notes Dart et Flutter du sujet, on dispose de trois transitions. C’est insuffisant pour entraîner ce modèle personnel.

## 7. K-Means · regrouper les modules

> « K-Means cherche des ressemblances entre les matières d’un même étudiant. Il ne compare pas l’étudiant à ses camarades. Deux modules peuvent avoir la même moyenne et appartenir à des groupes différents à cause de leur tendance ou de la dispersion de leurs notes. »

1. Garder les modules ayant au moins deux évaluations. Il en faut au moins trois, avec au moins deux profils distincts.
2. Standardiser les cinq variables avec StandardScaler. Pour une variable de dispersion non nulle, on soustrait la moyenne puis on divise par l’écart-type. Ainsi, des centaines de minutes ne dominent pas mécaniquement des notes sur 20.
3. Choisir le nombre de groupes. Avec la valeur demandée par défaut de 3, le code prend le minimum entre 3, le nombre de profils distincts et max(2, partie entière du nombre de modules divisé par 2).
4. Affecter chaque module au centre le plus proche, recalculer les centres, puis répéter jusqu’à stabilisation ou arrêt de l’algorithme. Le code utilise dix initialisations et une graine de 42.
5. Interpréter les centres dans les unités d’origine. Le profil tient compte des résultats et de l’effort enregistré. Un numéro de groupe n’est pas un classement.

**Démonstration.** Avec Dart et Flutter seuls, le message de données insuffisantes est attendu. Après la démonstration des moyennes, ajouter Python avec 9 et 8. Trois modules éligibles et des profils distincts permettent de calculer deux groupes. Observer les affectations réelles sans promettre quels modules seront ensemble.

**Actualisation.** Les groupes sont recalculés sur les données actuelles lors de la consultation. Les anciens centroïdes sauvegardés ne servent pas à affecter les modules actuels. L’inertie mesure la somme des distances au carré aux centres. Le score de silhouette, lorsqu’il est calculable, varie de −1 à 1. Une valeur proche de 1 indique des groupes mieux séparés. Avec trois modules, rester prudent sur la stabilité du résultat.

## 8. Orion, Gemini et le RAG

Orion est le nom de l’assistant. Gemini est le modèle génératif externe configurable. Le RAG (*Retrieval-Augmented Generation*) consiste à rechercher des passages pertinents puis à les fournir au modèle pour l’aider à répondre. Importer un document ne réentraîne pas Gemini.

### Quelle source répond à quelle question ?

| Mode | Exemple à poser | Traitement |
|---|---|---|
| AUTO | « Quelle est ma moyenne ? » | Le routeur détermine le mode adapté |
| STUDENT | « Quelles sont mes dernières notes ? » | Calcul et lecture des données du compte côté FastAPI |
| GENERAL | « Explique la différence entre une classe et un objet. » | Question générale adressée à Gemini |
| DOCUMENT | « Que dit le chapitre 2 du fichier ? » | Recherche dans les pièces jointes de la conversation et génération si autorisée |
| HYBRID | « À partir de mes résultats et de ce cours, que dois-je réviser ? » | Résultats du compte et passages documentaires réunis localement |

Dans ce tableau, « localement » signifie **sur le serveur FastAPI**. Le téléphone doit pouvoir le joindre. Le mode hors ligne de Flutter relit certaines réponses déjà stockées. Il ne fait pas fonctionner Gemini sur le téléphone.

### Comment retrouver les passages

1. L’utilisateur importe un PDF textuel, TXT, CSV, DOCX, XLSX ou PPTX. Un PDF scanné sans texte exploitable peut nécessiter une reconnaissance de caractères en amont.
2. Le serveur extrait le texte et le découpe en passages d’au plus 180 mots, avec un pas de 145 mots. Le chevauchement de 35 mots limite les pertes de contexte aux frontières.
3. HashingVectorizer représente les fragments de caractères de longueur 3 à 5 dans un espace de 131 072 dimensions. La recherche est lexicale. Des mots proches par le sens mais très différents à l’écrit peuvent rester difficiles à rapprocher.
4. Après normalisation, le produit scalaire correspond à une similarité cosinus. La recherche combine couverture des termes et proximité vectorielle. Elle vérifie aussi le chapitre demandé. Une recherche ciblée retient jusqu’à quatre passages. Une synthèse globale peut en répartir jusqu’à douze.
5. Pour les questions documentaires autorisées, le backend peut envoyer les extraits à Gemini si `CHAT_ALLOW_REMOTE_DOCUMENTS=1`. Sinon, il restitue les passages localement. En mode hybride, les calculs personnels restent locaux.
6. Le serveur vérifie que les références renvoyées correspondent à des passages disponibles. Sans citation valide, il peut écarter la génération et présenter les extraits avec un avertissement. Une citation valide ne garantit pas que chaque affirmation est fidèle à sa source.

**Exemple de démonstration reproductible.** Importer un petit fichier TXT fictif contenant « Chapitre 2. En Dart, une Future représente un résultat qui sera disponible ultérieurement. » Demander « Que représente une Future selon le chapitre 2 ? », puis « Que dit le chapitre 8 sur les réseaux ? ». Vérifier que la première réponse s’appuie sur le passage et que la seconde signale le manque de preuve. Ne pas afficher la clé API ni importer de données personnelles pour la soutenance.

**Si Gemini est indisponible.** Montrer une question STUDENT et la recherche locale avec envoi documentaire désactivé. Une question générale dépend du fournisseur, du réseau et du quota. La clé reste côté serveur. Éviter de saisir des informations privées dans une question générale.

## 9. Démonstration chronométrée

Préparer un compte fictif avec les deux modules de coefficient 2,5. Utiliser des dates distinctes dans chaque module, avec 60 minutes par évaluation. Sélectionner une période englobant les cinq notes.

| Étape | Manipulation | Résultat à commenter |
|---|---|---|
| 0:00 | Afficher Dart 14, 11, 8 et Flutter 13, 16 | Moyennes 11 et 14,5. Variations −3 et +3. Temps total 300 minutes |
| 0:25 | Ouvrir le Dashboard | (11 × 2,5 + 14,5 × 2,5) / 5 = 12,75. Les deux matières ont le même poids |
| 0:45 | Ouvrir les recommandations | Dart en priorité forte et Flutter en priorité faible. Lire les motifs |
| 1:05 | Remplacer 8 par 11 | Dart passe à 12, variation 0. Moyenne générale 13,25. Filtrer sur Dart pour voir l’absence de conseil prioritaire |
| 1:25 | Remplacer 11 par 17 sur la dernière évaluation | Dart passe à 14, variation +6. Moyenne générale 14,25. Priorité faible. Toujours 300 minutes |
| 1:45 | Filtrer Dart sur les deux premières dates | 12,5 de moyenne et −3 de variation. La priorité forte revient à cause de la baisse |
| 2:05 | Ouvrir Mes analyses intelligentes | Si les modèles partagés sont actifs, le signal initial de Dart reste identique et son estimation passe d’environ 12,22 à 14,79 |
| 2:30 | Montrer K-Means avec un troisième module préparé sur un autre compte ou ajouté à la fin | Présenter les groupes et expliquer pourquoi les moyennes globales changent après cet ajout |
| 2:50 | Interroger Orion sur les résultats du compte actif | Comparer sa réponse aux valeurs visibles sur ce même compte |

**Attention à la coïncidence numérique.** Après correction, 14,25 est la moyenne générale des deux matières. Le seuil de l’arbre partagé vaut aussi 14,25. Ces valeurs ont des origines indépendantes.

## 10. Questions probables du jury

**Pourquoi utiliser du Machine Learning si les règles suffisent ?**  
Les règles répondent au besoin obligatoire de justification. La régression estime une valeur future, l’arbre partagé fournit un signal précoce et K-Means détecte des profils proches. Chaque méthode répond à une question distincte.

**Pourquoi une moyenne générale de 12,75 et pas 12,4 ?**  
12,4 est la moyenne brute des cinq notes. Le Dashboard pondère les moyennes des modules par leurs coefficients. Les modules ont le même coefficient malgré des nombres de notes différents.

**Pourquoi une priorité forte avec une moyenne supérieure à 12 ?**  
Après 14 puis 11, la moyenne est de 12,5 mais la variation est de −3. La règle de baisse reste active.

**Quel est le vrai modèle utilisé sur mon écran ?**  
Vérifier les champs model_name, data_source et label_source selon la réponse. Le backend privilégie les modèles personnels utilisables. Les deux JSON OULAD fournissent des solutions de repli indépendantes. La présence d’un fichier ne suffit pas à prouver qu’il a servi pour une requête précise.

**Pourquoi le modèle peut-il se tromper ?**  
Il ignore notamment la difficulté du prochain examen, la qualité des révisions et le contenu exact des chapitres. OULAD provient d’un contexte différent de l’ENIAD. Une validation locale sur des exemples représentatifs serait nécessaire pour mesurer le transfert.

**Un grand temps de travail augmente-t-il automatiquement la note prédite ?**  
Non. La régression actuelle utilise trois variables liées aux notes. Le temps intervient dans les profils et l’arbre personnel. Une association entre temps et résultat ne prouve pas une causalité.

**Le RAG empêche-t-il toutes les hallucinations ?**  
Il réduit le risque en apportant des preuves et des références contrôlables. Il faut encore vérifier si le passage justifie effectivement la réponse.

**Comment améliorer le système ?**  
Évaluer les modèles sur une cohorte locale autorisée, comparer les résultats à une référence simple, étudier les fausses alertes et étiqueter les exercices par notion. Ce sont des pistes futures.

## 11. Repères techniques pour ouvrir le code devant le jury

| Élément | Point d’entrée | Fichier |
|---|---|---|
| Calculs | GET /dashboard/ | [Calculs académiques](backend/app/services/calculation_service.py) |
| Conseils | GET /recommendations/ | [Règles et justifications](backend/app/services/recommendation_service.py) |
| Variables et chronologie | Préparation des tableaux | [Prétraitement](backend/app/ml/preprocessing/data_preprocessor.py) |
| Statut et orchestration | GET /ai/status et GET /ai/insights | [Routes IA](backend/app/api/ai.py) et [service de prédiction](backend/app/ml/prediction/ml_service.py) |
| Arbre | GET /ai/decision-tree | [Arbre personnel](backend/app/ml/training/decision_tree.py) et [arbre partagé](backend/app/ml/prediction/shared_tree.py) |
| Régression | GET /ai/predict/{module_id} | [Entraînement](backend/app/ml/training/linear_regression.py) et [modèle partagé](backend/app/ml/prediction/shared_regression.py) |
| Groupes | GET /ai/clusters | [K-Means](backend/app/ml/training/kmeans.py) |
| Entraînement explicite | POST /ai/train | [Routes FastAPI](backend/app/api/ai.py). Cette opération peut écrire des modèles personnels. Elle est inutile pour la démonstration proposée |
| Interface | Mes analyses intelligentes et Recommandations | [Analyses](frontend/ai_learning_dashboard/lib/screens/ai_insights_screen.dart) et [conseils](frontend/ai_learning_dashboard/lib/screens/recommendations_screen.dart) |
| Orion | POST /chat/conversations/{key}/messages | [Routage](backend/app/api/chat.py), [calcul local](backend/app/services/chat_academic.py), [recherche](backend/app/services/chat_documents.py), [Gemini](backend/app/services/chat_provider.py) |
| Tests à montrer | Cas pédagogiques, ML et recherche | [Scénario ENIAD](backend/tests/test_assessments.py), [IA](backend/tests/test_ai.py), [groupes](backend/tests/test_kmeans_current.py), [corpus RAG](backend/tests/test_chat_rag_corpus.py) |

Les métriques de ce guide proviennent des fichiers enregistrés dans le dépôt. Les estimations de démonstration sont des calculs à partir des coefficients partagés. Les tests logiciels vérifient le comportement du programme. Ils ne donnent pas un taux de réussite pédagogique.

## 12. Conclusion à prononcer

> « La valeur du projet se voit quand l’étudiant corrige une note. La moyenne et les conseils évoluent immédiatement à la lecture suivante. L’arbre partagé conserve son signal initial, car il observe les deux premières évaluations. La régression produit une nouvelle estimation et K-Means recalcule les profils disponibles. Ces différences sont explicables. L’étudiant peut donc distinguer ses résultats réels, les conseils pédagogiques et les estimations incertaines, puis décider lui-même de son travail. »
