# 08 · Consigne pour ChatGPT — Problématique et solution

Crée une seule diapositive d’introduction en français pour la soutenance du mini-projet 10 de développement mobile multiplateforme à l’ENIAD Berkane. Le projet s’appelle **AI Learning Dashboard**. Cette diapositive précède la présentation de l’architecture et du parcours utilisateur.

Produis une diapositive PowerPoint modifiable au format 16:9 si possible. Sinon, fournis un visuel SVG autonome de 1920 × 1080. Place le commentaire oral dans les notes du présentateur ou à part.

## 1. Question centrale à afficher

**Comment savoir quelle matière réviser en priorité quand on suit plusieurs modules ?**

En dessous, ouvre la discussion avec cet exemple visuel.

> Deux étudiants ont la même moyenne en Dart. Ont-ils besoin du même conseil ?

| Résultats par ordre chronologique | Moyenne | Variation des deux dernières notes |
|---|---|---|
| 16 → 14 → 12 | 14/20 | ↓ 2 points |
| 12 → 14 → 16 | 14/20 | ↑ 2 points |

Représente les deux séries par deux petites courbes sur la même échelle. Affiche les trois notes sur chaque courbe et mets en évidence la moyenne commune de 14/20.

## 2. Problématique

**La moyenne seule masque l’évolution.**

Un étudiant qui suit plusieurs matières doit rapprocher ses notes, leurs dates et son temps de travail. Même avec une bonne moyenne, une baisse récente peut passer inaperçue. Il lui manque alors une information essentielle pour organiser sa prochaine séance de révision.

## 3. Solution proposée

**AI Learning Dashboard transforme les résultats en conseils de révision expliqués.**

Présente trois actions sous forme de blocs courts.

- **Centraliser** — Regrouper les notes, les dates et les durées par matière.
- **Visualiser** — Suivre les moyennes, les tendances et le temps de travail.
- **Prioriser** — Indiquer quelle matière revoir et expliquer le conseil à partir des résultats.

Sous chaque courbe, affiche le conseil correspondant aux règles actuelles de l’application.

| Série en baisse | Série en progression |
|---|---|
| **Priorité moyenne** · Revoir les dernières notions après une baisse de 2 points. | **Priorité faible** · Poursuivre les efforts après une hausse de 2 points. |

Ajoute la mention discrète « Résultat illustratif · Conseils fondés sur des règles pédagogiques ».

## 4. Mise en page et exactitude

Place la question centrale en haut, les deux courbes au milieu et les trois actions en bas. Garde les paragraphes explicatifs pour l’oral. Utilise un fond blanc cassé, des titres bleu nuit #10243E, des accents bleus #2563EB, une flèche descendante orange foncé et une flèche ascendante vert pétrole #087F73. Conserve les signes et les libellés pour que le sens reste clair sans couleur.

Les deux séries sont fictives. La tendance compare les deux dernières notes. Le seuil personnalisé de 12/20 s’applique à la moyenne du module. Ici, les deux moyennes le dépassent. C’est la variation qui explique la différence de conseil. Ne présente pas ces conseils comme des prédictions de Gemini ou comme un diagnostic.

Pied de page discret « ENIAD Berkane · AI Learning Dashboard ».

## 5. Commentaire oral proposé · 30 secondes

« Imaginez deux étudiants qui ont tous les deux 14 de moyenne en Dart. Le premier vient de passer de 14 à 12, tandis que le second progresse de 14 à 16. Si on regarde uniquement la moyenne, cette différence disparaît. Comment savoir alors quelle matière réviser en priorité ? Notre application rassemble les notes et le temps de travail, montre les évolutions et explique pourquoi une révision est conseillée. »

**Transition vers l’architecture** — « Voyons maintenant comment Flutter et FastAPI transforment une note saisie sur le téléphone en un conseil personnalisé. »
