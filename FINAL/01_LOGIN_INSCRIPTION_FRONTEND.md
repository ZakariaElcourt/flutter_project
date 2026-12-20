# 01 · Connexion et inscription côté Flutter

**AI Learning Dashboard · Guide de soutenance ENIAD**  
[Lire la partie backend](02_LOGIN_INSCRIPTION_BACKEND.md)

## 1. Ce que voit l’étudiant

À la première ouverture, l’application affiche la connexion. L’étudiant peut créer un compte avec son nom complet, son adresse e-mail et son mot de passe. Après confirmation de l’inscription, il revient à la connexion. Une fois ses identifiants acceptés, il accède au tableau de bord.

**La distinction à retenir** est qu’une inscription réussie crée un compte. Dans cette application, seule la connexion enregistre le jeton qui permettra de retrouver la session.

## 2. Où se trouve chaque responsabilité ?

Tous les liens ouvrent le code du projet. Pour expliquer le parcours au jury, suivre les fichiers dans cet ordre.

| Fichier | Rôle | Fonctions à montrer |
|---|---|---|
| [login_screen.dart](../frontend/ai_learning_dashboard/lib/screens/login_screen.dart) | Saisie des identifiants | `build()`, `_submit()`, `_openRegister()`, `dispose()` |
| [register_screen.dart](../frontend/ai_learning_dashboard/lib/screens/register_screen.dart) | Création du compte | `build()`, `_submit()`, `dispose()` |
| [auth_controller.dart](../frontend/ai_learning_dashboard/lib/controllers/auth_controller.dart) | État de la session et coordination | `initialize()`, `register()`, `login()`, `_authenticate()`, `logout()` |
| [auth_service.dart](../frontend/ai_learning_dashboard/lib/data/services/auth_service.dart) | Construction des requêtes et conversion des réponses | `register()`, `login()`, `me()` |
| [api_client.dart](../frontend/ai_learning_dashboard/lib/core/network/api_client.dart) | Transport HTTP, en-têtes, erreurs et cache | `post()`, `get()`, `setAuthToken()`, `_buildHeaders()` |
| [auth_models.dart](../frontend/ai_learning_dashboard/lib/models/api/auth_models.dart) | Conversion du JSON en objets Dart | `AccessTokenResponseModel.fromJson()`, `AuthUserModel.fromJson()` |
| [token_storage.dart](../frontend/ai_learning_dashboard/lib/services/token_storage.dart) | Persistance du jeton sur l’appareil | `writeToken()`, `readToken()`, `deleteToken()` |
| [main.dart](../frontend/ai_learning_dashboard/lib/main.dart#L220) | Sélection de l’écran selon la session | `_handleAuthChanged()`, `build()` |

## 3. Comment fonctionne un formulaire Flutter ?

Les deux écrans sont des `StatefulWidget`. Le formulaire peut changer pendant la saisie, par exemple lorsque l’étudiant affiche ou masque son mot de passe.

- `GlobalKey<FormState>` donne accès à l’état du formulaire. L’appel à `validate()` lance les fonctions de validation de tous les champs.
- Les `TextEditingController` donnent accès au texte saisi avec `.text`. Chaque écran libère les siens dans `dispose()`.
- `_obscurePassword` contrôle le masquage visuel. Le bouton en forme d’œil modifie cette variable avec `setState()`.
- `ListenableBuilder` écoute `AuthController`. Quand celui-ci appelle `notifyListeners()`, Flutter réévalue les éléments concernés, notamment l’indicateur d’attente et le message d’erreur.
- `StudyAuthFrame` fournit une présentation commune aux deux formulaires. Les libellés proviennent des traductions accessibles via `context.l10n`.

| Champ | Validation à la connexion | Validation à l’inscription |
|---|---|---|
| Nom complet | Aucun champ | Obligatoire après suppression des espaces extérieurs |
| Adresse e-mail | Texte non vide contenant @ | Expression régulière exigeant une adresse avec @ et un point après le domaine principal |
| Mot de passe | Non vide | De 12 à 128 caractères |

Le serveur valide ensuite les données avec ses propres schémas. Les écrans retirent les espaces extérieurs du nom et de l’adresse. Ils transmettent le mot de passe tel qu’il a été saisi.

## 4. Inscription, du bouton au retour à la connexion

1. Dans `LoginScreen`, la fonction `_openRegister()` ouvre `RegisterScreen` avec `Navigator.push()`. Les deux écrans partagent le même contrôleur d’authentification.
2. Dans [RegisterScreen._submit()](../frontend/ai_learning_dashboard/lib/screens/register_screen.dart#L32), l’envoi s’arrête si une requête est déjà en cours ou si le formulaire est invalide. `unfocus()` ferme le clavier.
3. `AuthController.register()` active `_isSubmitting`, efface l’erreur précédente et notifie l’interface.
4. `AuthService.register()` transforme le champ Dart `fullName` en clé JSON `full_name` et envoie `POST /auth/register`.
5. FastAPI renvoie HTTP 201 avec le compte et un jeton. Le service décode la réponse. Le contrôleur appelle ensuite `_clearSession()` et place le statut à `unauthenticated`. Il ne sauvegarde pas ce jeton.
6. Si l’écran existe toujours après l’attente, `mounted` vaut vrai. Flutter termine le remplissage automatique, revient à la première route avec `popUntil()` et affiche la confirmation dans une `SnackBar`.
7. En cas d’échec, l’erreur reste visible dans le formulaire. Le bloc `finally` libère le bouton même si l’appel a échoué.

**Question du jury — Pourquoi vérifier mounted ?** Pendant l’attente de la réponse, l’utilisateur peut quitter l’écran. Cette vérification évite d’utiliser un contexte Flutter qui n’est plus actif.

## 5. Connexion, de la saisie au Dashboard

```mermaid
sequenceDiagram
    actor E as Étudiant
    participant L as LoginScreen
    participant C as AuthController
    participant S as AuthService et ApiClient
    participant F as FastAPI
    participant T as SecureTokenStorage
    E->>L: Appuyer sur Se connecter
    L->>L: Valider les champs
    L->>C: login(email, password)
    C->>S: _authenticate lance la requête
    S->>F: POST /auth/login
    alt Identifiants acceptés
        F-->>S: 200 avec jeton et utilisateur
        S-->>C: AccessTokenResponseModel
        C->>T: writeToken(accessToken)
        C->>S: setAuthToken et cacheCurrentUser
        C-->>L: authenticated et notification
        Note over L,C: main.dart affiche la navigation et le Dashboard
    else Identifiants refusés ou serveur inaccessible
        S-->>C: ApiException
        C-->>L: Message et fin de la soumission
    end
```

### Les lignes importantes à expliquer

Extrait de [AuthController._authenticate()](../frontend/ai_learning_dashboard/lib/controllers/auth_controller.dart#L110).

```dart
final result = await request();
await _tokenStorage.writeToken(result.accessToken);
_apiClient.setAuthToken(result.accessToken);
await _apiClient.cacheCurrentUser(result.user.toJson());
_user = result.user;
_status = AuthStatus.authenticated;
```

| Instruction | Effet concret |
|---|---|
| `await request()` | Attend la réponse de FastAPI sans bloquer l’interface |
| `writeToken` | Conserve le jeton entre deux ouvertures via FlutterSecureStorage, sous la clé `jwt_access_token` |
| `setAuthToken` | Rend le jeton disponible au client HTTP pour les requêtes protégées |
| `cacheCurrentUser` | Enregistre les données utilisateur associées à la session pour une éventuelle relecture |
| `_user` et `_status` | Gardent l’utilisateur en mémoire et déclenchent le changement d’écran après notification |

Le formulaire de connexion ne pousse pas directement le Dashboard dans la pile de navigation. La racine de l’application écoute le contrôleur et choisit l’écran correspondant au statut. Cette organisation permet aussi de réagir à l’expiration de la session.

## 6. Démarrage, hors ligne et déconnexion

Au lancement, [initialize()](../frontend/ai_learning_dashboard/lib/controllers/auth_controller.dart#L37) lit le jeton enregistré. S’il existe, le contrôleur le place dans le client HTTP puis demande `GET /auth/me`.

| Statut | Écran et situation |
|---|---|
| `loading` | Vérification de la session en cours |
| `unauthenticated` | Connexion après absence de jeton, déconnexion ou rejet de la session |
| `authenticated` | Navigation principale. Les préférences du compte sont chargées |
| `error` | Vérification impossible, avec possibilité de réessayer |

**Si FastAPI est arrêté**, un nouveau login échoue. Une ancienne session peut être restaurée si le jeton et la réponse utilisateur correspondante sont disponibles. En cas de coupure ou de délai dépassé, le [cache de session](../frontend/ai_learning_dashboard/lib/core/network/session_read_cache.dart) peut restituer certaines lectures. Cette réouverture ne vérifie pas en direct la validité du jeton. L’application ne met pas les écritures en attente.

**Si le serveur rejette le jeton**, une réponse 401 déclenche `handleUnauthorized()`. Au démarrage, `initialize()` efface aussi la session en cas de 403. Une erreur réseau et un refus du serveur ont donc des effets différents.

**Quand l’étudiant se déconnecte**, `logout()` passe par `_clearSession()`, qui retire le jeton du client, efface le cache associé et supprime le jeton du stockage sécurisé. Le statut revient à `unauthenticated`.

## 7. Démonstration et réponse orale

Sur un compte fictif, montrer successivement un mot de passe trop court, une inscription réussie, le retour à la connexion, un échec de connexion puis l’accès au Dashboard. Fermer et rouvrir l’application avant de se déconnecter pour illustrer la restauration.

> « J’utilise setState pour les interactions locales comme l’affichage du mot de passe. Pour la session partagée, AuthController hérite de ChangeNotifier. Les formulaires valident les champs, le service communique avec FastAPI et le contrôleur gère le jeton. La racine Flutter adapte la navigation à l’état de la session. »

**Tests à montrer** — [auth_test.dart](../frontend/ai_learning_dashboard/test/auth_test.dart), [auth_navigation_test.dart](../frontend/ai_learning_dashboard/test/auth_navigation_test.dart) et [api_client_test.dart](../frontend/ai_learning_dashboard/test/api_client_test.dart).
