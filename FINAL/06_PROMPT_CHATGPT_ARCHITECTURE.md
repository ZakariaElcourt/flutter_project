# 06 · Consigne pour ChatGPT — Architecture technique

Génère une seule diapositive de soutenance en français, au format paysage 16:9, pour le mini-projet 10 de développement mobile multiplateforme à l’ENIAD Berkane. Le projet s’appelle **AI Learning Dashboard**. Le jury doit pouvoir répondre en dix secondes à cette question : où sont exécutés l’interface, les calculs et les traitements IA ?

## Livrable attendu

Produis directement la diapositive sous forme de fichier PowerPoint modifiable si ton environnement le permet. Sinon, fournis un visuel SVG autonome en 1920 × 1080. Ajoute un commentaire oral de 30 secondes dans les notes du présentateur ou séparément. Garde les explications longues hors du visuel.

## Contenu à afficher

**Titre** — Architecture technique de l’application  
**Sous-titre** — Flutter sur le téléphone, FastAPI et SQLite sur le serveur

Dessine une architecture en trois zones. Place le téléphone à gauche, le serveur au centre et le service externe à droite. Le serveur occupe environ la moitié de la largeur. Utilise des bordures pour rendre visibles les limites de chaque environnement.

### À gauche · Téléphone

Dans un cadre intitulé **Flutter · Dart**, superpose trois éléments.

- Écrans et widgets
- Contrôleurs et dépôts de données
- Client HTTP

Sous ces éléments, place une ligne discrète « Sur l’appareil · Jeton sécurisé, cache partiel, rappels ».

### Au centre · Serveur de démonstration

Dans un grand cadre intitulé **FastAPI · Python**, place en haut « Routes API · Authentification JWT · Validation Pydantic ». En dessous, dessine trois blocs côte à côte.

| Bloc | Texte court |
|---|---|
| Services pédagogiques | Moyennes, progression, règles de révision |
| Machine Learning | Arbre de décision, régression linéaire, K-Means |
| Orion | Analyse de la demande et recherche documentaire RAG |

En bas du même cadre, distingue deux espaces de stockage.

- **SQLite académique** — Comptes, modules, notes et séances. Indiquer SQLAlchemy sur la liaison avec les services pédagogiques.
- **SQLite Orion** — Conversations et passages documentaires.

### À droite · Service externe

Dessine un bloc isolé **Gemini · Google** avec le libellé « Questions générales et synthèses autorisées ».

## Connexions à représenter

1. Relie le téléphone à FastAPI par une double flèche « HTTP · JSON · JWT ». Le JWT accompagne les requêtes protégées.
2. Relie les routes aux trois blocs Python. Les services pédagogiques et le Machine Learning utilisent les données académiques du compte.
3. Relie Orion aux services pédagogiques et au Machine Learning avec une liaison interne « Questions personnelles ». Orion peut réutiliser leurs calculs directement dans le backend.
4. Relie Orion à sa base documentaire. Trace une seule liaison externe en pointillés entre Orion et Gemini, légendée « Selon la demande ».
5. Évite les croisements. Si le dessin devient trop dense, raccourcis les libellés et rassemble les connexions internes sur une ligne commune.

## Exactitude technique

Représente la version universitaire actuelle. Elle fonctionne avec le serveur FastAPI lancé sur le PC de démonstration. Le téléphone ne contacte directement ni SQLite ni Gemini. Les calculs personnels restent côté serveur. L’envoi d’extraits documentaires à Gemini dépend de l’autorisation configurée. Les règles pédagogiques utilisent un seuil de 12/20 distinct des seuils appris par les modèles.

Exclus les éléments d’architecture future, notamment PostgreSQL, les abonnements, le paiement et l’hébergement SaaS. N’utilise pas une éventuelle illustration de l’architecture SaaS comme description de l’existant.

## Direction visuelle

Fond blanc cassé, titres bleu nuit #10243E, interface bleue #2563EB, calculs vert pétrole #087F73 et service externe violet #7047B8. Utilise une police sans sérif, un titre de 34 à 38 points et des libellés de 18 points minimum. Préfère des formes simples avec de courtes légendes. Aucun logo institutionnel inventé. Pied de page discret « ENIAD Berkane · AI Learning Dashboard · 01 / 02 ».

## Proposition de commentaire oral

« Le téléphone affiche les écrans et communique avec FastAPI. Le serveur identifie l’étudiant, lit ses données dans SQLite et calcule les indicateurs. Les trois modèles de Machine Learning fonctionnent aussi sur le serveur. Orion peut consulter ces mêmes résultats pour répondre à une question personnelle. Pour une question générale ou une synthèse documentaire autorisée, il peut solliciter Gemini. »
