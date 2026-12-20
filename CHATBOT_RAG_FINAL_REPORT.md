# Correction du chatbot Gemini et du RAG · 13 décembre 2026

## Diagnostic

L’ancienne fonction `ask` de `backend/app/api/chat.py` appliquait `mode = "document" if docs else "general"` en AUTO après la détection des demandes privées. Le bloc `mode in {"document", "hybrid"} and not reviewed` produisait alors « Je n’ai pas trouvé de passage pertinent… » avant tout appel au fournisseur. Ce chemin explique pourquoi la même salutation pouvait fonctionner avant un import et échouer juste après. Il ne permettait pas de conclure à une panne Gemini.

Deux autres causes ont été reproduites. La recherche comparait les mots de la relance seule aux extraits, même pour « Pourquoi ? ». Seul le mode général envoyait les tours précédents au modèle. Enfin, le cosinus sur les caractères pouvait faire remonter des passages sans mot significatif commun. Le bonus lexical ignorait les mots de moins de quatre caractères.

## Architecture vérifiée

- Flutter conserve le choix de mode dans `AssistantChatSheet`, initialement AUTO. `ChatRepository.send` envoie question et mode à `POST /chat/conversations/{id}/messages`, délai de 95 s, puis l’interface recharge la conversation. Le client reprend le détail HTTP. L’import multipart reste indépendant du mode.
- FastAPI vérifie le JWT et l’appartenance de la conversation par identifiant et date de création du compte. Création, liste, lecture, renommage PUT/PATCH, suppression et gestion des pièces jointes partagent cette vérification. La base SQLite du chat stocke les messages, modes, sources et passages séparément. La conversation conserve jusqu’à 120 messages.
- Les calculs étudiants interrogent la base académique via la session authentifiée. Le service local lit notamment notes, profil, modules, séances, statistiques, recommandations et résultats IA existants. Ces résultats ne sont pas transmis au modèle.
- L’import accepte PDF texte, TXT, CSV, DOCX, XLSX et PPTX. Limites conservées de cinq fichiers par conversation, 5 Mio par fichier, 100 sections et 180 passages. Le découpage par page prend 180 mots, avance de 145 et recouvre donc 35 mots, avec un plafond de 3 200 caractères.
- Le fournisseur REST utilise Google uniquement, avec la clé dans un en-tête. Le chargement de `backend/.env` et de l’environnement a confirmé une clé présente, le modèle résolu `gemini-3.1-flash-lite`, un délai de 45 s (borné entre 2 et 85 s) et l’option d’envoi documentaire activée dans le contexte inspecté. La clé reste côté serveur. `API_GEMINI` est prioritaire, avec repli sur `GEMINI_API_KEY` si vide. Aucun secret n’a été affiché. Ce constat ne vérifie ni l’environnement d’un processus déjà ouvert, ni l’accès au modèle, ni le quota réel.

## Routage et mémoire

| Cas | Résultat après correction |
|---|---|
| Bonjour, question générale sans lien avec une pièce jointe | GENERAL et Gemini, y compris après un import |
| Demande personnelle comme « Ma moyenne ? » | STUDENT et calcul local. La pagination des notes garde la priorité sur une référence à une page |
| Mention d’un document, d’un chapitre ou résumé du fichier | DOCUMENT. L’absence de preuve est signalée sans appel général de substitution |
| Demande implicite avec pièce jointe | Recherche locale. Tous les termes significatifs doivent figurer dans le meilleur extrait pour basculer en DOCUMENT |
| Demande académique et documentaire | HYBRID, données du compte et extraits locaux, aucun envoi distant |
| Relance reconnue | Reprise du dernier mode en AUTO et recherche à partir de la dernière question autonome du même contexte |
| Mode imposé | Le mode explicite prévaut sur l’inférence. La protection des questions personnelles prime sur GENERAL et garde une demande DOCUMENT personnelle en HYBRID local |

L’historique est limité à la séquence contiguë du même mode parmi les 16 derniers messages. Huit messages au plus sont transmis, chacun limité à 1 800 caractères. Une relance longue peut aussi reprendre la question initiale. Les relances documentaires exigent des preuves retrouvées et l’autorisation d’envoi. Les relances étudiantes réutilisent la requête locale sans faire reformuler les résultats privés par Gemini. Les expressions reconnues comprennent les six relances courtes demandées. « Et le deuxième chapitre ? » déclenche une recherche ciblée sur le chapitre 2.

## Recherche et synthèse

L’index conserve HashingVectorizer, caractères aux frontières de mots, n-grammes de 3 à 5, 131 072 dimensions, normalisation L2 et produit scalaire équivalent au cosinus. Aucun recalcul des vecteurs enregistrés. L’ancien score ajoutait 0,11 par terme commun, jusqu’à trois, puis filtrait à 0,13. Désormais la recherche exige au moins un terme significatif et la moitié des termes de la question, avec obligation de correspondance du chapitre demandé. Les meilleures couvertures lexicales sont départagées par cosinus, avec quatre passages maximum. Les termes courts, accents, quelques synonymes français, anglais et arabes et numéros de chapitre sont normalisés.

Les synthèses globales répartissent jusqu’à douze extraits entre fichiers puis sur leur longueur. Un fichier court conserve une place. Le modèle reçoit au plus 1 700 caractères par passage et un indicateur de couverture partielle. Les tests vérifient la présence du début et de la fin d’un long texte et celle d’un second fichier court.

### Comparaison reproductible sur corpus synthétique

Les quatre passages et huit requêtes sont dans `test_lookup`. Le critère est l’égalité exacte de la liste complète des passages attendus, y compris les listes vides.

| Variante | Listes exactes sur 8 |
|---|---:|
| Ancien moteur, bonus inclus | 4 |
| Cosinus seul, caractères 3 à 5, seuil 0,13 | 4 |
| Cosinus seul, caractères 2 à 4, seuil 0,13 | 2 |
| Cosinus seul, mots 1 à 2, seuil 0,13 | 2 |
| Correction retenue | 8 |

La question sur le prix récupérait aussi un devoir sans rapport. Les questions anglaise et arabe sur le coût ne trouvaient rien. La question sur le Japon produisait deux faux positifs. Ces quatre cas sont corrigés sur ce corpus de développement. Cette mesure ne prédit pas la qualité sur des cours réels.

## Réponse, confidentialité et erreurs

Le prompt demande une explication universitaire naturelle dans la langue de la question, distingue faits, estimations et conseils, et limite les affirmations documentaires aux extraits numérotés. Le serveur filtre les indices inexistants. Si aucun indice valide n’est fourni, il écarte la génération et montre les extraits disponibles avec un avertissement. Il n’attribue plus automatiquement toutes les sources à une réponse générée sans citation.

- Sans fichier ou sans preuve pour une demande strictement documentaire, le chatbot distingue ces deux situations. La réponse locale existe en français, anglais et arabe.
- Si l’autorisation documentaire est désactivée ou si la réponse est hybride, seuls les extraits locaux sont affichés avec les éventuels résultats académiques. Le texte des questions générales est envoyé à Gemini. Il faut éviter d’y saisir des données sensibles.
- Une erreur 400 indique une demande rejetée, 401 un échec d’authentification, 403 un accès refusé, 404 un modèle introuvable. Elles donnent une erreur de service 503 à Flutter pour ne pas confondre la session de l’étudiant avec les identifiants du fournisseur. Le quota 429 reste un 429. Indisponibilité 503, délai dépassé et réponse vide sont distingués.
- Si Gemini échoue avec des preuves disponibles, la cause et les extraits locaux restent visibles. Sans preuve en mode général, l’erreur du service remonte au client. Aucun nouvel essai payant automatique.

## Fichiers modifiés ou créés

| Fichier | Intervention |
|---|---|
| `backend/app/api/chat.py` | Sélection du contexte, historique, preuves, prompt et réponses de secours |
| `backend/app/services/chat_intent.py` | Nouveau module interne de routage, relances et messages d’absence |
| `backend/app/services/chat_documents.py` | Sélection lexicale, classement, synonymes et échantillonnage |
| `backend/app/services/chat_academic.py` | Reconnaissance des formulations personnelles et de certaines questions conceptuelles |
| `backend/app/services/chat_provider.py` | Lecture de la clé secondaire et distinction des erreurs |
| `backend/tests/test_chat_context.py` | 23 cas supplémentaires avec documents synthétiques, SQLite temporaire et doublures Gemini |
| `CHATBOT_RAG_FINAL_REPORT.md` | Présent rapport |

Aucun changement Flutter, réseau, de configuration locale, de schéma, de modèle académique ou de base réelle. Aucun déploiement.

## Validation automatisée

| Commande | Référence | Résultat |
|---|---|---|
| pytest dans le venv | 144 tests et 2 sous-tests | 167 tests et 2 sous-tests réussis |
| flutter analyze --no-pub | Aucune anomalie | Aucune anomalie |
| flutter test --no-pub | 161 tests | 161 tests réussis |

Les scénarios couvrent les salutations et questions générales avant et après import, les trois langues, les données privées, les modes imposés et hybride, la récupération directe et reformulée, les résumés, relances, absences, citations, erreurs réseau simulées, quota, séparation des comptes et retrait du consentement. La première exécution ciblée a détecté une confusion entre « page 2 » de notes et un document. Elle a été corrigée avant la suite complète.

## Limites

Le lexique et les expressions de suivi sont finis. Un sujet général qui reprend exactement les termes du cours peut encore être classé documentaire. Le choix GENERAL permet de lever cette ambiguïté pour une question non personnelle. Les calculs locaux et certains messages techniques restent principalement en français. Les relances privées peuvent répéter un résultat local. Un résumé échantillonné peut omettre un détail. Une référence valide assure l’existence du passage, sans garantir que le texte généré en déduit correctement chaque fait. Les PDF scannés nécessitent toujours une couche de texte. Aucun appel réel à Gemini ni essai Android physique effectué pendant cette correction.

## Vérification réelle sur Android, après autorisation des appels Gemini

1. Utiliser une instance de test du backend corrigé, des bases temporaires et un compte de démonstration. Conserver la configuration LAN actuelle et API_BASE_URL. Vérifier côté serveur le modèle et la présence de la clé sans afficher sa valeur.
2. En AUTO, demander « Bonjour » puis « Explique la récursivité ». Vérifier la réponse générale, puis « Donne-moi un exemple » et « Traduis ta réponse en anglais ».
3. Importer un TXT synthétique contenant « Chapitre 2. Le coût du projet Orion est de 70 euros. » Demander « Quel est le prix du projet Orion ? », puis « Et le deuxième chapitre ? ». Ouvrir la source et comparer le montant.
4. Dans le même fil, demander « Pourquoi le ciel est-il bleu ? » puis « Quelle est la capitale du Japon selon le document ? ». Attendre une réponse générale puis une absence documentaire sans citation inventée.
5. Vérifier « Ma moyenne ? » sur le compte de démonstration et comparer avec le tableau de bord. Demander ensuite « Ma moyenne et le prix du projet Orion du cours ? ». Vérifier que la réponse hybride reste locale.
6. Sur une instance de test sans autorisation documentaire, vérifier que seuls des extraits locaux sont renvoyés. N’activer l’envoi que pour le fichier synthétique autorisé. Comparer avec une synthèse générée et vérifier les citations. Ne pas provoquer volontairement de dépassement de quota.
7. Changer de compte et confirmer que le fil et les documents restent privés. Aucun changement de pare-feu, DNS ou ADB n’est requis par cette correction.
