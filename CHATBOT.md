# Assistant pédagogique Gemini et RAG

Le client Flutter envoie le JWT à FastAPI. Le backend vérifie le propriétaire de la conversation et garde l’historique, les documents et l’index dans une base séparée (`learning.chat.sqlite3` par défaut, configurable par `CHAT_DB_PATH`). L’assistant n’écrit pas dans les tables de notes ou de séances. Le démarrage FastAPI et le lancement Android sont décrits dans [README.md](README.md).

## Modes et confidentialité

| Mode | Fonctionnement |
|---|---|
| **Auto** | Choisit le mode à partir de la question et du contexte disponible. Si l’intention est ambiguë, sélectionner explicitement le mode approprié. |
| **Données étudiantes / hybride** | Calcule localement à partir du compte authentifié et, en hybride, des passages pertinents. Les chiffres académiques et ce contexte ne partent pas vers Google. |
| **Document** | Extrait et indexe localement le texte, classe les passages et fournit des sources. Par défaut, les passages sont lus et restitués sans être envoyés à Gemini. Avec `CHAT_ALLOW_REMOTE_DOCUMENTS=1`, les passages sélectionnés peuvent être envoyés au fournisseur si la demande n’est pas reconnue comme privée. Activer cette option exclusivement pour des documents non confidentiels dont l’envoi est autorisé. |
| **Général** | Gemini peut recevoir la question et les derniers échanges du même mode. Ne pas saisir de mots de passe, d’informations personnelles ou de documents confidentiels : le routage n’est pas un outil d’anonymisation. |

La clé se configure uniquement côté serveur dans le `.env` local sous `API_GEMINI` (alternative `GEMINI_API_KEY`). `GEMINI_MODEL` sélectionne le modèle; valeur par défaut `gemini-3.1-flash-lite`. Par défaut : température 0,2 et plafond de 1 024 tokens de sortie. Aucun réessai automatique; une réponse tronquée est signalée. Un échec documentaire peut déboucher sur l’affichage d’extraits trouvés, pas sur une citation fabriquée. Le backend démarre sans clé; le mode général nécessite un fournisseur configuré et joignable.

## Documents et citations

PDF texte, DOCX, TXT/CSV UTF-8, XLSX, PPTX; cinq documents par conversation, cinq Mio par fichier. L’index lexical est local (n-grammes de caractères hachés et classement de passages), sans ChromaDB ni modèle d’embeddings. Pas d’OCR : le texte d’un PDF scanné doit être rendu sélectionnable au préalable. L’indexation est synchrone; un résumé long ne couvre pas nécessairement chaque ligne. Une citation pointe la source et le passage : il faut encore vérifier que le passage appuie bien l’affirmation. Le texte des réponses académiques locales est principalement en français.

Routes sous le préfixe API : `/chat/conversations`, ses sous-routes `/messages` et `/documents`. Code : `app/api/chat.py`, `app/services/chat_*` et `lib/screens/assistant_chat_sheet.dart`.

## Démo sans appel réel

1. Laisser `CHAT_ALLOW_REMOTE_DOCUMENTS=0` et démarrer FastAPI puis Flutter.
2. Créer une conversation, importer un TXT synthétique contenant « Le projet Orion coûte 70 euros », choisir Document et poser « Combien coûte Orion ? ». Ouvrir la citation.
3. Poser « Qui est le fondateur d’Orion selon le document ? ». S’il n’est pas mentionné, l’assistant indique l’absence au lieu d’inventer.
4. En mode étudiant, demander « Quelle est ma moyenne ? » avec un compte de démo. Aucun appel Gemini n’est nécessaire pour ce parcours. « Pourquoi le ciel est-il bleu ? » en mode général nécessite Gemini : ne pas l’utiliser dans une démo strictement hors ligne.

## Vérifications antérieures

Le 13 décembre, trois appels explicitement autorisés sur Orion ont confirmé les deux formulations du prix (70 € avec citation), le passage en général sans extrait pour le ciel bleu, et une réponse locale sans appel pour le fondateur absent. Le fonctionnement du chatbot sur Android a ensuite été confirmé. La stabilisation du rendu n’a exécuté **aucun nouvel appel Gemini réel** et ne modifie pas le RAG. Les tests du chat simulent le transport et utilisent des sources synthétiques.
