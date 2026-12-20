# AI Learning Dashboard — Audit du 13 décembre 2026

## A. Résumé exécutif

**77,1/100. Prototype académique fonctionnel, démonstration envisageable après répétition sur appareil dédié. Diffusion publique à différer.** Les services Flutter ont créé un compte et un module, puis relu ce module par HTTP sur FastAPI avec persistance SQLite confirmée. Les 48 opérations décrites par OpenAPI ont chacune produit au moins une réponse de succès. Les 141 tests backend et 145 tests Flutter passent. Une sonde Flutter supplémentaire a validé la chaîne réelle.

Les principaux freins sont la distribution de sauvegardes dans Git, la configuration réseau de livraison, l'absence de validation Android actuelle et les limites de généralisation des prédictions. L'assistant retrouve des sources sur PDF texte. Le fournisseur distant n'a reçu aucune demande de l'audit.

Ce rapport porte sur l'arbre de travail local, comprenant de nombreux changements préexistants et fichiers non suivis. La revue associe inventaire, lecture ciblée de l'architecture et des flux, inspection SQL en lecture seule et exécution isolée. Elle ne constitue ni une certification exhaustive ligne par ligne ni une recette visuelle. Aucune correction appliquée.

## B. Scorecard

Pondération uniforme de 1/12 par catégorie pour donner le même poids aux capacités pédagogiques, à l'ingénierie et à la livraison. Jugement d'audit, indépendant du taux de réussite des tests. Somme 925, divisée par 12 puis arrondie à une décimale. Une condition bloquante de sécurité subsiste quelle que soit la moyenne.

|Domaine|/100|Justification principale|
|---|---:|---|
|Architecture|82|Couches séparées, composition centrale et vues volumineuses|
|Frontend|84|Contrats typés, contrôleurs, erreurs et cache, parcours natifs à confirmer|
|Backend|88|Toutes les opérations exercées, erreurs structurées, chat moins typé|
|Base de données|83|Contraintes, migrations et totaux cohérents, résidus historiques et double stockage|
|UI/UX|75|Adaptation et thèmes testés partiellement, lisibilité physique inconnue|
|Fonctionnalités|85|Cœur académique riche, rappels et dialogue externe à qualifier|
|Machine Learning|69|Entraînement effectif, données personnelles limitées et étiquettes dérivées|
|Chatbot et RAG|72|Recherche et citations réelles, synthèse distante et robustesse non évaluées|
|Sécurité|60|Isolation et hachage présents, sauvegardes suivies, médias et transport à traiter|
|Performances|65|Chargement ORM groupé, calculs répétés et absence de profil mobile|
|Tests|88|Deux suites vertes et sonde réelle, intégration téléphone non exécutée|
|Maintenabilité|74|Découpage métier lisible, duplication des adaptations et versions peu contraintes|

## C. Fonctions et architecture

[La matrice fonctionnelle](FUNCTIONALITY_MATRIX.md) relie chaque parcours aux fichiers, endpoints, tables, preuves, limites et priorités. [Les tests](TEST_REPORT.md) détaillent chaque méthode HTTP et les codes observés.

- **Application.** frontend/ai_learning_dashboard/lib/main.dart compose les dépendances, choisit l'écran selon AuthStatus et utilise MotionIndexedStack pour les onglets et Navigator pour le détail. DashboardController illustre ChangeNotifier et ListenableBuilder. Pas de dépendance Provider requise. Les modèles de transport models/api sont distincts des projections d'écran models. data/services appelle core/network/ApiClient, les repositories de services exposent des interfaces métier aux contrôleurs. Les écrans statistiques et chat ne suivent pas tous le même découpage que DashboardController.
- **API.** backend/app/main.py initialise la base au démarrage, monte les médias, enregistre onze routeurs et centralise de nombreuses exceptions métier. api, schemas Pydantic, services et models SQLAlchemy séparent transport et règles. Les services portent les requêtes ORM. api/chat.py regroupe en revanche orchestration, SQL, routage et construction du contexte. Ses réponses en dictionnaires rendent OpenAPI moins précis. Ajouter des schémas de réponse et des tests contractuels Dart sur des réponses produites par FastAPI.
- **Contrat.** auth_service.dart lit access_token, ModuleApiService utilise les routes avec barre finale et API JSON valide les types. Les données de détail et agrégats ont leurs propres conversions. Un succès HTTP ne valide pas le décodage de chaque champ optionnel. La sonde réelle couvre auth et modules. Les tests de repositories et api_models_test.dart complètent cette preuve sur fixtures. ApiException distingue connexion, délai, HTTP et réponse invalide. Les repositories répètent des conversions de FormatException et ApiException. Extraire un adaptateur commun qui préserve code, contexte et possibilité de reprise.
- **Configuration.** ApiConfig utilise API_BASE_URL à la compilation, sinon localhost ou 10.0.2.2 sur Android. core/config.py charge les réglages backend et vérifie les origines de production. Le stockage du chat et les artefacts ML nécessitent une procédure de sauvegarde distincte. backend/migrations, scripts, tests, dataset à la racine et app/ml/pretrained jouent des rôles différents. Les anciens documents et démonstrations ne sont pas des preuves du comportement courant.
- **Dette.** modules_screen.dart, ai_insights_screen.dart et dashboard_screen.dart avoisinent chacun 50 ko de source. Isoler formulaires et cartes réutilisables. Recherche des références par nom dans lib, seul main.dart n'apparaît pas ailleurs, résultat attendu pour le point d'entrée. Ce contrôle ne prouve pas l'accessibilité de chaque méthode. La variante PATCH du chat n'est pas utilisée par ChatRepository qui envoie PUT. Aucun import direct de cupertino_icons ou httpx2 repéré dans les chemins applicatifs inspectés. Vérifier usages indirects avant retrait. pip check est vert. fastapi, pandas, numpy, scikit-learn et joblib ne sont pas figés dans requirements.txt. Obsolescence et compatibilité des dernières versions non vérifiées auprès des registres.

### Données et calculs

Connexions SQLite mode=ro et immutable=1, sans démarrage de l'application sur les bases réelles. PRAGMA quick_check retourne ok et foreign_key_check zéro ligne sur les deux fichiers. Lecture ponctuelle qui pourrait ignorer un journal non consolidé. Aucune donnée nominative extraite. Les ensembles de noms de colonnes des six tables métier correspondent à Base.metadata. L'équivalence exhaustive des valeurs par défaut, types et contraintes de chaque version n'est pas établie.

|Table et effectif|Colonnes et contrôles structurants|
|---|---|
|users · 4|id PK, email unique, hashed_password, is_active, created_at, updated_at|
|student_profile · 5|id PK, user_id FK unique, full_name, email, student_code, filiere, academic_year, avatar_url, created_at, updated_at|
|user_preferences · 5|id PK, profile_id et user_id FK, theme, notifications_enabled, language, updated_at, deux index uniques|
|modules · 19|id PK, user_id FK indexée, name, code unique par utilisateur, coefficient positif, description, created_at|
|assessments · 87|id PK, module_id et user_id indexés, liaison composite au module, title, score, assessment_date, study_duration, notes, created_at|
|study_sessions · 74|id PK, module_id, user_id, assessment_id unique facultatif, title, session_date, duration_minutes positif, description, created_at. Index utilisateur et module/date|
|alembic_version · 1|version_num PK, tête c4e8f1a2b3d6|
|conversation · 3 et message · 24|id PK, owner indexé, title. Messages avec conversation_id FK indexée, role, content, mode, sources|
|document · 2 et passage · 22|id PK, conversation_id FK, filename, pages, digest. Passages avec document_id FK indexée, page, excerpt, vector|

Une ligne sans user_id dans chacune de student_profile et user_preferences, aucune dans modules, assessments ou study_sessions. Compatibilité historique probable, identité et nécessité non déterminées. Ne pas attribuer automatiquement ces lignes. Les migrations 3342bcc42beb, a91d2c7f5e10, b7c1d2e3f4a5 puis c4e8f1a2b3d6 ajoutent progressivement profil et séances, propriétaires, liaison puis restauration des durées. database/init_db.py crée et marque une base neuve ou lance une mise à niveau sur base existante. D'où l'emploi exclusif de chemins temporaires pour les tests applicatifs. Le downgrade de la restauration conserve les séances, la réversibilité n'est pas complète.

**Vérification du temps.** 62 notes ont une durée nulle. Les 25 autres cumulent 1 320 minutes, correspondant aux 25 séances liées. Zéro incohérence de durée, module ou propriétaire dans la jointure par assessment_id. Toutes séances confondues, 4 020 minutes, dont 2 700 sur 49 séances sans lien. calculation_service.py additionne uniquement les séances. Ajouter encore les durées des notes donnerait à tort 5 340 minutes. assessment_service.py synchronise création et modification, study_session_service.py répercute édition et suppression. Aucun groupe répété selon utilisateur/module/titre/note/date pour les évaluations ou utilisateur/module/date/durée pour les séances. Ces contrôles ne détectent pas deux saisies sémantiquement identiques dont les champs diffèrent.

**Moyenne.** _build_module_statistics trie par date puis identifiant, calcule la moyenne simple des notes et l'évolution des deux dernières. _weighted_average somme les moyennes multipliées par coefficient, divise par les coefficients des modules évalués et arrondit à deux décimales. Aucun module évalué donne null. Les notes individuelles n'ont pas de poids distinct. statistics_service.py contrôle l'ordre des dates. Les tests valident les périodes et l'isolation, sans rapprochement de chaque pixel affiché avec les données réelles.

### Intelligence artificielle

Dans app/ml, preprocessing/data_preprocessor.py prépare les variables, training entraîne et prediction/ml_service.py orchestre statut, sérialisation joblib par compte et inférence. Trois fichiers joblib ont été observés. Leur simple présence ne garantit ni fraîcheur ni validité. Les artefacts réels n'ont pas été désérialisés pour l'audit. Les tests ont entraîné et relu des modèles isolés. Les routes ai sont consommées via AiApiService et FastApiAiInsightsRepository.

|Modèle|Variables, apprentissage et résultat|Ce que les preuves permettent de conclure|
|---|---|---|
|Arbre local|Moyenne, tendance, minutes, nombre de notes, écart-type. Dès trois modules évalués et deux classes. Profondeur 4. Priorité HIGH si moyenne inférieure à 10 ou tendance au plus −3, MEDIUM si moyenne inférieure à 12 ou baisse, LOW sinon.|Classe, explication et importances. Les étiquettes viennent des mêmes caractéristiques. L'accord avec les règles sur entraînement ne mesure pas une prédiction indépendante d'échec.|
|Arbre partagé OULAD|En l'absence d'arbre personnel, moyenne des deux premières notes, seuil 14,25/20, signal de révision. Arbre de profondeur 1, classes équilibrées, 12 575 exemples d'entraînement.|Réentraînement en mémoire par scripts/train_oulad_first_two_tree.py sur dataset reproduisant exactement le JSON. Test 2014J, 6 821 exemples, 6 628 étudiants exclus du train. Exactitude équilibrée 64,96 % contre 53,60 % pour seuil 10. Précision échec 37,93 %, rappel 51,19 %, 707 vrais positifs et 1 157 faux positifs. Ne pas présenter comme diagnostic individuel.|
|Régression locale|Rang de la prochaine évaluation, dernière note et moyenne antérieure. Quatre transitions au minimum et séparation chronologique possible. Validation sur dernières dates, MAE et RMSE. Deux notes minimum à l'inférence et sortie bornée sur 20.|test_ai.py vérifie l'exclusion du futur, l'indisponibilité et la relecture. Peu de transitions par personne, mesurer l'erreur par rapport à la dernière note et à la moyenne avant de privilégier le modèle personnel.|
|Régression partagée|Repli oulad_next_grade.json, trois mêmes variables et coefficients exportés. 78 105 exemples d'entraînement déclarés.|Métadonnées seules, 19 668 exemples de test sur 3 338 étudiants, MAE 2,55 contre 2,98 pour la référence. Pas de reproduction indépendante de ce chiffre.|
|K-Means|Cinq variables de l'arbre local standardisées par StandardScaler. Trois groupes par défaut, modules avec historique suffisant et observations distinctes. Interprétation des centroïdes.|Silhouette si calculable. Groupes descriptifs, stabilité à évaluer sur plusieurs initialisations et tailles. En cas d'insuffisance, explication plutôt que classe inventée.|

recommendation_service.py applique des conditions de moyenne et tendance. Les conseils sont personnalisés par données et règles. Le LLM intervient dans le chat. Aucun apprentissage continu à partir des retours étudiant n'est démontré.

### Assistant et RAG

Le parcours va de main.dart et AssistantChatSheet à chat_repository.dart puis api/chat.py. Les fils sont associés au propriétaire. Les questions de 1 à 2 000 caractères sont routées en modes auto, general, student, document ou hybrid. chat_academic.py produit les réponses privées depuis la base. Le mode général peut reprendre huit messages avec texte tronqué. Le stockage conserve jusqu'à 120 messages par fil.

chat_documents.py accepte PDF texte, DOCX, PPTX, XLSX, TXT et CSV. Limites de 5 Mio, 100 sections et 180 passages. Fenêtres de 180 mots avec pas de 145 et plafond de 3 200 caractères. HashingVectorizer utilise des n-grammes de caractères 3 à 5, 131 072 dimensions et normalisation L2. Les vecteurs creux sont sérialisés dans passage.vector. Recherche par produit scalaire et bonus de termes, seuil 0,13 et quatre résultats maximum. Un résumé échantillonne jusqu'à douze passages, avec risque d'omettre une section.

**RAG lexical réel, génération conditionnelle.** Avec autorisation documentaire distante, le contexte inclut des extraits limités à 1 700 caractères et des consignes de citation. chat_provider.py appelle Gemini. Hors envoi distant, l'application peut afficher des extraits. _sources filtre les références. Une question hors sujet sur le PDF a donné zéro source. Ce cas ne mesure pas le taux d'hallucination. Les paraphrases, acronymes, langues mixtes et documents scannés restent difficiles. Sans appel réel, coût et qualité du LLM inconnus. Voir [sécurité](SECURITY_AUDIT.md) pour confidentialité et instructions dans les documents.

## D. Interfaces

[La matrice UI/UX](UI_UX_AUDIT.md) couvre les écrans, la navigation et les composants transversaux. Les points les mieux étayés sont les états du tableau de bord, les formulaires d'authentification et la conservation des onglets. Aucun appareil ADB lors de la vérification.

## E. Registre des anomalies et risques

|ID|Description|Fichier|Gravité|Reproduction ou contrôle|Impact|Correction proposée|
|---|---|---|---|---|---|---|
|B1|PATCH web refusé en prévalidation|app/main.py, api/chat.py|Faible|OPTIONS 400 pour origine locale et PATCH, PATCH direct 200|Clients web tiers, Flutter emploie PUT|Aligner CORS et contrat|
|B2|Calcul IA répété, confirmé dans le code|fast_api_ai_insights_repository.dart, ml_service.py|Moyenne|Suivre fetchInsights puis get_ai_insights qui recalcule statut, arbre et groupes|Travail redondant, impact non chronométré|Retourner un instantané agrégé ou mutualiser les résultats|
|B3|Cache possiblement périmé après mutation|api_client.dart, session_read_cache.dart|Moyenne|Scénario à tester, lire puis modifier et couper avant relecture|Ancienne donnée potentiellement affichée|Invalider les GET dépendants, dater le cache|
|B4|Deux lignes sans compte|student_profile, user_preferences, migration a91d2c7f5e10|Faible|COUNT avec user_id IS NULL|Ambiguïté de reprise, aucune fuite constatée|Qualifier les données avant toute décision|
|B5|Sauvegardes versionnées|backend/learning.db.*.db|Élevée|git ls-files et comptages en lecture seule|Confidentialité de deux profils à qualifier|Isoler archives et contrôler historique avec accord|
|B6|URL par défaut inadaptée au téléphone physique|api_config.dart|Élevée si diffusion sans configuration|Examiner compilation sans API_BASE_URL, non reproduit sur appareil|API potentiellement inaccessible et HTTP en clair|Environnement HTTPS explicite et contrôle release|
|B7|Lien séance/évaluation non composé avec propriétaire|models/study_session.py|Moyenne|Inspection des FK, aucune anomalie réelle trouvée|Intégrité dépendante du service|Renforcer contrainte et tests de migration|

La gravité classe l'impact potentiel. B1 est reproduit en HTTP. B2 décrit le chemin d'exécution. B3, B6 et B7 sont des risques à valider. Les autres constats sont des observations sur les données et le dépôt. Voir aussi [SECURITY_AUDIT.md](SECURITY_AUDIT.md).

## F. Tests et performances

[Journal complet](TEST_REPORT.md). Sur un compte synthétique avec un module, première série TestClient, tableau de bord 13,6 ms, statistiques 8,7 ms, recommandations 7,5 ms et insights 14,6 ms. Ces durées uniques ne représentent ni le réseau du téléphone ni une charge réelle. L'APK debug existant pèse 99 010 082 octets, environ 94,4 Mio. Sa correspondance avec les sources actuelles n'est pas établie. Aucune mesure Profile ou Release.

- calculation_service utilise selectinload pour les deux collections, ce qui réduit les lectures par module. Les agrégations et tris Python demeurent en mémoire. Vérifier plans SQLite et nombre de requêtes avant de créer un index composite supplémentaire sur les évaluations.
- Les statistiques font deux à trois appels successifs, les insights quatre. Les délais applicatifs sont de 15 s par défaut, 95 s pour certaines requêtes de chat, 45 s configurables par défaut côté fournisseur. Les délais cumulés et la latence LAN peuvent expliquer une attente. Aucun lien causal avec un ralentissement précis sur téléphone n'est établi.
- MotionIndexedStack conserve les sous-arbres. Mesurer initialisation, rebuilds, listes et consommation mémoire avec DevTools en Profile. Contrôler conversion PDF, décodage, graphiques et réécriture du cache sécurisé pouvant contenir 20 entrées ou 200 000 caractères. Côté chat, chargement et désérialisation des passages de la conversation avant classement. Profiler avant déplacement vers isolate ou modification du stockage.

## G et H. Besoins et feuille de route

[DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md) détaille effort, dépendances et critères. Priorité à la distribution sûre puis à la répétition Android. Les ajouts les plus utiles sont un simulateur de moyenne, une planification de révision appuyée sur les rappels et une évaluation reproductible des modèles et de la recherche.

## I. Verdict

- **Bout en bout** vérifié pour inscription et création/lecture d'un module depuis les services Flutter. Recette Android intégrale encore ouverte.
- **Les fonctions abouties dans le périmètre testé** comprennent le CRUD académique, la pondération, le suivi des séances, les statistiques, les conseils à règles, le profil et les préférences, l'export local et la recherche de passages.
- **Les points partiels ou non vérifiés** concernent la restauration native, les notifications, la synchronisation hors ligne, la robustesse documentaire et la génération distante. Aucun flux métier principal identifié comme fictif.
- **ML et assistant** opérationnels sur leurs chemins locaux testés. Validité prédictive individuelle insuffisamment démontrée. RAG lexical avec génération optionnelle.
- **Jury** envisageable après répétition sur appareil, avec données synthétiques et scénario local de secours. **Usage réel public** déconseillé avant résolution des risques P0, validation des sessions et essais de livraison.
- **Prochaine décision** autoriser séparément les corrections. Aucun fichier source ni schéma réel n'a été corrigé pendant cette mission.
