# Assistant pédagogique RAG

## Démonstration

1. Dans `backend`, installer les dépendances avec `.\venv\Scripts\python.exe -m pip install -r requirements.txt`.
2. Dans backend/.env, définir API_GEMINI avec une clé Google AI Studio. Ne pas mettre cette clé dans Flutter ni dans Git.
3. Redémarrer le backend puis l’application Flutter. Après connexion, ouvrir la bulle de l’assistant. Créer une conversation, importer un PDF texte et poser une question qui utilise un terme du PDF. Les citations montrent le fichier, la page et le passage retrouvé.
4. Essayer « Quelle est ma moyenne ? » pour la base du compte connecté. Le serveur calcule la réponse en lecture seule et n’envoie pas ces résultats à Google. Les modules de démo existants restent disponibles.

## Flux

```
Flutter (JWT) -> FastAPI /chat -> conversation du compte
                                  |-> fichier -> extraction -> passages -> vecteurs locaux -> SQLite
                                  |-> question -> passages classés -> modèle -> réponse + références
                                  |-> compte -> calculs FastAPI existants -> résultats en lecture seule
```

L’index est vectoriel **lexical** : n-grammes de caractères hachés, puis score de similarité. Ce n’est ni un modèle d’embeddings sémantiques ni ChromaDB. L’import et l’indexation sont synchrones ; cinq fichiers maximum par conversation, cinq Mio par fichier. Formats : PDF texte, DOCX, TXT UTF-8, CSV UTF-8, XLSX et PPTX. Les sources hors PDF désignent une section, feuille ou diapositive, selon le format. Pas d’OCR. Le résumé prend des passages répartis dans le document, pas chaque ligne d’un document long. Si Gemini est indisponible, une question documentaire peut afficher les extraits réellement retrouvés plutôt qu’une réponse générée.

## Routes HTTP

- `GET/POST /chat/conversations`
- `GET/PATCH/PUT/DELETE /chat/conversations/{id}`
- `POST /chat/conversations/{id}/messages`: `question` et `mode` (auto/general/document/student/hybrid)
- `POST /chat/conversations/{id}/documents`: champ multipart `file`
- `DELETE /chat/conversations/{id}/documents/{document_id}`

## Configuration du fournisseur

Gemini est l'unique fournisseur de génération. Sa clé se lit depuis API_GEMINI (ou GEMINI_API_KEY). GEMINI_MODEL configure le modèle, par défaut gemini-3.1-flash-lite. Les variables LLM_TEMPERATURE, LLM_MAX_TOKENS et LLM_TIMEOUT restent réglables. Ollama n'est plus utilisé. Les chiffres académiques automatiques ne sont jamais envoyés à Gemini. L'envoi des extraits documentaires est désactivé par défaut ; activer CHAT_ALLOW_REMOTE_DOCUMENTS=1 seulement pour des documents dont l'envoi à Google est autorisé. Sinon, le chatbot montre des extraits retrouvés localement. La question saisie est envoyée lorsque le mode utilise Gemini.

Les conversations, messages, documents et vecteurs sont dans une base SQLite privée séparée (`learning.chat.sqlite3` par défaut selon le nom de la base académique ; surcharge via `CHAT_DB_PATH`). Pas de migration Alembic ni de modification des tables de notes. L’accès passe par JWT, puis par une vérification d’appartenance. Supprimer une conversation supprime ses sources et ses messages.

## Limites et suites

- Must have avant usage hors démo : contrôler les erreurs du fournisseur choisi et les quotas, et tester sur l’appareil de présentation.
- Should have : embeddings sémantiques, tests documentaires plus étendus, résumé de conversations longues et meilleure détection des intentions.
- Nice to have : streaming/arrêt de génération, OCR et aperçu des documents.

## Contrôles exécutés

- Pytest : 138 tests et 2 sous-tests réussis ; les 2 tests chat ont aussi été rejoués après le réglage final de la recherche.
- Flutter : analyse ciblée sans remarque ; 17 tests ciblés réussis (transport simulé pour le widget).
- Essai de génération réel sur une base isolée : PDF contenant un passage du README technique, recherche de la route de santé, avant le passage à Gemini, réponse Ollama indiquant `/health` avec citation de la page 1. Historique vérifié après redémarrage. À froid, Ollama a dépassé le délai; les vrais extraits ont été affichés à la place.
- Côté application, les chiffres du chatbot ont été comparés au tableau de bord avec lecture seule de SQLite; aucun chiffre de compte n’est inclus dans ce rapport. Aucun nouveau module, profil, séance ou note de démonstration ajouté.
- Extraction vérifiée sur de petits exemples de contrôle pour DOCX, XLSX, PPTX, TXT et CSV. Gemini et téléphone physique non testés.

### Fichiers principaux

Backend : `backend/app/api/chat.py`, `backend/app/services/chat_documents.py`, `chat_storage.py`, `chat_provider.py`, `backend/tests/test_chat.py`. Le routeur est enregistré dans `app/main.py`; pypdf est déclaré dans `requirements.txt`.

Flutter : `lib/main.dart`, `lib/screens/assistant_chat_sheet.dart`, `lib/services/chat_repository.dart`, `lib/core/network/api_client.dart` et `test/assistant_chat_test.dart`.

## Questions sur le compte connecté

Le mode Auto reconnaît les questions sur le compte. Le mode « Données étudiantes » force une réponse locale si la demande est ambiguë. Exemples : « Quel est mon profil ? », « Mes préférences », « Mes modules », « Mes notes en Vision artificielle », « Mes séances cette semaine », « Ma moyenne en Deep Learning », « Mes recommandations » ou « Mes prédictions ».

Pour filtrer : citer le nom ou le code du module et une période, par exemple « Mes notes du 2026-12-01 au 2026-12-10 ». Pour de longues listes : écrire « page 2 » dans la même conversation. « Détail de mes notes » affiche aussi les commentaires. Les résultats IA dépendent des modèles disponibles et restent des estimations ; un filtre de dates ne recalcule pas ces modèles.

Le backend lit uniquement les lignes du compte authentifié. Aucun accès aux mots de passe, clés ou autres comptes ; aucune modification des données scolaires. Les conversations elles-mêmes sont mémorisées dans la base privée du chat. Les échanges académiques et hybrides restent locaux même si l’envoi d’extraits purement documentaires à Gemini a été activé. Les réglages d’affichage stockés uniquement sur l’appareil ne font pas partie de la base côté serveur.
