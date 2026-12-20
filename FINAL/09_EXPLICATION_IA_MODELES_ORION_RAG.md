# Comment fonctionne l’IA dans AI Learning Dashboard ?

Imagine que tu viens d’obtenir **8/20 en Dart** après deux quiz à 14 et 11. Tu ouvres l’application avec trois questions en tête.

| Ta question | Qui apporte la réponse ? | Sur quoi repose la réponse ? |
|---|---|---|
| Pourquoi dois-je réviser Dart en priorité ? | Le moteur de recommandations | Des règles appliquées à tes notes |
| Quelle pourrait être ma prochaine note ? | Un modèle de régression | Des relations apprises sur des historiques de notes |
| Où mon cours explique-t-il les boucles ? | Orion et la recherche documentaire | Des passages du cours que tu as importé |

Flutter affiche les résultats. Le serveur FastAPI récupère les données de l’étudiant connecté, effectue les calculs et choisit les services à appeler. **Gemini intervient seulement pour certaines réponses d’Orion.**

## 1. Comment l’application décide-t-elle quoi réviser ?

Le serveur classe les évaluations par date. Pour chaque module, il calcule la moyenne des notes et la tendance, c’est-à-dire la dernière note moins l’avant-dernière. La tendance décrit donc le changement le plus récent.

### Exemple du sujet ENIAD

| Module | Notes dans l’ordre | Moyenne | Tendance | Conseil |
|---|---|---|---|---|
| Dart | 14 → 11 → 8 | 33 ÷ 3 = 11/20 | 8 − 11 = −3 | Révision prioritaire pour deux raisons, la moyenne et la baisse |
| Flutter | 13 → 16 | 29 ÷ 2 = 14,5/20 | 16 − 13 = +3 | Maintenir le rythme |

À coefficients égaux, la moyenne générale vaut **12,75/20**. L’étudiant atteint son objectif global tout en ayant besoin de retravailler Dart. C’est l’intérêt du calcul par module.

### Les règles de priorité

| Situation | Décision |
|---|---|
| Aucune note | Information sur les données manquantes, aucune alerte de difficulté |
| Une seule note | Moyenne disponible et tendance indisponible. Le seuil de moyenne s’applique déjà. |
| Moyenne strictement inférieure à 12/20 | Priorité haute |
| Baisse de 3 points ou plus | Priorité haute, quelle que soit la moyenne |
| Baisse de moins de 3 points | Priorité moyenne, sauf si une règle impose une priorité haute |
| Moyenne d’au moins 14/20 et tendance stable ou positive | Priorité faible, encouragement |
| Aucune règle applicable | Aucun conseil pour ce module |

Le moteur conserve les motifs applicables et retient la priorité la plus élevée. Par exemple, avec **17 puis 15**, la moyenne atteint 16 et la baisse de 2 points justifie une révision de priorité moyenne.

Le sujet initial fixait le seuil à **10/20**. La version personnalisée utilise **12/20**. Pour Dart, la baisse de 3 points suffisait déjà à déclencher une priorité haute. Avec le nouveau seuil, la moyenne de 11 fournit une deuxième justification.

**Démonstration à faire devant le jury.** Corrige le 8 en 11. Les notes deviennent 14, 11 et 11. La moyenne passe à 12 et la tendance à zéro. Les deux motifs disparaissent. Le moteur peut expliquer ce changement sans entraîner de modèle ni interroger Gemini.

## 2. Comment fonctionnent les trois modèles de Machine Learning ?

L’**entraînement** consiste à apprendre une relation à partir d’exemples. L’**inférence** consiste à appliquer cette relation à de nouvelles données. Pour l’arbre et la régression, le serveur cherche d’abord un modèle personnel utilisable. À défaut, il peut charger un modèle partagé déjà entraîné sur OULAD, un jeu de données éducatives de l’Open University. Si aucun modèle utilisable n’est disponible, l’analyse correspondante reste indisponible.

### A. Arbre de décision — détecter un signal de risque

Un arbre classe un exemple en posant une succession de questions. Chaque réponse dirige l’exemple vers une branche, jusqu’à une décision finale. Dans ce projet, il existe deux versions dont les objectifs diffèrent.

**L’arbre partagé OULAD** a appris à distinguer les parcours ayant abouti à un échec de ceux ayant abouti à une réussite ou à une distinction. Il utilise une seule question. La moyenne des **deux premières notes** est-elle inférieure ou égale à **14,25/20** ?

Pour Dart, cette moyenne vaut (14 + 11) ÷ 2 = **12,5**. Le modèle émet un signal de risque. Corriger la troisième note modifie les recommandations, mais laisse ce signal inchangé puisque les deux premières notes restent identiques.

**Pourquoi 14,25 alors que le seuil de réussite est 12 ?** Le premier nombre est une séparation statistique apprise sur OULAD. Le second est un objectif pédagogique choisi pour l’application. Un étudiant peut atteindre son objectif et recevoir un signal de vigilance. Ce signal ne permet pas de conclure qu’il échouera.

**L’arbre personnel** apprend à reproduire les niveaux de priorité attribués par des règles. Il utilise cinq caractéristiques par module.

| Caractéristique | Ce qu’elle décrit |
|---|---|
| Moyenne | Le niveau observé |
| Tendance | Le changement entre les deux dernières notes |
| Temps d’étude total | Le temps de travail enregistré |
| Nombre d’évaluations | La quantité de résultats disponibles |
| Écart-type des notes | La dispersion des résultats autour de la moyenne |

Il faut au moins trois modules évalués et deux classes de priorité différentes pour l’entraîner. Comme les catégories d’entraînement proviennent des règles, un bon accord avec elles indique que le modèle les reproduit bien. Pour mesurer sa capacité à prévoir un échec réel, il faudrait le confronter à des résultats finaux indépendants.

### B. Régression linéaire — estimer la prochaine note

La régression prédit une valeur numérique. À l’entraînement, on présente au modèle un historique et la note qui a réellement suivi. Il ajuste les coefficients de sa formule pour réduire les erreurs de prédiction.

Avec les notes 14, 11 et 8, le modèle partagé dispose de trois entrées pour estimer la quatrième note.

| Entrée | Valeur |
|---|---|
| Rang de la prochaine évaluation | 4 |
| Dernière note connue | 8 |
| Moyenne de toutes les notes déjà obtenues | 11 |

En arrondissant les coefficients du modèle partagé, on obtient le calcul suivant.

```text
Note estimée ≈ 6,1391 − 0,04725 × 4 + 0,12504 × 8 + 0,47942 × 11
             ≈ 12,22/20
```

Le modèle partagé demande au moins deux notes. Le résultat est limité à l’intervalle de 0 à 20. Sur le jeu de test OULAD, son erreur absolue moyenne est d’environ **2,55 points**. C’est la moyenne des écarts observés sur de nombreux exemples. Une prédiction individuelle peut s’écarter davantage de la note réelle.

Le modèle personnel utilise les transitions de l’historique de l’étudiant. Une transition correspond à un historique connu suivi d’une nouvelle note. Il faut au moins quatre transitions pour l’entraînement personnel. Les observations les plus récentes servent à évaluer le modèle sur des données postérieures.

### C. K-Means — regrouper les modules qui se ressemblent

K-Means est un algorithme **non supervisé**. Il cherche des groupes sans recevoir de catégories prédéfinies. Ici, chaque point représente un module de l’étudiant.

1. Le serveur sélectionne les modules ayant au moins deux notes.
2. Il calcule les cinq caractéristiques présentées pour l’arbre personnel.
3. Il les standardise pour que les minutes d’étude, souvent exprimées en centaines, ne dominent pas les notes sur 20.
4. K-Means affecte chaque module au centre le plus proche, puis recalcule les centres à partir des modules de chaque groupe. Il répète ces étapes jusqu’à stabilisation ou jusqu’à la limite d’itérations.
5. L’application décrit les groupes obtenus à partir de leurs caractéristiques.

Par exemple, deux modules avec des moyennes proches, des notes régulières et des temps d’étude comparables peuvent se retrouver ensemble. Cette proximité ne prouve pas que le temps d’étude explique les notes.

**Avec seulement Dart et Flutter, aucun regroupement n’est disponible.** Il faut au moins trois modules admissibles et deux profils distincts. Le serveur recalcule les groupes à partir des données actuelles lors de la consultation.

## 3. Comment Orion choisit-il sa réponse ?

**Orion est l’assistant conversationnel de l’application.** Quand Flutter envoie une question, FastAPI identifie le type de demande. En mode automatique, le serveur choisit le traitement selon la question et le contexte.

| Question de l’étudiant | Traitement | Rôle de Gemini |
|---|---|---|
| « Pourquoi Dart est-il prioritaire ? » | Le serveur consulte les recommandations de l’étudiant connecté. | Aucun |
| « Quelle est ma prochaine note estimée ? » | Le serveur consulte les analyses ML disponibles. | Aucun |
| « Explique-moi une boucle en Dart. » | Le serveur peut transmettre la question générale au modèle de langage. | Rédiger une explication |
| « Que dit mon PDF sur les boucles ? » | Le serveur recherche les passages pertinents du document. | Synthèse possible si l’envoi distant des extraits est autorisé |
| « D’après mes résultats, que revoir dans ce cours ? » | Le mode hybride combine les indicateurs personnels et les passages retrouvés sur le serveur. | Aucun |

Dans ce contexte, **local** signifie que le traitement reste sur le serveur FastAPI de l’application. Le téléphone doit pouvoir joindre ce serveur pour poser une nouvelle question à Orion.

### Gemini — générer une réponse en langage naturel

Gemini est un modèle de langage externe. Pour une question générale, le serveur prépare une demande contenant les consignes et la question, appelle le fournisseur configuré, puis renvoie la réponse à Flutter. Pour une question sur les notes personnelles, Orion s’appuie directement sur les services de calcul du projet. Les résultats scolaires de ce parcours restent sur le serveur.

### RAG — retrouver les passages utiles avant de répondre

RAG signifie *Retrieval-Augmented Generation*, ou **génération augmentée par la recherche documentaire**. Prenons un PDF de cours et la question « Quelle différence entre une boucle for et une boucle while selon mon cours ? ».

1. **Extraction.** Le serveur extrait le texte du document importé. Un PDF scanné sans texte exploitable peut limiter la recherche.
2. **Découpage.** Il crée des passages de 180 mots au maximum et avance de 145 mots. Deux passages complets partagent donc 35 mots, ce qui aide à conserver une explication située à la frontière.
3. **Représentation numérique.** Le composant `HashingVectorizer` transforme la question et les passages en vecteurs à partir de fragments de 3 à 5 caractères. Cette méthode s’appuie sur les ressemblances de texte. Elle peut manquer une reformulation qui emploie des synonymes très différents.
4. **Recherche.** Le serveur classe les passages selon leur proximité avec la question, notamment grâce à la similarité cosinus. Il tient aussi compte des termes recherchés et des éventuelles références à un chapitre.
5. **Réponse.** Par défaut, Orion restitue les extraits retrouvés. Si l’option `CHAT_ALLOW_REMOTE_DOCUMENTS=1` est activée et que la demande autorise un traitement distant, Gemini peut rédiger une synthèse à partir des extraits sélectionnés.
6. **Vérification des sources.** Le serveur contrôle les références aux passages fournis. Si les passages manquent, Orion le signale. Une référence valide aide à vérifier la réponse dans le cours, sans garantir que chaque phrase générée est exacte.

L’import d’un nouveau cours enrichit les documents consultables sans réentraîner Gemini. La recherche fonctionne sur le serveur même lorsque la génération distante est désactivée.

## 4. Où retrouver ces traitements dans le code ?

| Fichier | Ce qu’il faut savoir expliquer |
|---|---|
| [calculation_service.py](../backend/app/services/calculation_service.py) | Calcul des indicateurs pédagogiques |
| [recommendation_service.py](../backend/app/services/recommendation_service.py) | Attribution des priorités et construction des justifications |
| [data_preprocessor.py](../backend/app/ml/preprocessing/data_preprocessor.py) | Transformation des notes et séances en données pour les modèles |
| [ml_service.py](../backend/app/ml/prediction/ml_service.py) | Sélection des modèles, prédictions et regroupement |
| [Modèles partagés](../backend/app/ml/pretrained/) | Seuil appris par l’arbre et coefficients de régression |
| [chat.py](../backend/app/api/chat.py) | Coordination des traitements et contrôle des appels externes |
| [chat_intent.py](../backend/app/services/chat_intent.py) | Identification de la demande |
| [chat_academic.py](../backend/app/services/chat_academic.py) | Réponses sur les résultats de l’étudiant |
| [chat_documents.py](../backend/app/services/chat_documents.py) | Extraction, découpage et recherche de passages |
| [chat_provider.py](../backend/app/services/chat_provider.py) | Communication avec le fournisseur de génération |

## 5. Résumé à présenter au jury en une minute

> Si j’obtiens 14, 11 puis 8 en Dart, l’application me recommande de réviser pour deux raisons. Ma moyenne est de 11, sous mon objectif de 12, et ma dernière note a baissé de trois points. Je peux donc expliquer immédiatement le conseil.
>
> Trois modèles complètent cette analyse. L’arbre partagé repère un signal de risque à partir des deux premières notes. La régression estime la prochaine note. K-Means regroupe les modules qui présentent des profils similaires, dès que j’ai assez de données.
>
> Je peux ensuite interroger Orion. Pour mes résultats, il consulte les calculs du serveur. Pour une question générale, il peut utiliser Gemini. Si je lui fournis un cours, il recherche les passages pertinents et peut les faire résumer lorsque l’envoi est autorisé. Je peux ainsi retrouver la source et décider quoi réviser.
