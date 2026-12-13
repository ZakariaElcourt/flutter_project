# Backend FastAPI

Voir [la procédure de démarrage](../README.md#1-démarrer-le-backend), [le guide Android](../README.md#2-démarrer-flutter) et [le guide du chatbot](../CHATBOT.md).

- Python 3.12, dépendances `requirements.txt`, configuration locale à partir de `.env.example`.
- Le lancement normal d’`app.main:app` initialise un fichier SQLite absent ou vide : schéma ORM complet, puis marquage au head Alembic. Sur une base historique existante, le démarrage applique les migrations manquantes. Aucun compte ni résultat académique n’est inséré dans une base neuve.
- **Ne pas lancer `python -m alembic upgrade head` seul sur une base vide.** La première révision est une migration du projet historique, où `modules` et `assessments` existaient déjà. L’échec `NoSuchTableError: modules` ne concerne pas le démarrage normal. Ne pas modifier la chaîne historique ni effacer une base pour corriger ce cas.
- Base académique : `DATABASE_PATH`, `learning.db` par défaut. Chat : `CHAT_DB_PATH` (sinon base de nom dérivé `learning.chat.sqlite3`). Les chemins académiques relatifs sont lus depuis `backend`. Configuration locale et données hors de la sauvegarde de rendu.
- La moyenne générale tient compte des coefficients et exclut les modules sans note. Les temps proviennent des séances, y compris celles reliées aux évaluations, comptées une seule fois.
- Après activation de l’environnement : `python -m pytest -q`. Les tests utilisent des fixtures et bases temporaires. Les tests chat ne doivent pas utiliser de clé réelle.

`/health` vérifie que le serveur répond. La documentation interactive est sur `/docs`. Aucun serveur cloud requis pour ce projet.
