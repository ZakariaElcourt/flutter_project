# 05 · Valeur ajoutée et cinq perspectives d’évolution du projet

**AI Learning Dashboard · Mini-projet 10 · ENIAD Berkane**  
[Architecture](00_ARCHITECTURE_DU_PROJET.md) · [Interfaces](03_INTERFACES_FRONTEND_BACKEND.md) · [Intégration de l’IA](04_INTEGRATION_ML_CHATBOT.md) · [Audit de conformité](../AUDIT_CAHIER_DES_CHARGES_ENIAD.md)

## 1. Le point de départ

Le cahier des charges demande à l’étudiant de saisir ses résultats, de suivre ses progrès et de comprendre quelles matières retravailler. Le projet ajoute des moyens de passer du constat à l’action. L’étudiant peut organiser ses révisions, interroger son historique et retrouver des explications dans ses cours.

**Exemple à montrer au jury.** En Dart, un étudiant obtient 14, 11 puis 8. Le tableau de bord affiche une moyenne de 11 et une baisse de 3 points. Le conseil de révision répond à la demande initiale. L’étudiant peut ensuite demander à Orion de retrouver une notion dans son cours, programmer un rappel sur son téléphone et enregistrer le temps consacré à sa révision. Aujourd’hui, il réalise lui-même ces trois actions.

## 2. Ce qui dépasse le cahier des charges

| Besoin initial | Réalisation supplémentaire | Bénéfice concret |
|---|---|---|
| Suivre son propre apprentissage | Comptes authentifiés, profil et préférences par utilisateur | Plusieurs étudiants peuvent utiliser le même serveur avec des historiques séparés |
| Ajouter plusieurs matières | Contrôle des doublons de nom ou de code par compte | Évite de répartir les notes d’une matière entre deux fiches |
| Saisir la durée d’un quiz | Séances indépendantes et séances liées aux notes | L’étudiant peut aussi suivre le travail effectué sans quiz. Corriger une durée met à jour la séance liée |
| Identifier les matières prioritaires | Rappels de révision sur Android et iOS | L’étudiant choisit quand reprendre son travail |
| Consulter des statistiques | Exports PDF et CSV | Il peut conserver un bilan ou poursuivre son analyse dans un tableur |
| Obtenir des recommandations par règles | Arbre de décision, régression linéaire et K-Means | Il peut examiner un signal de révision, une estimation de note et les ressemblances entre ses matières |
| Comprendre ses résultats | Orion et recherche documentaire RAG | Il peut interroger ses résultats et retrouver des passages dans les documents importés |
| Utiliser une application multiplateforme | Interface en français, arabe et anglais, thèmes et présentation adaptative | L’étudiant choisit sa langue et son mode d’affichage |
| Consulter ses données | Cache de lecture lié à la session | Certaines données déjà chargées restent consultables pendant une coupure |

### Trois distinctions à défendre

- **Conformité et personnalisation.** Le calcul des moyennes, la modification des notes et les filtres appartiennent au minimum demandé. Le passage du seuil proposé de 10/20 à 12/20 est un choix pédagogique du projet. Son efficacité reste à évaluer.
- **Estimation et résultat réel.** Les mesures des modèles partagés viennent d’OULAD. Elles ne prouvent pas un gain de réussite à l’ENIAD. Le jury peut vérifier les règles à partir des notes, tandis que les prédictions demandent une évaluation distincte.
- **Matière et chapitre.** Les notes actuelles permettent de repérer une matière faible. Pour identifier précisément une notion mal maîtrisée, il faudrait relier les quiz ou leurs questions aux chapitres concernés.

## 3. Cinq perspectives d’évolution

Ces cinq pistes sont proposées pour une future version. Elles partent de fonctionnalités déjà présentes et répondent chacune à un besoin différent.

### 1. Identifier les chapitres à retravailler

Aujourd’hui, une baisse de moyenne indique **dans quelle matière** intervenir. Pour savoir **quelle notion** revoir, on pourrait associer chaque question de quiz à un chapitre et conserver les résultats par notion.

**Exemple.** En Dart, un étudiant réussit 8 questions sur 10 sur les classes et seulement 3 sur 10 sur les opérations asynchrones. L’application lui propose de reprendre les `Future` et `async/await` en citant les résultats qui justifient ce conseil.

**Comment évaluer cette piste ?** Comparer les résultats sur la même notion avant et après révision, avec des questions différentes de difficulté comparable. Si les réponses sont trop peu nombreuses, afficher que les données sont insuffisantes.

### 2. Créer un planning de révision personnalisé

L’application propose déjà des recommandations et des rappels. Une évolution serait de relier ces deux fonctions en tenant compte des dates d’examen, des disponibilités de l’étudiant et des matières prioritaires.

**Exemple.** L’étudiant dispose de 90 minutes avant deux examens. L’application lui propose 60 minutes de Dart et 30 minutes de Flutter. Il peut modifier les durées, choisir ses créneaux et confirmer les rappels. Seules les séances réellement effectuées alimentent le temps de travail.

**Comment évaluer cette piste ?** Mesurer la proportion de séances planifiées puis réalisées et demander aux étudiants si la charge proposée leur semble réaliste.

### 3. Transformer Orion en outil d’entraînement interactif

Orion peut déjà retrouver des passages dans les documents importés. À partir de ces passages, il pourrait générer un quiz, attendre les réponses de l’étudiant puis expliquer chaque correction en indiquant la source dans le cours.

**Exemple.** L’étudiant demande « Pose-moi cinq questions sur le chapitre 2 ». Après une réponse incorrecte, Orion affiche le passage pertinent et propose un nouvel exercice sur la notion mal comprise. Si le document ne permet pas de justifier une correction, Orion le signale.

**Comment évaluer cette piste ?** Faire vérifier un échantillon de questions et de corrigés par un enseignant. Mesurer combien de réponses sont exactes et appuyées par le passage cité.

### 4. Permettre la saisie hors ligne et la synchronisation

Le cache actuel permet de relire certaines données après une première connexion. Une future version pourrait enregistrer localement des modifications en attente et les transmettre à FastAPI au retour du réseau.

**Exemple.** Dans le train, l’étudiant saisit une note de 15/20 et une durée de 40 minutes. L’écran indique « En attente de synchronisation ». Au retour de la connexion, le serveur enregistre une seule évaluation et une seule séance. Si la note a aussi été modifiée sur un autre appareil, l’étudiant peut choisir la version à conserver.

**Comment évaluer cette piste ?** Couper le réseau pendant une sauvegarde, fermer l’application et la rouvrir. Vérifier qu’aucune note n’est perdue et qu’aucune durée n’est comptée deux fois.

### 5. Proposer un service hébergé avec abonnements SaaS

Un service SaaS (*Software as a Service*) permettrait aux étudiants d’accéder à l’application sans dépendre du PC de démonstration. L’équipe assurerait l’hébergement, les sauvegardes et la maintenance du serveur. Les établissements pourraient disposer d’espaces séparés pour leurs promotions.

| Offre envisagée | Tarif indicatif | Services proposés |
|---|---|---|
| Étudiant gratuit | 0 DH | Modules, notes, statistiques, recommandations explicables et export des données |
| Étudiant Plus | 29 DH/mois ou 290 DH/an | Quiz générés à partir des cours, planning personnalisé et quota IA étendu |
| Établissement | Sur devis | Gestion des accès par promotion, indicateurs agrégés et accompagnement |

Ces tarifs sont des hypothèses de soutenance. Aucun abonnement ni paiement réel n’est intégré. Avant de commercialiser le service, il faudrait tester les paiements et la résiliation, protéger les données de chaque compte et mesurer les coûts d’hébergement et de génération IA.

**Comment évaluer cette piste ?** Organiser un pilote volontaire et comparer l’usage régulier, le coût par utilisateur et la disposition à payer. Avec 50 abonnés mensuels à 29 DH, le chiffre d’affaires brut serait de 1 450 DH par mois, avant déduction des coûts.

## 4. Dans quel ordre avancer ?

La première étape reste la validation de la version actuelle sur Android physique. Ensuite, l’ordre proposé tient compte des dépendances entre les cinq pistes.

| Étape proposée | Pourquoi à ce moment ? |
|---|---|
| 1 · Suivi par chapitre | Donner une base précise aux futures recommandations |
| 2 · Planning personnalisé | Transformer une difficulté identifiée en séance concrète |
| 3 · Quiz interactifs avec Orion | Fournir des exercices pour ces séances et mesurer les progrès par notion |
| 4 · Synchronisation hors ligne | Assurer la continuité du suivi malgré les coupures réseau |
| 5 · SaaS et abonnements | Tester un modèle économique une fois l’utilité et les coûts mieux connus |

## 5. Conclusion prête à présenter au jury

> « Aujourd’hui, l’application aide l’étudiant à repérer une matière à retravailler. Nous envisageons cinq évolutions. D’abord, préciser le chapitre qui pose problème. Ensuite, proposer un planning adapté aux disponibilités de l’étudiant et lui permettre de s’entraîner avec des quiz créés par Orion à partir de ses cours. Nous souhaitons aussi permettre la saisie hors ligne avec synchronisation au retour du réseau. Enfin, un service SaaS pourrait rendre l’application accessible à plusieurs établissements, avec un suivi gratuit pour les étudiants et des abonnements facultatifs. »
