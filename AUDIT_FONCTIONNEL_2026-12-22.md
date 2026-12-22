# Audit fonctionnel du 22 décembre 2026

Objectif retenu pour le classement — livrer un pilote Android à des étudiants sur téléphone réel. Revue du dépôt local, y compris les changements en cours. La présence de code ne garantit pas le comportement de l’APK fourni.

| Parcours | État observé | Point à vérifier |
|---|---|---|
| Compte et profil | Inscription, connexion, restauration, avatar et préférences | Déconnexion serveur, récupération du compte et accès aux photos |
| Suivi académique | Modules, coefficients, évaluations, tableau de bord et statistiques | Recalcul après correction et suppression |
| Organisation | Séances, rappels, agenda des examens et plan de révision | Cohérence du planning après une séance |
| Révision | Import PDF, fiches, quiz, historique, Focus et coach | Reprise Android et synchronisation |
| IA | Prédictions, regroupement de profils, recommandations et chat documentaire | Qualité sur données réelles et comportement sans fournisseur |
| Interface | Français, anglais, arabe et thèmes | Lecture droite à gauche et texte agrandi sur appareil |

## Must have — avant le pilote

- [x] M0. Suite API débloquée. Les restrictions sur les dossiers temporaires ont été levées et pytest utilise désormais le cache local `backend/.cache/pytest`.
- [x] M5. Reprise du Pomodoro vérifiée par simulation réseau et test API.
- [x] M6. Moyennes du module et du tableau de bord vérifiées après modification et suppression.

- [ ] M1. Configurer la signature de diffusion et imposer une URL HTTPS accessible en release. Une installation neuve doit permettre la connexion sur téléphone hors du réseau du développeur. Voir android/app/build.gradle.kts et lib/core/config/api_config.dart.
- [ ] M2. Ajouter au test Android complet la création d’un module, la correction d’une note, la planification d’un examen, le quiz et la reprise de Focus après coupure réseau. Vérifier la moyenne et une seule séance créditée après reconnexion. Les tests de révision sont actuellement séparés du parcours Android.
- [ ] M3. Finaliser la livraison des sources de révision et des trois migrations encore non suivies par Git. Vérifier une installation propre et une mise à niveau avec conservation des notes.
- [x] M4. Révoquer la session à la déconnexion et réserver les avatars au propriétaire par défaut. Vérifier le refus de l’ancien jeton et de la consultation par un deuxième compte. Voir backend/app/api/auth.py et backend/app/main.py.

## Could have — prochaine itération

- [ ] C1. Ajouter la récupération du mot de passe par lien à usage unique. Vérifier expiration et deuxième utilisation.
- [x] C2. Afficher hors ligne la date locale complète et l’heure de la dernière actualisation partielle. Le cache conserve cet horodatage par session et indique si la date est inconnue.
- [ ] C3. Évaluer le coach et le chat sur un jeu de PDF en trois langues. Mesurer les citations exactes et les réponses sans preuve, y compris en cas de panne du fournisseur.
- [x] C4. Afficher avant suppression le nombre de notes et séances liées au module. Une annulation doit tout conserver.

- [x] C5. Mémoriser les durées de concentration et de pause par compte sur l’appareil. Le planning et les minutes créditées tiennent compte de la durée choisie.
- [x] C6. Programmer les fiches par autoévaluation. Une réponse oubliée revient demain. Une réponse maîtrisée revient après deux jours, puis à intervalles doublés jusqu’à 60 jours. Le quiz et l’examen restent accessibles indépendamment de cette échéance.
- [x] C7. Expliquer la prédiction avec la dernière note, la moyenne antérieure et le numéro de l’évaluation. Signaler les limites en cas de changement de difficulté ou d’historique court.
- [x] C8. Ajouter une indication vocale au minuteur, isoler le sens des chiffres et utiliser des alignements directionnels. Vérifier le minuteur en arabe à 200 %.

## Nice to have — après retour des étudiants

- [ ] N1. Exporter les examens et créneaux de révision au format calendrier ICS.
- [ ] N2. Simuler la note nécessaire pour atteindre une moyenne cible sans modifier les notes enregistrées.
- [ ] N3. Proposer un bilan hebdomadaire facultatif avec temps prévu, temps réalisé et progression aux quiz.

## Vérifications et limites

| Commande | Résultat |
|---|---|
| `python -m pytest -q` dans backend avec le venv du projet | 216 tests et 2 sous-tests réussis |
| `flutter test --no-pub` dans frontend/ai_learning_dashboard | 175 tests réussis |
| `flutter analyze --no-pub` et `dart analyze lib test` | Aucun problème signalé |

- **Sessions** — après déploiement, les anciens jetons sans identifiant de session nécessitent une nouvelle connexion. La migration Alembic `f1247653bcde` est appliquée au démarrage de l’API. La déconnexion en ligne révoque uniquement la session courante. Si le serveur reste inaccessible, le jeton est retiré de l’appareil mais reste valable côté serveur jusqu’à expiration. Les avatars hébergés par l’API nécessitent le jeton du propriétaire.
- **Pomodoro** — le test Flutter simule la perte de connexion, puis une actualisation. Le stockage Android simulé n’est effacé qu’après confirmation. Le test API renvoie deux fois la même fin de séance et vérifie que 40 minutes sont créditées une seule fois.
- **Moyennes** — deux notes de 10 et 18 donnent 14. Une correction de 18 à 16 donne 13. La suppression du 10 laisse 16 et celle de la dernière note rend la moyenne indisponible.
- **Documents** — la recherche privilégie les expressions voisines, élimine les extraits identiques dans un document et limite les résultats à la page explicitement demandée. Les références groupées sont séparées et validées contre les sources disponibles. Ces contrôles ne prouvent pas que chaque affirmation générée est exacte.
- **À vérifier sur appareil** — terminer une séance écran verrouillé sans réseau, rétablir la connexion, rouvrir le planning puis actualiser deux fois. Vérifier le total et l’absence de doublon. Vérifier aussi TalkBack, la prononciation du temps et la présentation des sources en arabe. Aucun appareil ADB connecté lors des tests. Le fournisseur distant et l’APK existant n’ont pas été testés.
