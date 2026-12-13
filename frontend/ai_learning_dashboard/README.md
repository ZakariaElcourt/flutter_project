# Application Flutter

Le client mobile utilise le backend [FastAPI](../../backend/README.md). La [procédure complète](../../README.md#2-démarrer-flutter) indique les commandes et la configuration pour Android physique.

- Flutter 3.47.8 / Dart compatible avec `pubspec.yaml`. Depuis ce dossier : `flutter pub get`, puis `flutter run`. Hors ligne avec le cache existant : `flutter pub get --offline`.
- Android émulateur : `http://10.0.2.2:8000`. Android physique : utiliser l’adresse LAN réelle du PC avec `--dart-define=API_BASE_URL=http://ADRESSE_LAN_DU_PC:8000` et un backend joignable sur le réseau de confiance. Tester `/health` avant la démo.
- Les recommandations proviennent de règles pédagogiques appliquées aux données du compte. « Mes analyses intelligentes » affiche les résultats et indications utiles, pas les métriques techniques.
- L’app ne stocke pas la base SQLite sur le téléphone. Actualiser après une modification depuis un autre appareil relié au même serveur et compte. Le cache de lecture n’autorise pas les écritures hors ligne.
- Le JWT est conservé par le stockage sécurisé de l’app. Ni clé Gemini ni base SQLite ne doivent être intégrées à l’APK. Le détail de la transmission documentaire figure dans [CHATBOT.md](../../CHATBOT.md).

`flutter analyze --no-pub` et `flutter test --no-pub` après résolution des dépendances. Les tests Android sur appareil sont distincts des tests widgets. La [démo du jury](../../README.md#4-démonstration-universitaire) couvre note, séance, analyses, PDF et RAG sur document synthétique.
