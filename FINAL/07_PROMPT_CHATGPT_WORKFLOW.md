# 07 · Consigne pour ChatGPT — Workflow de l’application

Génère une seule diapositive de soutenance en français, au format paysage 16:9, pour **AI Learning Dashboard**, mini-projet 10 de développement mobile multiplateforme à l’ENIAD Berkane. Illustre le parcours réel d’un étudiant et l’effet d’une correction de note. La diapositive doit être compréhensible sans accès au code ni à une autre conversation.

## Livrable attendu

Produis directement une diapositive PowerPoint modifiable si ton environnement le permet. Sinon, fournis un visuel SVG autonome en 1920 × 1080. Ajoute un commentaire oral de 30 secondes dans les notes du présentateur ou séparément. N’affiche ni code, ni routes HTTP, ni diagramme de serveurs.

## Message de la diapositive

**Titre** — De la saisie des notes à la révision ciblée  
**Sous-titre** — Une correction de note actualise les indicateurs et les conseils

Organise le visuel en deux parties. En haut, montrer le parcours avec cinq étapes numérotées. En bas, montrer les résultats avant et après la correction avec deux cartes de même taille.

### Partie haute · Parcours étudiant

Dessine cinq étapes reliées de gauche à droite. Chaque étape comporte une icône simple, un titre et une ligne courte. Utilise ces textes.

| Étape | Titre | Ligne courte |
|---|---|---|
| 1 | Se connecter | Accéder à son espace |
| 2 | Créer ses modules | Dart et Flutter |
| 3 | Saisir ses résultats | Note sur 20, date et durée |
| 4 | Consulter le bilan | Moyennes, évolution et temps |
| 5 | Choisir une révision | Filtrer et lire le conseil |

Ajoute une flèche de retour de l’étape 5 vers l’étape 3, sous le parcours, portant le texte **« Corriger une note, puis consulter le bilan actualisé »**. Cette boucle représente une action possible de l’étudiant. L’application ne modifie jamais une note de sa propre initiative.

### Partie basse · Exemple chiffré

Au-dessus des deux cartes, inscris « Deux modules de même coefficient · Flutter reste à 13 et 16 ».

| Indicateur | Carte gauche · Avant correction | Carte droite · Après correction |
|---|---|---|
| Notes de Dart | 14 · 11 · **8** | 14 · 11 · **17** |
| Moyenne de Dart | 11/20 | 14/20 |
| Évolution de Dart | ↓ 3 points | ↑ 6 points |
| Moyenne générale | **12,75/20** | **14,25/20** |
| Conseil pour Dart | Priorité forte · Révision ciblée | Priorité faible · Poursuivre les efforts |

Entre les deux cartes, place une flèche « 8 → 17 ». Fais ressortir les moyennes générales en grands chiffres. Sous les cartes, affiche une seule ligne commune **« Temps inchangé · 5 évaluations × 60 minutes = 300 minutes »**.

Précise discrètement sous le conseil « Résultat illustratif · Règles pédagogiques ». Si la place manque, conserve les chiffres et reporte les calculs détaillés dans les notes du présentateur.

## Calculs à respecter

- Chaque module a un coefficient de 2,5. Flutter conserve une moyenne de 14,5. La moyenne générale pondère les moyennes des deux modules, même si Dart compte une note de plus.
- Avant correction, Dart obtient (14 + 11 + 8) / 3 = 11. Sa dernière variation vaut 8 − 11 = −3. La moyenne générale vaut (11 + 14,5) / 2 = 12,75.
- Après correction, Dart obtient (14 + 11 + 17) / 3 = 14. Sa dernière variation vaut 17 − 11 = +6. La moyenne générale vaut (14 + 14,5) / 2 = 14,25.
- Le seuil pédagogique personnalisé est de 12/20. La baisse de trois points justifie aussi une priorité forte. Les conseils présentés ici proviennent des règles explicables.
- Le remplacement de 8 par 17 corrige une erreur de saisie. Il ne démontre pas que les révisions ou l’IA ont amélioré les résultats de l’étudiant.

## Direction visuelle

Fond blanc cassé, titres bleu nuit #10243E, étapes bleues #2563EB, carte avant avec accent orange foncé et carte après avec accent vert pétrole #087F73. Utilise les mots et les flèches pour que les variations restent compréhensibles sans couleur. Police sans sérif, titre de 34 à 38 points et texte de 18 points minimum. Pied de page discret « ENIAD Berkane · AI Learning Dashboard · 02 / 02 ».

## Proposition de commentaire oral

« L’étudiant saisit ses notes puis consulte les conseils. En Dart, la moyenne de 11 et la baisse de trois points déclenchent une priorité forte. Il remarque ensuite une erreur de saisie et remplace 8 par 17. La moyenne générale passe de 12,75 à 14,25 et le conseil devient un encouragement. Les cinq séances totalisent toujours 300 minutes puisque seule la note a changé. »
