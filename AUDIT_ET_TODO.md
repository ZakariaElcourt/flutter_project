# Audit — AI Learning Dashboard

Date : 10 décembre 2026
Périmètre : `backend/` (FastAPI) + `frontend/ai_learning_dashboard/` (Flutter)
Référence : *Mini-projet 10 — AI Learning Dashboard* (ENIAD Berkane)

---

## 1. Résumé exécutif

| Indicateur | Résultat |
| --- | --- |
| Tests backend (`pytest`) | **122 passed + 2 subtests** |
| Tests Flutter (`flutter test`) | **109 passed** |
| Analyse statique Flutter (`flutter analyze`) | **0 erreur / 0 warning** après nettoyage (4 infos de style restantes) |
| Écrans demandés | **6 / 6 présents** |
| MVP fonctionnel | **Oui**, avec quelques écarts détaillés ci-dessous |
| Qualité globale | **Bonne** : architecture claire, erreurs gérées, tests nombreux |

Le projet est bien au-delà d'une maquette : formulaires, filtres, calculs,
CRUD, authentification et appels API fonctionnent. Les principaux risques
restants sont la **localisation partielle** et les **livrables de démonstration**
(captures, parcours sur émulateur).

---

## 2. Ce qui est fait (conforme au cahier des charges)

### Écrans

| Écran exigé | État | Détail |
| --- | --- | --- |
| Dashboard | ✅ | Moyenne pondérée, progression, temps d'étude, évolution, dernières évaluations |
| Mes modules | ✅ | Liste, recherche par nom/code, ajout, édition, suppression |
| Saisir un résultat | ✅ | Note /20, module, date (ajoutée), durée, validation 0–20 |
| Détails | ✅ | Moyenne, meilleure/dernière note, historique, graphique, CRUD notes |
| Recommandations | ✅ | Priorités, motifs, actions, filtre module, justification lisible |
| Statistiques | ✅ | Filtres période (7 j / 30 j / 3 mois / tout) et module, graphiques |

### Fonctionnalités MVP

- ✅ Saisie, édition, suppression de résultats avec validation `[0, 20]`
  (frontend + Pydantic + contrainte SQLite).
- ✅ Moyenne par module et évolution entre les deux dernières évaluations.
- ✅ Moyenne générale pondérée par coefficient.
- ✅ Filtres par période et par module.
- ✅ Recommandations par seuils simples : moyenne < 10 → priorité forte,
  moyenne < 12 → moyenne, tendance négative → baisse.
- ✅ Gestion des cas sans note, une seule note (« tendance indisponible »),
  notes égales.
- ✅ Recalcul après modification/suppression (rechargement du module/dashboard).

### Au-delà du MVP

- ✅ Authentification JWT + isolation des données par utilisateur.
- ✅ Séances de révision dédiées (CRUD + filtre module).
- ✅ Profil étudiant, préférences (thème, langue, notifications).
- ✅ Localisation fr / en / ar avec RTL.
- ✅ Écran IA : entraînement, arbre de décision, régression, K-Means, limites.
- ✅ 231 tests automatisés au total (122 backend + 109 Flutter).

---

## 3. Bugs et écarts corrigés pendant l'audit

| # | Problème | Correctif appliqué |
| --- | --- | --- |
| 1 | Le formulaire « Ajouter une évaluation » du Dashboard envoyait toujours `DateTime.now()` : **impossible de choisir la date**, exigence explicite du cahier des charges. | Ajout d'un sélecteur de date et transmission de la date choisie (`dashboard_screen.dart`). |
| 2 | Libellé de navigation obsolète : 5 libellés pour 6 destinations → **`RangeError`** possible sur l'index 5 en mode autonome. | Liste complétée à 6 entrées (`dashboard_screen.dart`). |
| 3 | Aucune mention explicite « simulation locale » / « résultat illustratif » alors que les recommandations sont des règles, pas un modèle IA. | Badge et texte explicatif ajoutés sur Recommandations et écran IA. |
| 4 | L'onglet **Modules** et l'onglet **Statistiques** ne se rechargeaient jamais après une modification faite ailleurs (données périmées). | Jetons de rafraîchissement au changement d'onglet (`main.dart`, `modules_screen.dart`, `statistics_screen.dart`). |
| 5 | Android release : permission `INTERNET` absente du manifest principal → **réseau impossible en build release**. | Permission ajoutée dans `android/app/src/main/AndroidManifest.xml`. |
| 6 | iOS : ATS bloque les appels HTTP locaux. | `NSAllowsLocalNetworking` ajouté dans `Info.plist`. |
| 7 | macOS sandbox : pas de droit réseau client → appels API refusés. | `com.apple.security.network.client` ajouté (Debug et Release). |
| 8 | `README.md` Flutter encore celui du template (« A new Flutter project »). | README complet : installation, lancement, URL API, scénario de démo, simulation IA, tests. |
| 9 | Espacement dupliqué dans la feuille d'ajout d'évaluation. | Nettoyé. |
| 10 | Import inutilisé dans les tests (warning d'analyse). | Supprimé. |
| 11 | La tuile de sélection de date plaçait un `ListTile` dans un `Container` décoré : assertion Flutter (« background color or ink splashes may be invisible ») qui faisait échouer le test d'ajout d'évaluation. | `ListTile` encapsulé dans un `Material` transparent (`dashboard_screen.dart`). |
| 12 | La durée d'étude saisie n'était jamais comptée dans le temps total. | Séance de révision liée créée/synchronisée/supprimée automatiquement (modèle, migration `b7c1d2e3f4a5`, services, tests). |
| 13 | Écran d'ajout d'évaluation fictif (`add_assessment_screen.dart`) et service de démonstration jamais branchés. | Supprimés avec leur test ; le parcours réel reste le Dashboard et les détails de module. |
| 14 | `JWT_SECRET_KEY` présent en clair dans `backend/.env`. | Clé aléatoire régénérée. |
| 15 | Une base vierge ne pouvait pas démarrer : `init_db()` créait un schéma courant incompatible avec la chaîne Alembic (constraintes historiques). | `init_db()` crée le schéma complet et le marque à la révision courante, ou applique automatiquement les migrations sur une base historique. |

---

## 4. Points restants à traiter (non corrigés, décision produit requise)

### 4.1 Durée d'étude — **corrigé**

La durée saisie avec une note crée désormais automatiquement une séance de
révision liée (`study_sessions.assessment_id`, migration `b7c1d2e3f4a5`) :

- création avec durée > 0 → séance « Révision — {titre} » ;
- modification du titre, de la date ou de la durée → séance synchronisée ;
- durée remise à 0 → séance supprimée ;
- suppression de l'évaluation → séance supprimée ;
- suppression manuelle de la séance → durée de l'évaluation remise à 0.

Le temps total d'étude inclut donc immédiatement la durée saisie. Les
évaluations antérieures à la migration conservent une durée historique non
comptée (pas de rétro-remplissage).

### 4.2 Code mort de démonstration — **corrigé**

`lib/screens/add_assessment_screen.dart`, `DemoAssessmentService` et leur test
ont été supprimés. Le parcours réel passe par la feuille d'ajout du Dashboard
et le CRUD d'évaluations des détails de module, branchés sur FastAPI.

### 4.3 Localisation partielle — **moyen**

Le changement de langue (Paramètres) traduit la coquille, les réglages, l'IA et
la navigation, mais **la majorité des écrans métier reste en français codé en
dur** (Dashboard, Modules, Détails, Recommandations, Statistiques, Séances).
En anglais ou en arabe, l'application est donc mixte. Soit assumer le français
uniquement et retirer le sélecteur, soit extraire toutes les chaînes dans les
`.arb`.

### 4.4 Migrations et base neuve — **corrigé**

`init_db()` initialise désormais correctement une base vide (schéma complet +
marquage à la révision Alembic courante) et applique automatiquement les
migrations sur une base historique. Le flux manuel `alembic upgrade head` reste
possible et sans effet une fois la base à jour. Le test de migration couvre
également la nouvelle colonne `study_sessions.assessment_id`.

### 4.5 Secret JWT présent dans `backend/.env` — **corrigé**

Une nouvelle clé aléatoire a été générée. Le fichier reste exclu de Git ; ne pas
le joindre à un rendu ZIP public.

### 4.6 Pas de captures d'écran ni de démonstration vidéo — **livrable**

Le cahier des charges demande des captures (liste, formulaire, résultat simulé)
et une démonstration de 5–7 min. À produire.

### 4.7 Statistiques : filtres par période relative seulement — **faible**

Pas de sélection libre « du … au … ». Les 4 périodes prédéfinies couvrent le
besoin, mais une plage personnalisée serait un plus.

### 4.8 Recommandations sans filtre de période — **faible**

Le scénario parle de « choisir une période puis consulter une recommandation ».
Aujourd'hui la période n'existe que dans Statistiques ; Recommandations ne
filtre que par module.

### 4.9 Confirmation de suppression de module — **détail**

La suppression d'un module supprime en cascade ses évaluations et séances, mais
la boîte de dialogue ne le précise pas explicitement (« action irréversible »
seulement). Ajouter le nombre d'éléments impactés serait plus clair.

---

## 5. Liste TODO — MoSCoW

### 🔴 MUST HAVE (à faire avant livraison)

- [x] Corriger la date manquante dans le formulaire d'évaluation.
- [x] Corriger le libellé de navigation (RangeError).
- [x] Afficher explicitement « simulation locale » / « résultat illustratif ».
- [x] Ajouter la permission réseau Android release.
- [x] Corriger le réseau iOS/macOS.
- [x] Rédiger le README Flutter (installation, lancement, simulation).
- [x] Rafraîchir Modules et Statistiques au changement d'onglet.
- [x] **Corriger la durée d'étude** : séance liée créée/synchronisée/supprimée
      avec l'évaluation, migration et tests dédiés — cf. 4.1.
- [x] Supprimer `add_assessment_screen.dart` et le service de démonstration fictif.
- [x] Régénérer `JWT_SECRET_KEY`.
- [x] Valider `alembic upgrade head` sur une base vierge (test de migration).
- [ ] Vérifier le parcours complet sur émulateur Android : inscription →
      création module → 2 notes → recommandation → modification → statistiques.
- [ ] Produire les **captures d'écran** (liste modules, formulaire, résultat
      simulé).

### 🟠 SHOULD HAVE (fortement recommandé)

- [ ] Extraire les chaînes françaises codées en dur vers `app_fr.arb` /
      `app_en.arb` / `app_ar.arb` (ou assumer le français uniquement).
- [ ] Ajouter un test widget couvrant le **choix de date** du nouveau
      formulaire.
- [ ] Ajouter un script de démarrage unique (`run-backend.ps1`) qui applique
      les migrations puis lance uvicorn.
- [ ] Ajouter un écran ou une carte « séances récentes » sur le Dashboard
      (contenu attendu : « séances récentes »).
- [ ] Rendre la période sélectionnable dans Recommandations.
- [ ] Ajouter une confirmation détaillée avant suppression d'un module
      (nombre de notes/séances supprimées).

### 🟡 COULD HAVE (utile si le temps le permet)

- [ ] Plage de dates personnalisée dans Statistiques.
- [ ] Export CSV/PDF des notes et statistiques.
- [ ] Connexion automatique après inscription (le backend renvoie déjà un JWT).
- [ ] Mode hors-ligne / cache local des dernières données.
- [ ] Recherche/filtre dans l'historique des évaluations.
- [ ] Notifications ou rappels de révision planifiés.
- [ ] Internationalisation complète + tests de parité des clés `.arb`.

### 🟢 NICE TO HAVE (bonus)

- [ ] Animations de transition entre écrans et squelettes de chargement.
- [ ] Thème personnalisable (couleur d'accent) au-delà de clair/sombre.
- [ ] Accessibilité : tailles de police, contrastes, labels sémantiques.
- [ ] Graphiques interactifs avec zoom et comparaison de modules.
- [ ] CI GitHub Actions : `pytest`, `flutter analyze`, `flutter test`.
- [ ] Documentation OpenAPI enrichie d'exemples et collection Postman/Insomnia.
- [ ] Écran d’onboarding expliquant les limites des indicateurs.

---

## 6. Vérifications rapides

```powershell
# Backend
cd backend
.\venv\Scripts\Activate.ps1
python -m pytest -q

# Frontend
cd ..\frontend\ai_learning_dashboard
flutter analyze
flutter test
```

État attendu après correctifs : backend vert (122 tests), frontend vert
(109 tests), aucune erreur d'analyse (seules 4 infos
`prefer_initializing_formals` subsistent, sans impact).
