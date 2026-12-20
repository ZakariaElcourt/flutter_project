# 02 · Connexion et inscription côté FastAPI

**AI Learning Dashboard · Guide de soutenance ENIAD**  
[Revoir la partie frontend](01_LOGIN_INSCRIPTION_FRONTEND.md)

## 1. Rôle du serveur

FastAPI reçoit les données JSON de Flutter, contrôle leur validité, crée le compte ou vérifie le mot de passe, puis signe un jeton d’accès. Pour les requêtes suivantes, le serveur vérifie le jeton et retrouve l’utilisateur dans SQLite.

| Route | Fonction Python | Entrée | Réponse de succès |
|---|---|---|---|
| `POST /auth/register` | `register()` | Nom complet, e-mail, mot de passe | 201, jeton et utilisateur |
| `POST /auth/login` | `login()` | E-mail et mot de passe | 200, jeton et utilisateur |
| `GET /auth/me` | `read_current_user()` | En-tête Authorization avec le jeton | 200, utilisateur courant |

Les [routes](../backend/app/api/auth.py) utilisent un routeur préfixé par `/auth`. Les deux premières sont publiques. La troisième utilise `Depends(get_current_user)`. FastAPI exécute cette dépendance avant d’appeler la fonction de la route.

## 2. Fichiers à ouvrir dans l’ordre

| Fichier | Responsabilité |
|---|---|
| [app/api/auth.py](../backend/app/api/auth.py) | Définir les routes, construire les réponses et traduire les erreurs métier en codes HTTP |
| [app/schemas/auth.py](../backend/app/schemas/auth.py) | Valider les entrées avec Pydantic et limiter les champs renvoyés |
| [app/services/auth_service.py](../backend/app/services/auth_service.py) | Normaliser l’e-mail, créer le compte et vérifier les identifiants |
| [app/core/security.py](../backend/app/core/security.py) | Hacher les mots de passe, signer et vérifier les jetons |
| [app/models/user.py](../backend/app/models/user.py) | Décrire la table SQLAlchemy users et l’unicité de l’adresse |
| [app/database/connection.py](../backend/app/database/connection.py) | Fournir la session SQLAlchemy grâce à `get_db()` |
| [app/core/config.py](../backend/app/core/config.py) | Charger les réglages du jeton, notamment sa durée de vie |

**Différence à expliquer au jury.** Un schéma Pydantic définit la forme des données échangées. Un modèle SQLAlchemy représente les données persistées. Le schéma de réponse ne contient donc pas tous les champs de la table.

## 3. Inscription et validation

Exemple fictif de corps JSON envoyé à `POST /auth/register`.

```json
{
  "full_name": "Salma Exemple",
  "email": "Salma@Example.com",
  "password": "Exemple-Demo-2026!"
}
```

### Étape A · Pydantic vérifie la requête

- `EmailRequest.normalize_email()` retire les espaces extérieurs et normalise la casse avant validation par `EmailStr`. L’adresse de l’exemple devient `salma@example.com`.
- `RegistrationRequest` exige un nom complet de 1 à 255 caractères après suppression des espaces extérieurs et un mot de passe de 12 à 128 caractères.
- `LoginRequest` accepte un mot de passe de 1 à 128 caractères. Cette différence concerne les règles d’entrée. Elle ne garantit évidemment pas que le mot de passe sera accepté.

Une requête invalide produit une réponse HTTP 422 avant la création du compte. Cette validation s’applique aussi lorsqu’un client contacte directement l’API sans passer par Flutter.

### Étape B · register_user() ouvre une transaction logique

Dans le [service d’authentification](../backend/app/services/auth_service.py), les opérations se déroulent dans cet ordre.

| Ordre | Opération | Pourquoi elle est nécessaire |
|---|---|---|
| 1 | `normalize_email()` puis recherche de `User.id` | Repérer un compte portant déjà cette adresse normalisée |
| 2 | `hash_password(password)` | Produire la valeur à stocker dans `hashed_password` |
| 3 | `db.add(user)` puis `db.flush()` | Insérer le compte actif et obtenir son identifiant |
| 4 | Création de `StudentProfile` puis second `flush()` | Relier le nom et l’e-mail au compte et obtenir l’identifiant du profil |
| 5 | Création de `UserPreferences` | Initialiser le thème système, les notifications activées et la langue française |
| 6 | `db.commit()` puis `db.refresh(user)` | Confirmer l’ensemble des écritures puis relire l’utilisateur |

```text
User
  id ────────────► StudentProfile.user_id
  id ────────────► UserPreferences.user_id
StudentProfile
  id ────────────► UserPreferences.profile_id
```

**Pourquoi deux flush et un seul commit ?** Les identifiants sont nécessaires pour créer les relations avant de valider l’ensemble. En cas d’exception `IntegrityError`, le service appelle `rollback()` et la route renvoie 409. Le code actuel traduit toute erreur d’intégrité de ce bloc en conflit d’adresse. La colonne e-mail possède également une contrainte d’unicité.

### Étape C · Réponse d’inscription

`_token_response(user)` construit une réponse `AccessTokenResponse`. La route renvoie 201. Le client Flutter choisit de revenir à la connexion et ne conserve pas le jeton d’inscription. Le compte créé reste bien enregistré dans SQLite.

## 4. Connexion et vérification du mot de passe

Exemple de requête à `POST /auth/login` pour le même compte fictif.

```json
{
  "email": "salma@example.com",
  "password": "Exemple-Demo-2026!"
}
```

1. `login()` reçoit un `LoginRequest` validé et une session de base de données injectée par FastAPI.
2. `authenticate_user()` recherche le compte à partir de l’adresse normalisée.
3. `verify_login_password()` compare la saisie à l’empreinte du mot de passe. Le projet utilise `PasswordHash.recommended()` de pwdlib avec la dépendance Argon2 déclarée dans [requirements.txt](../backend/requirements.txt).
4. Si l’adresse est inconnue, la fonction effectue aussi une vérification sur une empreinte factice afin de réduire les différences de traitement. Le même message 401 est utilisé pour une adresse inconnue ou un mot de passe incorrect.
5. Si le mot de passe est correct mais que le compte est désactivé, la route refuse la connexion avec 403. Pour un compte actif, elle renvoie 200 et un nouveau jeton.

**Hachage et JWT ont deux rôles différents.** Le hachage sert à vérifier le mot de passe à partir de son empreinte. Le JWT permet ensuite de présenter une preuve de session à l’API sans renvoyer le mot de passe à chaque demande.

## 5. Réponse et contenu du JWT

Exemple de réponse simplifiée avec un jeton fictif et la durée par défaut.

```json
{
  "access_token": "<jeton-fictif>",
  "token_type": "bearer",
  "expires_in": 1800,
  "user": {
    "id": 7,
    "email": "salma@example.com",
    "is_active": true,
    "created_at": "2026-05-01T09:00:00Z",
    "updated_at": "2026-05-01T09:00:00Z"
  }
}
```

`UserResponse` expose l’identifiant, l’adresse, l’état du compte et les dates. Le nom complet appartient au profil étudiant. Le mot de passe et son empreinte sont exclus de la réponse.

Dans [create_access_token()](../backend/app/core/security.py), le serveur signe le JWT avec HS256 et une clé conservée côté serveur.

| Champ du jeton | Signification |
|---|---|
| `sub` | Identifiant utilisateur sous forme de chaîne, par exemple « 7 » |
| `iat` | Instant d’émission |
| `exp` | Instant d’expiration |
| `type` | Valeur attendue `access` |

La durée par défaut est de 30 minutes. Elle dépend de `JWT_ACCESS_TOKEN_EXPIRE_MINUTES`. Le champ `expires_in` est exprimé en secondes. La signature permet de contrôler l’intégrité du jeton. Son contenu reste lisible. Pour la démonstration, masquer les jetons réels et ne jamais ouvrir le fichier de secrets devant le jury.

## 6. Comment FastAPI reconnaît-il l’étudiant ensuite ?

Flutter demande par exemple `GET /auth/me` avec cet en-tête fictif.

```http
Authorization: Bearer <jeton-fictif>
```

```mermaid
flowchart TD
    A[Requête protégée] --> B{Jeton Bearer présent ?}
    B -->|Non| C[401]
    B -->|Oui| D{Signature, expiration et champs valides ?}
    D -->|Non| C
    D -->|Oui| E[Extraire sub et retrouver User]
    E --> F{Compte existant ?}
    F -->|Non| C
    F -->|Oui| G{Compte actif ?}
    G -->|Non| H[403]
    G -->|Oui| I[Injecter User dans la route]
```

`verify_token()` vérifie la signature, l’expiration, les champs requis et le type du jeton. `get_current_user()` charge ensuite le compte avec `db.get(User, user_id)`. Pour une route métier, il faut encore limiter la requête aux données de cet utilisateur. Les [routes des modules](../backend/app/api/modules.py) transmettent par exemple `user.id` au service.

**Limites actuelles.** Les routes d’authentification ne proposent ni renouvellement automatique ni révocation individuelle du JWT. La déconnexion Flutter supprime la session locale. Une copie du jeton peut rester valable jusqu’à son expiration si le compte reste actif. Le cache hors ligne ne peut pas confirmer en temps réel que le serveur accepte toujours le jeton.

## 7. Codes HTTP à mémoriser

| Code | Exemple dans ce projet |
|---|---|
| 200 | Connexion acceptée ou utilisateur courant retrouvé |
| 201 | Compte, profil et préférences créés |
| 401 | Identifiants incorrects ou jeton absent, expiré ou invalide |
| 403 | Compte désactivé |
| 409 | Adresse déjà enregistrée lors de l’inscription |
| 422 | Adresse invalide, nom vide ou longueur du mot de passe incorrecte |

Si le serveur est arrêté, Flutter peut recevoir une erreur de connexion ou un dépassement de délai sans aucun code HTTP. Ce cas se distingue d’une réponse 401 effectivement envoyée par FastAPI.

## 8. Démonstration devant le jury

Sur une instance de test isolée, ouvrir la documentation interactive FastAPI si elle est activée. Créer un compte fictif, répéter l’inscription avec la même adresse pour observer 409, puis tester la connexion. Appeler /auth/me sans jeton puis avec le jeton de test. Montrer la différence entre 401 et 200 en masquant le jeton.

> « FastAPI valide les champs avec Pydantic. SQLAlchemy enregistre le compte, le profil et les préférences dans une même transaction. À la connexion, le serveur compare le mot de passe à son empreinte puis signe un JWT. Les routes protégées utilisent get_current_user pour retrouver le compte actif. Chaque service limite ensuite les données à cet utilisateur. »

**Tests à montrer** — [test_auth_registration.py](../backend/tests/test_auth_registration.py) pour la validation et la création du profil, [test_calculations.py](../backend/tests/test_calculations.py) pour l’isolation des calculs entre comptes.
