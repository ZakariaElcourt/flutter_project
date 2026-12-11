# Données d'entraînement ML

Les modèles utilisent uniquement les modules et évaluations réellement présents
dans la base SQLite configurée par l'application. Aucun dataset externe ou
exemple synthétique n'est fourni ici.

- Le Decision Tree utilise des étiquettes provisoires dérivées des règles
  pédagogiques HIGH/MEDIUM/LOW. Elles ne sont pas des annotations indépendantes;
  l'accord d'entraînement ne mesure donc pas la généralisation.
- La régression utilise des transitions entre évaluations réelles triées par
  date. Les caractéristiques d'une cible ne contiennent que les notes qui la
  précèdent.
- K-Means est exploratoire et ne donne ni diagnostic ni relation de causalité.

Ne placez pas de données personnelles ou de données de production dans ce
dossier. Les modèles générés sont stockés localement dans
`app/ml/saved_models/`.
