# AI Learning Dashboard — contrôle avant refonte

Le fichier source contient neuf diapositives, neuf notes de présentation et 31 occurrences d’images, pictogrammes compris. Le script du skill a conservé les textes et les notes dans [le relevé complet](original/extracted-slides.json). Le diagnostic ci-dessous repose sur les éléments extraits du PowerPoint. Les pistes pour les diapositives 2 à 9 restent à valider.

| N° et sujet | Images | Difficulté de lecture | Traitement proposé pour accompagner le pitch |
|---|---:|---|---|
| 1 · AI Learning Dashboard | 1 | Le titre, les trois auteurs, l’encadrant et les mentions universitaires se disputent l’attention. | Isoler le titre et mettre en relief la capture originale. Regrouper les crédits sous le titre. |
| 2 · Quelle matière réviser en priorité ? | 3 | Les deux moyennes identiques et les conseils opposés se perdent parmi les objectifs du projet. | Montrer les deux 14/20, puis les variations de −2 et +2, puis leurs conseils. Garder les objectifs pour la fin des 30 secondes. |
| 3 · L’application | 6 | Cinq explications renvoient à une seule capture verticale. Le public doit retrouver chaque indicateur. | Conserver la capture entière, puis éclairer successivement moyenne, modules, durée, évolution et accès IA. |
| 4 · Architecture | 2 | Les dix composants rendent le sens des échanges difficile à suivre. | Aligner Flutter et FastAPI sur deux colonnes. Animer la requête et le retour JSON au centre. Conserver JWT, Pydantic, les services, les deux bases et le détail des couches. |
| 5 · Exemple de flux | 6 | Les six étapes ont des rôles différents et le retour vers Flutter peut se confondre avec l’aller. | Faire avancer un repère de la validation du formulaire au POST, à la validation serveur, à l’écriture, au retour 201 et au rafraîchissement. |
| 6 · L’intelligence artificielle | 4 | La juxtaposition des modèles et des usages d’Orion peut laisser croire que Gemini calcule les notes. | Distinguer les trois modèles scikit-learn et les trois parcours d’Orion. Garder la condition d’autorisation des extraits. |
| 7 · Notre valeur ajoutée | 6 | Six pictogrammes de même poids compliquent la lecture à distance. | Disposer les six fonctions en grille et garder la limite du cache hors ligne visible dès l’apparition de la carte. |
| 8 · Perspectives d’évolution | 0 | Cinq étapes et une grille tarifaire concurrente rendent cette page particulièrement dense. | Révéler la feuille de route dans l’ordre. Au cinquième jalon, afficher les offres et tous les tarifs avec la mention « hypothèse ». |
| 9 · Conclusion | 3 | Les trois rappels, les remerciements et la question finale risquent de se concurrencer. | Présenter les trois acquis, puis mettre en avant l’invitation aux questions. |

## Comparaison de la première diapositive

[A · Azure Glass](.frontend-slides/slide-previews/style-a.html) · [B · Cobalt Grid](.frontend-slides/slide-previews/style-b.html) · [C · Courbes lumineuses](.frontend-slides/slide-previews/style-c.html)

Chaque HTML est autonome. F ou double-clic active le plein écran. Espace relance les animations. Le réglage système de réduction des animations est respecté.

Les contrôles des limites de la scène ont porté sur les trois ouvertures dans Edge hors ligne à 1280 × 720 et 390 × 844. La navigation entre les neuf diapositives et les animations des flux restent à réaliser après validation du style.
