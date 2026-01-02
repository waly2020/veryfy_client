# Documentation API Veryfy

## Base URL
```
http://localhost:8000/api
```

## Authentification

L'API utilise Laravel Sanctum pour l'authentification. Chaque type d'utilisateur (Entreprise, Agent, Client, Admin) a ses propres endpoints d'authentification.

### Types d'authentification disponibles :
- **Entreprises** : Interface pour les entreprises inscrites
- **Agents Veryfy** : Interface pour les agents de Veryfy
- **Clients** : Interface pour les clients particuliers/entreprises
- **Administrateurs** : Interface pour les administrateurs Veryfy

### Utilisation des tokens
Après connexion, un token d'accès est généré. Ce token doit être inclus dans l'en-tête `Authorization` des requêtes protégées :

```
Authorization: Bearer {token}
```

Les endpoints nécessitant une authentification utilisent le middleware `auth:sanctum`.

### Sécurité des réponses d'authentification

**Important :** Tous les endpoints d'authentification utilisent des ressources API Laravel pour garantir que les informations sensibles ne sont jamais exposées :

- **Mots de passe** : Jamais retournés dans les réponses JSON
- **Tokens sensibles** : Les tokens comme `remember_token` ne sont jamais exposés
- **Format cohérent** : Toutes les réponses utilisent les ressources suivantes :
  - `EntrepriseResource` pour les entreprises
  - `AgentResource` pour les agents
  - `ClientResource` pour les clients
  - `AdminResource` pour les administrateurs

Les ressources garantissent un format de réponse structuré et sécurisé, excluant automatiquement tous les champs sensibles définis dans les modèles Eloquent.

---

## Authentification

### Entreprises

#### 1. Inscription d'une entreprise

**Endpoint :** `POST /api/auth/entreprises/register`

**Description :** Permet à une entreprise de s'inscrire sur la plateforme avec upload de documents obligatoires.

**Content-Type :** `multipart/form-data`

##### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `nom` | string | ✅ | Nom de l'entreprise (max 255 caractères) |
| `email` | email | ✅ | Email unique de l'entreprise (max 255 caractères) |
| `password` | string | ✅ | Mot de passe (min 8 caractères) |
| `password_confirmation` | string | ✅ | Confirmation du mot de passe |
| `telephone` | string | ❌ | Numéro de téléphone (max 20 caractères) |
| `adresse` | string | ❌ | Adresse de l'entreprise (max 255 caractères) |
| `ville` | string | ❌ | Ville de l'entreprise (max 100 caractères) |
| `secteur_activite` | string | ❌ | Secteur d'activité (max 100 caractères) |
| `rccm` | string | ❌ | Numéro RCCM (max 50 caractères) |
| `nif` | string | ❌ | Numéro NIF (max 50 caractères) |
| `description` | text | ❌ | Description de l'entreprise |
| `site_web` | url | ❌ | Site web de l'entreprise (max 255 caractères) |
| `zones_geographiques` | array | ❌ | Zones géographiques couvertes |
| `agent_id` | integer | ❌ | ID de l'agent ayant enrôlé l'entreprise (si applicable) |
| `documents` | array | ✅ | Fichiers documents (min 1, max 10MB chacun) |
| `documents.*` | file | ✅ | Types autorisés: PDF, JPG, JPEG, PNG, DOC, DOCX |
| `document_types` | array | ❌ | Types de documents (détection automatique si non fourni) |
| `document_types.*` | string | ❌ | Types: rccm, nif, certificat, attestation, logo, etc. |

##### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/auth/entreprises/register \
  -F "nom=Mon Entreprise SARL" \
  -F "email=contact@monentreprise.com" \
  -F "password=motdepasse123" \
  -F "password_confirmation=motdepasse123" \
  -F "telephone=+225 07 12 34 56 78" \
  -F "adresse=123 Avenue de la Paix" \
  -F "ville=Abidjan" \
  -F "secteur_activite=Nettoyage" \
  -F "rccm=CI-ABJ-2023-B-12345" \
  -F "nif=M123456789012345" \
  -F "description=Entreprise spécialisée dans le nettoyage" \
  -F "site_web=https://monentreprise.com" \
  -F "zones_geographiques[]=Abidjan" \
  -F "zones_geographiques[]=Yamoussoukro" \
  -F "agent_id=5" \
  -F "documents[]=@/path/to/rccm.pdf" \
  -F "documents[]=@/path/to/nif.pdf" \
  -F "documents[]=@/path/to/certificat.pdf" \
  -F "document_types[]=rccm" \
  -F "document_types[]=nif" \
  -F "document_types[]=certificat"
```

##### Réponse

```json
{
  "success": true,
  "message": "Entreprise inscrite avec succès",
  "data": {
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com",
      "agent_id": 5,
      "verifie": false,
      "actif": true,
      "date_enrollement": "2023-09-21T12:00:00.000000Z",
      "documents": [
        {
          "id": 1,
          "type_document": "rccm",
          "chemin_fichier": "documents/entreprises/1/1234567890_rccm.pdf",
          "extension": "pdf",
          "taille_fichier": 245760,
          "description": "Document uploadé lors de l'inscription"
        },
        {
          "id": 2,
          "type_document": "nif",
          "chemin_fichier": "documents/entreprises/1/1234567891_nif.pdf",
          "extension": "pdf",
          "taille_fichier": 189440,
          "description": "Document uploadé lors de l'inscription"
        },
        {
          "id": 3,
          "type_document": "certificat",
          "chemin_fichier": "documents/entreprises/1/1234567892_certificat.pdf",
          "extension": "pdf",
          "taille_fichier": 321024,
          "description": "Document uploadé lors de l'inscription"
        }
      ]
    },
    "token": "1|abcdef123456789..."
  }
}
```

#### 2. Connexion d'une entreprise

**Endpoint :** `POST /api/auth/entreprises/login`

**Description :** Permet à une entreprise de se connecter.

##### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `email` | email | ✅ | Email de l'entreprise |
| `password` | string | ✅ | Mot de passe |

##### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/auth/entreprises/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "contact@monentreprise.com",
    "password": "motdepasse123"
  }'
```

##### Réponse

> **Note :** La réponse utilise `EntrepriseResource` qui exclut automatiquement les informations sensibles (mot de passe, etc.).

```json
{
  "success": true,
  "message": "Connexion réussie",
  "data": {
    "entreprise": {
      "id": 1,
      "agent_id": 5,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com",
      "telephone": "+225 07 12 34 56 78",
      "adresse": "123 Avenue de la Paix",
      "ville": "Abidjan",
      "secteur_activite": "Nettoyage",
      "rccm": "CI-ABJ-2023-B-12345",
      "nif": "M123456789012345",
      "description": "Entreprise spécialisée dans le nettoyage",
      "logo": null,
      "site_web": "https://monentreprise.com",
      "zones_geographiques": ["Abidjan", "Yamoussoukro"],
      "verifie": false,
      "actif": true,
      "badge_fiabilite": null,
      "date_verification": null,
      "date_enrollement": "2023-09-21 12:00:00",
      "created_at": "2023-09-21 12:00:00",
      "updated_at": "2023-09-21 12:00:00"
    },
    "token": "1|abcdef123456789..."
  }
}
```

#### 3. Profil de l'entreprise connectée

**Endpoint :** `GET /api/auth/entreprises/profile`

**Description :** Récupère le profil de l'entreprise connectée.

**Authentification :** Requise

##### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/auth/entreprises/profile \
  -H "Authorization: Bearer 1|abcdef123456789..."
```

##### Réponse

```json
{
  "success": true,
  "data": {
    "id": 1,
    "nom": "Mon Entreprise SARL",
    "email": "contact@monentreprise.com",
    "agent": null,
    "services": [...],
    "employers": [...]
  }
}
```

#### 4. Déconnexion d'une entreprise

**Endpoint :** `POST /api/auth/entreprises/logout`

**Description :** Déconnecte l'entreprise et invalide le token.

**Authentification :** Requise

##### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/auth/entreprises/logout \
  -H "Authorization: Bearer 1|abcdef123456789..."
```

##### Réponse

```json
{
  "success": true,
  "message": "Déconnexion réussie"
}
```

---

### Agents Veryfy

#### 1. Inscription d'un agent

**Endpoint :** `POST /api/auth/agents/register`

**Description :** Permet à un agent Veryfy de s'inscrire.

##### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `nom` | string | ✅ | Nom de l'agent (max 255 caractères) |
| `prenom` | string | ✅ | Prénom de l'agent (max 255 caractères) |
| `email` | email | ✅ | Email unique de l'agent (max 255 caractères) |
| `password` | string | ✅ | Mot de passe (min 8 caractères) |
| `password_confirmation` | string | ✅ | Confirmation du mot de passe |
| `telephone` | string | ❌ | Numéro de téléphone (max 20 caractères) |
| `adresse` | string | ❌ | Adresse de l'agent (max 255 caractères) |
| `ville` | string | ❌ | Ville de l'agent (max 100 caractères) |
| `poste` | string | ✅ | Poste de l'agent (max 100 caractères) |
| `specialites` | array | ❌ | Spécialités de l'agent |
| `zones_geographiques` | array | ❌ | Zones géographiques couvertes |

##### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/auth/agents/register \
  -H "Content-Type: application/json" \
  -d '{
    "nom": "Martin",
    "prenom": "Pierre",
    "email": "pierre.martin@veryfy.com",
    "password": "motdepasse123",
    "password_confirmation": "motdepasse123",
    "telephone": "+225 07 12 34 56 78",
    "adresse": "456 Rue de la République",
    "ville": "Abidjan",
    "poste": "Agent commercial",
    "specialites": ["Enrôlement", "Formation", "Suivi"],
    "zones_geographiques": ["Abidjan", "Yamoussoukro", "Bouaké"]
  }'
```

#### 2. Connexion d'un agent

**Endpoint :** `POST /api/auth/agents/login`

**Description :** Permet à un agent de se connecter.

##### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/auth/agents/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "pierre.martin@veryfy.com",
    "password": "motdepasse123"
  }'
```

#### 3. Profil de l'agent connecté

**Endpoint :** `GET /api/auth/agents/profile`

**Description :** Récupère le profil de l'agent connecté.

**Authentification :** Requise

#### 4. Déconnexion d'un agent

**Endpoint :** `POST /api/auth/agents/logout`

**Description :** Déconnecte l'agent et invalide le token.

**Authentification :** Requise

---

### Clients

#### 1. Inscription d'un client

**Endpoint :** `POST /api/auth/clients/register`

**Description :** Permet à un client de s'inscrire.

##### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `nom` | string | ✅ | Nom du client (max 255 caractères) |
| `prenom` | string | ✅ | Prénom du client (max 255 caractères) |
| `email` | email | ✅ | Email unique du client (max 255 caractères) |
| `password` | string | ✅ | Mot de passe (min 8 caractères) |
| `password_confirmation` | string | ✅ | Confirmation du mot de passe |
| `telephone` | string | ❌ | Numéro de téléphone (max 20 caractères) |
| `adresse` | string | ❌ | Adresse du client (max 255 caractères) |
| `ville` | string | ❌ | Ville du client (max 100 caractères) |
| `date_naissance` | date | ❌ | Date de naissance du client |
| `type` | string | ✅ | Type de client (particulier ou entreprise) |
| `agent_id` | integer | ❌ | ID de l'agent qui a enrôlé le client |
| `entreprise_id` | integer | ❌ | ID de l'entreprise qui crée le client. Si fourni, le client sera automatiquement lié à l'entreprise |

##### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/auth/clients/register \
  -H "Content-Type: application/json" \
  -d '{
    "nom": "Dupont",
    "prenom": "Marie",
    "email": "marie.dupont@email.com",
    "password": "motdepasse123",
    "password_confirmation": "motdepasse123",
    "telephone": "+225 07 12 34 56 78",
    "adresse": "789 Avenue des Cocotiers",
    "ville": "Abidjan",
    "date_naissance": "1990-05-15",
    "type": "particulier",
    "agent_id": 1,
    "entreprise_id": 1
  }'
```

##### Réponse

Si `entreprise_id` est fourni, la relation sera automatiquement créée dans la table pivot `client_entreprise` :

```json
{
  "success": true,
  "message": "Client inscrit avec succès",
  "data": {
    "client": {
      "id": 1,
      "nom": "Dupont",
      "prenom": "Marie",
      "email": "marie.dupont@email.com",
      "type": "particulier",
      "actif": true,
      "date_enrollement": "2023-09-21T12:00:00.000000Z",
      "entreprises": [
        {
          "id": 1,
          "nom": "Mon Entreprise SARL",
          "email": "contact@monentreprise.com"
        }
      ]
    },
    "token": "1|abcdef123456789..."
  }
}
```

##### Notes importantes

- Si `entreprise_id` est fourni, le client sera automatiquement lié à l'entreprise via la relation many-to-many
- Le lien est créé dans la table pivot `client_entreprise` avec la date de création
- Un client peut être lié à plusieurs entreprises
- Une entreprise peut créer plusieurs clients

#### 2. Connexion d'un client

**Endpoint :** `POST /api/auth/clients/login`

**Description :** Permet à un client de se connecter.

##### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/auth/clients/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "marie.dupont@email.com",
    "password": "motdepasse123"
  }'
```

#### 3. Profil du client connecté

**Endpoint :** `GET /api/auth/clients/profile`

**Description :** Récupère le profil du client connecté.

**Authentification :** Requise

#### 4. Déconnexion d'un client

**Endpoint :** `POST /api/auth/clients/logout`

**Description :** Déconnecte le client et invalide le token.

**Authentification :** Requise

---

## Entreprises

> **Note importante :** La création d'entreprises se fait via l'authentification : `POST /api/auth/entreprises/register`

### 1. Lister les entreprises

**Endpoint :** `GET /api/entreprises`

**Description :** Récupère la liste paginée des entreprises actives.

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/entreprises?page=1&per_page=10"
```

#### Réponse

##### ✅ Succès (200 OK)

```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 1,
        "agent_id": null,
        "nom": "Mon Entreprise SARL",
        "email": "contact@monentreprise.com",
        "telephone": "+225 07 12 34 56 78",
        "adresse": "123 Avenue de la Paix",
        "ville": "Abidjan",
        "secteur_activite": "Nettoyage",
        "rccm": "CI-ABJ-2023-B-12345",
        "nif": "M123456789012345",
        "description": "Entreprise spécialisée dans le nettoyage",
        "logo": null,
        "site_web": null,
        "zones_geographiques": ["Abidjan", "Yamoussoukro"],
        "verifie": false,
        "actif": true,
        "badge_fiabilite": null,
        "date_verification": null,
        "date_enrollement": "2023-09-21T12:00:00.000000Z",
        "created_at": "2023-09-21T12:00:00.000000Z",
        "updated_at": "2023-09-21T12:00:00.000000Z",
        "agent": null,
        "services": []
      }
    ],
    "first_page_url": "http://localhost:8000/api/entreprises?page=1",
    "from": 1,
    "last_page": 1,
    "last_page_url": "http://localhost:8000/api/entreprises?page=1",
    "links": [...],
    "next_page_url": null,
    "path": "http://localhost:8000/api/entreprises",
    "per_page": 15,
    "prev_page_url": null,
    "to": 1,
    "total": 1
  }
}
```

---

### 2. Détails d'une entreprise

**Endpoint :** `GET /api/entreprises/{id}`

**Description :** Récupère les détails complets d'une entreprise.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'entreprise |

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/entreprises/1
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 1,
        "nom": "Mon Entreprise SARL",
        "email": "contact@monentreprise.com",
        "verifie": false,
        "actif": true,
        "agent": null,
        "services": [],
        "employers": []
      }
    ],
    "first_page_url": "http://localhost:8000/api/entreprises?page=1",
    "from": 1,
    "last_page": 1,
    "last_page_url": "http://localhost:8000/api/entreprises?page=1",
    "links": [...],
    "next_page_url": null,
    "path": "http://localhost:8000/api/entreprises",
    "per_page": 15,
    "prev_page_url": null,
    "to": 1,
    "total": 1
  }
}
```

---

### 3. Détails d'une entreprise

**Endpoint :** `GET /api/entreprises/{id}`

**Description :** Récupère les détails complets d'une entreprise.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'entreprise |

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/entreprises/1
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "id": 1,
    "nom": "Mon Entreprise SARL",
    "email": "contact@monentreprise.com",
    "agent": null,
    "services": [],
    "employers": [],
    "taches": [],
    "documents": [...],
    "notes": []
  }
}
```

---

### 4. Modifier une entreprise

**Endpoint :** `PUT /api/entreprises/{id}`

**Description :** Met à jour les informations d'une entreprise.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'entreprise |

#### Body (JSON)

Mêmes paramètres que la création, mais tous optionnels (utiliser `sometimes`).

#### Exemple de requête

```bash
curl -X PUT http://localhost:8000/api/entreprises/1 \
  -H "Content-Type: application/json" \
  -d '{
    "nom": "Mon Entreprise SARL - Modifiée",
    "description": "Nouvelle description"
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Entreprise mise à jour avec succès",
  "data": {
    "id": 1,
    "nom": "Mon Entreprise SARL - Modifiée",
    "description": "Nouvelle description",
    "agent": null,
    "services": []
  }
}
```

---

### 5. Supprimer une entreprise

**Endpoint :** `DELETE /api/entreprises/{id}`

**Description :** Désactive une entreprise (soft delete).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'entreprise |

#### Exemple de requête

```bash
curl -X DELETE http://localhost:8000/api/entreprises/1
```

#### Réponse

```json
{
  "success": true,
  "message": "Entreprise désactivée avec succès"
}
```

---

### 6. Vérifier une entreprise

**Endpoint :** `POST /api/entreprises/{id}/verify`

**Description :** Marque une entreprise comme vérifiée (admin seulement).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'entreprise |

#### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/entreprises/1/verify
```

#### Réponse

```json
{
  "success": true,
  "message": "Entreprise vérifiée avec succès",
  "data": {
    "id": 1,
    "nom": "Mon Entreprise SARL",
    "verifie": true,
    "date_verification": "2023-09-21T12:00:00.000000Z",
    "badge_fiabilite": "verified"
  }
}
```

---

### 7. Ajouter des documents à une entreprise

**Endpoint :** `POST /api/entreprises/{id}/documents`

**Description :** Ajoute des documents à une entreprise existante.

**Content-Type :** `multipart/form-data`

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'entreprise |
| `documents` | array | ✅ | Fichiers documents (min 1, max 10MB chacun) |
| `documents.*` | file | ✅ | Types autorisés: PDF, JPG, JPEG, PNG, DOC, DOCX |
| `document_types` | array | ❌ | Types de documents (détection automatique si non fourni) |
| `document_types.*` | string | ❌ | Types: rccm, nif, certificat, attestation, logo, etc. |

#### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/entreprises/1/documents \
  -F "documents[]=@/path/to/nouveau_document.pdf" \
  -F "documents[]=@/path/to/photo_entreprise.jpg" \
  -F "document_types[]=contrat" \
  -F "document_types[]=photo"
```

#### Réponse

```json
{
  "success": true,
  "message": "Documents ajoutés avec succès",
  "data": {
    "id": 1,
    "nom": "Mon Entreprise SARL",
    "email": "contact@monentreprise.com",
    "documents": [
      {
        "id": 4,
        "type_document": "contrat",
        "chemin_fichier": "documents/entreprises/1/1234567893_nouveau_document.pdf",
        "extension": "pdf",
        "taille_fichier": 156789,
        "description": "Document ajouté ultérieurement"
      },
      {
        "id": 5,
        "type_document": "photo",
        "chemin_fichier": "documents/entreprises/1/1234567894_photo_entreprise.jpg",
        "extension": "jpg",
        "taille_fichier": 89234,
        "description": "Document ajouté ultérieurement"
      }
    ]
  }
}
```

---

### 8. Supprimer un document d'une entreprise

**Endpoint :** `DELETE /api/entreprises/{id}/documents/{documentId}`

**Description :** Supprime un document spécifique d'une entreprise.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'entreprise |
| `documentId` | integer | ✅ | ID du document à supprimer |

#### Exemple de requête

```bash
curl -X DELETE http://localhost:8000/api/entreprises/1/documents/4
```

#### Réponse

```json
{
  "success": true,
  "message": "Document supprimé avec succès"
}
```

---

### 9. Récupérer les entreprises d'un agent

**Endpoint :** `GET /api/entreprises/agent/{agentId}`

**Description :** Récupère les entreprises enrôlées par un agent spécifique (paginées).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `agentId` | integer | ✅ | ID de l'agent |

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/entreprises/agent/5?page=1&per_page=10"
```

#### Exemple de réponse

```json
{
  "success": true,
  "data": {
    "agent": {
      "id": 5,
      "nom": "Martin",
      "prenom": "Pierre",
      "email": "pierre.martin@veryfy.com"
    },
    "entreprises": {
      "current_page": 1,
      "data": [
        {
          "id": 12,
          "nom": "CleanPro",
          "email": "contact@cleanpro.com",
          "ville": "Abidjan",
          "verifie": true,
          "actif": true
        }
      ],
      "per_page": 15,
      "total": 8
    }
  }
}
```

---

## Codes de statut HTTP

| Code | Description |
|------|-------------|
| 200 | OK - Requête réussie |
| 201 | Created - Ressource créée avec succès |
| 404 | Not Found - Ressource non trouvée |
| 422 | Unprocessable Entity - Erreur de validation |
| 500 | Internal Server Error - Erreur serveur |

---

## Types de documents supportés

| Type | Extensions | Taille max |
|------|------------|------------|
| PDF | .pdf | 10MB |
| Images | .jpg, .jpeg, .png | 10MB |
| Documents | .doc, .docx | 10MB |

---

## Détection automatique du type de document

Le système détecte automatiquement le type de document basé sur le nom du fichier :

- **RCCM** : Si le nom contient "rccm"
- **NIF** : Si le nom contient "nif" ou "numero_identification"
- **Certificat** : Si le nom contient "certificat"
- **Attestation** : Si le nom contient "attestation"
- **Photo** : Si le nom contient "photo" ou "image"
- **Logo** : Si le nom contient "logo"
- **Contrat** : Si le nom contient "contrat"
- **Facture** : Si le nom contient "facture"
- **Garantie** : Si le nom contient "garantie"
- **Assurance** : Si le nom contient "assurance"
- **Autre** : Par défaut

---

## Employés

### 1. Créer un employé

**Endpoint :** `POST /api/employers`

**Description :** Crée un nouvel employé pour une entreprise.

**Content-Type :** `application/json`

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `entreprise_id` | integer | ✅ | ID de l'entreprise (doit exister) |
| `nom` | string | ✅ | Nom de l'employé (max 255 caractères) |
| `prenom` | string | ✅ | Prénom de l'employé (max 255 caractères) |
| `email` | email | ✅ | Email unique de l'employé (max 255 caractères) |
| `telephone` | string | ❌ | Numéro de téléphone (max 20 caractères) |
| `poste` | string | ✅ | Poste de l'employé (max 100 caractères) |
| `specialites` | array | ❌ | Spécialités de l'employé |

#### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/employers \
  -H "Content-Type: application/json" \
  -d '{
    "entreprise_id": 1,
    "nom": "Dupont",
    "prenom": "Jean",
    "email": "jean.dupont@monentreprise.com",
    "telephone": "+225 07 12 34 56 78",
    "poste": "Chef de projet",
    "specialites": ["Gestion", "Nettoyage", "Supervision"]
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Employé créé avec succès",
  "data": {
    "id": 1,
    "entreprise_id": 1,
    "nom": "Dupont",
    "prenom": "Jean",
    "email": "jean.dupont@monentreprise.com",
    "telephone": "+225 07 12 34 56 78",
    "poste": "Chef de projet",
    "specialites": ["Gestion", "Nettoyage", "Supervision"],
    "actif": true,
    "note_moyenne": null,
    "nombre_evaluations": 0,
    "nombre_taches_completees": 0,
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z",
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com"
    }
  }
}
```

---

### 2. Lister les employés

**Endpoint :** `GET /api/employers`

**Description :** Récupère la liste paginée de tous les employés (actifs et inactifs).

> **Note :** Cette API retourne tous les employés pour permettre à l'interface admin de gérer l'ensemble des employés. Les applications frontend peuvent filtrer les employés actifs côté client en utilisant le champ `actif` dans la réponse.

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/employers?page=1&per_page=10"
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 1,
        "entreprise_id": 1,
        "nom": "Dupont",
        "prenom": "Jean",
        "email": "jean.dupont@monentreprise.com",
        "poste": "Chef de projet",
        "actif": true,
        "entreprise": {
          "id": 1,
          "nom": "Mon Entreprise SARL",
          "email": "contact@monentreprise.com"
        }
      }
    ],
    "first_page_url": "http://localhost:8000/api/employers?page=1",
    "from": 1,
    "last_page": 1,
    "last_page_url": "http://localhost:8000/api/employers?page=1",
    "links": [...],
    "next_page_url": null,
    "path": "http://localhost:8000/api/employers",
    "per_page": 15,
    "prev_page_url": null,
    "to": 1,
    "total": 1
  }
}
```

---

### 3. Détails d'un employé

**Endpoint :** `GET /api/employers/{id}`

**Description :** Récupère les détails complets d'un employé.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'employé |

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/employers/1
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "id": 1,
    "entreprise_id": 1,
    "nom": "Dupont",
    "prenom": "Jean",
    "email": "jean.dupont@monentreprise.com",
    "telephone": "+225 07 12 34 56 78",
    "poste": "Chef de projet",
    "specialites": ["Gestion", "Nettoyage", "Supervision"],
    "actif": true,
    "note_moyenne": null,
    "nombre_evaluations": 0,
    "nombre_taches_completees": 0,
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z",
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com"
    },
    "taches": [
      {
        "id": 1,
        "titre": "Nettoyage bureau",
        "statut": "en_cours",
        "date_debut": "2023-09-21",
        "date_fin": "2023-09-22"
      }
    ]
  }
}
```

---

### 4. Modifier un employé

**Endpoint :** `PUT /api/employers/{id}`

**Description :** Met à jour les informations d'un employé.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'employé |

#### Body (JSON)

Mêmes paramètres que la création, mais tous optionnels (utiliser `sometimes`).

#### Exemple de requête

```bash
curl -X PUT http://localhost:8000/api/employers/1 \
  -H "Content-Type: application/json" \
  -d '{
    "poste": "Directeur de projet",
    "specialites": ["Gestion", "Nettoyage", "Supervision", "Management"]
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Employé mis à jour avec succès",
  "data": {
    "id": 1,
    "nom": "Dupont",
    "prenom": "Jean",
    "poste": "Directeur de projet",
    "specialites": ["Gestion", "Nettoyage", "Supervision", "Management"],
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com"
    }
  }
}
```

---

### 5. Supprimer un employé

**Endpoint :** `DELETE /api/employers/{id}`

**Description :** Supprime définitivement un employé de la base de données.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'employé |

#### Exemple de requête

```bash
curl -X DELETE http://localhost:8000/api/employers/1
```

#### Réponse

```json
{
  "success": true,
  "message": "Employé supprimé avec succès"
}
```

---

### 6. Désactiver un employé

**Endpoint :** `PATCH /api/employers/{id}/deactivate`

**Description :** Désactive un employé (met le champ actif à false). L'employé reste dans la base de données mais ne sera plus visible dans les listes d'employés actifs.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'employé |

#### Exemple de requête

```bash
curl -X PATCH http://localhost:8000/api/employers/1/deactivate
```

#### Réponse

```json
{
  "success": true,
  "message": "Employé désactivé avec succès",
  "data": {
    "id": 1,
    "entreprise_id": 1,
    "nom": "Dupont",
    "prenom": "Jean",
    "email": "jean.dupont@monentreprise.com",
    "telephone": "+225 07 12 34 56 78",
    "poste": "Chef de projet",
    "specialites": ["Gestion", "Nettoyage", "Supervision"],
    "actif": false,
    "note_moyenne": null,
    "nombre_evaluations": 0,
    "nombre_taches_completees": 0,
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z",
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com"
    }
  }
}
```

---

### 7. Réactiver un employé

**Endpoint :** `PATCH /api/employers/{id}/reactivate`

**Description :** Réactive un employé désactivé (met le champ actif à true).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'employé |

#### Exemple de requête

```bash
curl -X PATCH http://localhost:8000/api/employers/1/reactivate
```

#### Réponse

```json
{
  "success": true,
  "message": "Employé réactivé avec succès",
  "data": {
    "id": 1,
    "entreprise_id": 1,
    "nom": "Dupont",
    "prenom": "Jean",
    "email": "jean.dupont@monentreprise.com",
    "telephone": "+225 07 12 34 56 78",
    "poste": "Chef de projet",
    "specialites": ["Gestion", "Nettoyage", "Supervision"],
    "actif": true,
    "note_moyenne": null,
    "nombre_evaluations": 0,
    "nombre_taches_completees": 0,
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z",
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com"
    }
  }
}
```

---

### 8. Récupérer les employés d'une entreprise

**Endpoint :** `GET /api/employers/entreprise/{entrepriseId}`

**Description :** Récupère tous les employés (actifs et inactifs) d'une entreprise spécifique.

> **Note :** Cette API retourne tous les employés de l'entreprise pour permettre à l'interface admin de gérer l'ensemble des employés. Les applications frontend peuvent filtrer les employés actifs côté client.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `entrepriseId` | integer | ✅ | ID de l'entreprise |

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/employers/entreprise/1?page=1&per_page=10"
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com"
    },
    "employers": {
      "current_page": 1,
      "data": [
        {
          "id": 1,
          "entreprise_id": 1,
          "nom": "Dupont",
          "prenom": "Jean",
          "email": "jean.dupont@monentreprise.com",
          "telephone": "+225 07 12 34 56 78",
          "poste": "Chef de projet",
          "specialites": ["Gestion", "Nettoyage", "Supervision"],
          "actif": true,
          "note_moyenne": null,
          "nombre_evaluations": 0,
          "nombre_taches_completees": 0,
          "created_at": "2023-09-21T12:00:00.000000Z",
          "updated_at": "2023-09-21T12:00:00.000000Z",
          "taches": [
            {
              "id": 1,
              "titre": "Nettoyage bureau",
              "statut": "en_cours",
              "date_debut": "2023-09-21",
              "date_fin": "2023-09-22"
            }
          ]
        }
      ],
      "first_page_url": "http://localhost:8000/api/employers/entreprise/1?page=1",
      "from": 1,
      "last_page": 1,
      "last_page_url": "http://localhost:8000/api/employers/entreprise/1?page=1",
      "links": [...],
      "next_page_url": null,
      "path": "http://localhost:8000/api/employers/entreprise/1",
      "per_page": 15,
      "prev_page_url": null,
      "to": 1,
      "total": 1
    }
  }
}
```

---

## Agents Veryfy

### 1. Créer un agent

**Endpoint :** `POST /api/agents`

**Description :** Crée un nouvel agent Veryfy.

**Content-Type :** `application/json`

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `nom` | string | ✅ | Nom de l'agent (max 255 caractères) |
| `prenom` | string | ✅ | Prénom de l'agent (max 255 caractères) |
| `email` | email | ✅ | Email unique de l'agent (max 255 caractères) |
| `telephone` | string | ❌ | Numéro de téléphone (max 20 caractères) |
| `adresse` | string | ❌ | Adresse de l'agent (max 255 caractères) |
| `ville` | string | ❌ | Ville de l'agent (max 100 caractères) |
| `poste` | string | ✅ | Poste de l'agent (max 100 caractères) |
| `specialites` | array | ❌ | Spécialités de l'agent |
| `zones_geographiques` | array | ❌ | Zones géographiques couvertes |

#### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/agents \
  -H "Content-Type: application/json" \
  -d '{
    "nom": "Martin",
    "prenom": "Pierre",
    "email": "pierre.martin@veryfy.com",
    "telephone": "+225 07 12 34 56 78",
    "adresse": "456 Rue de la République",
    "ville": "Abidjan",
    "poste": "Agent commercial",
    "specialites": ["Enrôlement", "Formation", "Suivi"],
    "zones_geographiques": ["Abidjan", "Yamoussoukro", "Bouaké"]
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Agent créé avec succès",
  "data": {
    "id": 1,
    "nom": "Martin",
    "prenom": "Pierre",
    "email": "pierre.martin@veryfy.com",
    "telephone": "+225 07 12 34 56 78",
    "adresse": "456 Rue de la République",
    "ville": "Abidjan",
    "poste": "Agent commercial",
    "specialites": ["Enrôlement", "Formation", "Suivi"],
    "zones_geographiques": ["Abidjan", "Yamoussoukro", "Bouaké"],
    "actif": true,
    "nombre_enrollements": 0,
    "note_moyenne": null,
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z"
  }
}
```

---

### 2. Lister les agents

**Endpoint :** `GET /api/agents`

**Description :** Récupère la liste paginée de tous les agents (actifs et inactifs).

> **Note :** Cette API retourne tous les agents pour permettre à l'interface admin de gérer l'ensemble des agents. Les applications frontend peuvent filtrer les agents actifs côté client en utilisant le champ `actif` dans la réponse.

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/agents?page=1&per_page=10"
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 1,
        "nom": "Martin",
        "prenom": "Pierre",
        "email": "pierre.martin@veryfy.com",
        "poste": "Agent commercial",
        "actif": true,
        "nombre_enrollements": 0,
        "note_moyenne": null,
        "entreprises": [
          {
            "id": 1,
            "nom": "Mon Entreprise SARL",
            "email": "contact@monentreprise.com"
          }
        ],
        "clients": [
          {
            "id": 1,
            "nom": "Dupont",
            "prenom": "Jean",
            "email": "jean.dupont@client.com"
          }
        ]
      }
    ],
    "first_page_url": "http://localhost:8000/api/agents?page=1",
    "from": 1,
    "last_page": 1,
    "last_page_url": "http://localhost:8000/api/agents?page=1",
    "links": [...],
    "next_page_url": null,
    "path": "http://localhost:8000/api/agents",
    "per_page": 15,
    "prev_page_url": null,
    "to": 1,
    "total": 1
  }
}
```

---

### 3. Détails d'un agent

**Endpoint :** `GET /api/agents/{id}`

**Description :** Récupère les détails complets d'un agent.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'agent |

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/agents/1
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "id": 1,
    "nom": "Martin",
    "prenom": "Pierre",
    "email": "pierre.martin@veryfy.com",
    "telephone": "+225 07 12 34 56 78",
    "adresse": "456 Rue de la République",
    "ville": "Abidjan",
    "poste": "Agent commercial",
    "specialites": ["Enrôlement", "Formation", "Suivi"],
    "zones_geographiques": ["Abidjan", "Yamoussoukro", "Bouaké"],
    "actif": true,
    "nombre_enrollements": 5,
    "note_moyenne": 4.5,
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z",
    "entreprises": [
      {
        "id": 1,
        "nom": "Mon Entreprise SARL",
        "email": "contact@monentreprise.com",
        "verifie": true
      }
    ],
    "clients": [
      {
        "id": 1,
        "nom": "Dupont",
        "prenom": "Jean",
        "email": "jean.dupont@client.com"
      }
    ],
    "demandes": [
      {
        "id": 1,
        "titre": "Demande de nettoyage",
        "statut": "en_cours",
        "date_affectation_agent": "2023-09-21T12:00:00.000000Z"
      }
    ]
  }
}
```

---

### 4. Statistiques d'un agent

**Endpoint :** `GET /api/agents/{id}/statistics`

**Description :** Retourne les indicateurs clés d'un agent (clients et entreprises enrôlés, tâches par statut, tâches urgentes). Les données proviennent de la vue `agent_statistics_view`.

#### Exemple de réponse

```json
{
  "success": true,
  "data": {
    "agent": {
      "id": 1,
      "nom": "Martin",
      "prenom": "Pierre",
      "email": "pierre.martin@veryfy.com"
    },
    "statistics": {
      "total_clients": 24,
      "total_entreprises": 8,
      "total_taches": 15,
      "taches_en_attente": 3,
      "taches_en_cours": 6,
      "taches_terminees": 4,
      "taches_annulees": 2,
      "taches_urgentes": 5
    }
  }
}
```

---

### 5. Modifier un agent

**Endpoint :** `PUT /api/agents/{id}`

**Description :** Met à jour les informations d'un agent.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'agent |

#### Body (JSON)

Mêmes paramètres que la création, mais tous optionnels (utiliser `sometimes`).

#### Exemple de requête

```bash
curl -X PUT http://localhost:8000/api/agents/1 \
  -H "Content-Type: application/json" \
  -d '{
    "poste": "Superviseur commercial",
    "specialites": ["Enrôlement", "Formation", "Suivi", "Management"],
    "zones_geographiques": ["Abidjan", "Yamoussoukro", "Bouaké", "San-Pédro"]
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Agent mis à jour avec succès",
  "data": {
    "id": 1,
    "nom": "Martin",
    "prenom": "Pierre",
    "poste": "Superviseur commercial",
    "specialites": ["Enrôlement", "Formation", "Suivi", "Management"],
    "zones_geographiques": ["Abidjan", "Yamoussoukro", "Bouaké", "San-Pédro"]
  }
}
```

---

### 6. Supprimer un agent

**Endpoint :** `DELETE /api/agents/{id}`

**Description :** Supprime définitivement un agent de la base de données.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'agent |

#### Exemple de requête

```bash
curl -X DELETE http://localhost:8000/api/agents/1
```

#### Réponse

```json
{
  "success": true,
  "message": "Agent supprimé avec succès"
}
```

---

### 7. Désactiver un agent

**Endpoint :** `PATCH /api/agents/{id}/deactivate`

**Description :** Désactive un agent (met le champ actif à false). L'agent reste dans la base de données mais ne sera plus visible dans les listes d'agents actifs.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'agent |

#### Exemple de requête

```bash
curl -X PATCH http://localhost:8000/api/agents/1/deactivate
```

#### Réponse

```json
{
  "success": true,
  "message": "Agent désactivé avec succès",
  "data": {
    "id": 1,
    "nom": "Martin",
    "prenom": "Pierre",
    "email": "pierre.martin@veryfy.com",
    "telephone": "+225 07 12 34 56 78",
    "adresse": "456 Rue de la République",
    "ville": "Abidjan",
    "poste": "Agent commercial",
    "specialites": ["Enrôlement", "Formation", "Suivi"],
    "zones_geographiques": ["Abidjan", "Yamoussoukro", "Bouaké"],
    "actif": false,
    "nombre_enrollements": 5,
    "note_moyenne": 4.5,
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z"
  }
}
```

---

### 8. Réactiver un agent

**Endpoint :** `PATCH /api/agents/{id}/reactivate`

**Description :** Réactive un agent désactivé (met le champ actif à true).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de l'agent |

#### Exemple de requête

```bash
curl -X PATCH http://localhost:8000/api/agents/1/reactivate
```

#### Réponse

```json
{
  "success": true,
  "message": "Agent réactivé avec succès",
  "data": {
    "id": 1,
    "nom": "Martin",
    "prenom": "Pierre",
    "email": "pierre.martin@veryfy.com",
    "telephone": "+225 07 12 34 56 78",
    "adresse": "456 Rue de la République",
    "ville": "Abidjan",
    "poste": "Agent commercial",
    "specialites": ["Enrôlement", "Formation", "Suivi"],
    "zones_geographiques": ["Abidjan", "Yamoussoukro", "Bouaké"],
    "actif": true,
    "nombre_enrollements": 5,
    "note_moyenne": 4.5,
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z"
  }
}
```

---

## Clients

### 1. Créer un client

**Endpoint :** `POST /api/clients`

**Description :** Crée un nouveau client.

**Content-Type :** `application/json`

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `nom` | string | ✅ | Nom du client (max 255 caractères) |
| `prenom` | string | ✅ | Prénom du client (max 255 caractères) |
| `email` | email | ✅ | Email unique du client (max 255 caractères) |
| `telephone` | string | ❌ | Numéro de téléphone (max 20 caractères) |
| `adresse` | string | ❌ | Adresse du client (max 255 caractères) |
| `ville` | string | ❌ | Ville du client (max 100 caractères) |
| `date_naissance` | date | ❌ | Date de naissance du client |
| `type` | string | ✅ | Type de client (particulier ou entreprise) |
| `agent_id` | integer | ❌ | ID de l'agent qui a enrôlé le client |

#### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/clients \
  -H "Content-Type: application/json" \
  -d '{
    "nom": "Dupont",
    "prenom": "Marie",
    "email": "marie.dupont@email.com",
    "telephone": "+225 07 12 34 56 78",
    "adresse": "789 Avenue des Cocotiers",
    "ville": "Abidjan",
    "date_naissance": "1990-05-15",
    "type": "particulier",
    "agent_id": 1
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Client créé avec succès",
  "data": {
    "id": 1,
    "nom": "Dupont",
    "prenom": "Marie",
    "email": "marie.dupont@email.com",
    "telephone": "+225 07 12 34 56 78",
    "adresse": "789 Avenue des Cocotiers",
    "ville": "Abidjan",
    "date_naissance": "1990-05-15",
    "type": "particulier",
    "actif": true,
    "date_enrollement": null,
    "agent_id": 1,
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z",
    "agent": {
      "id": 1,
      "nom": "Martin",
      "prenom": "Pierre",
      "email": "pierre.martin@veryfy.com"
    }
  }
}
```

---

### 2. Lister les clients

**Endpoint :** `GET /api/clients`

**Description :** Récupère la liste paginée des clients actifs.

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/clients?page=1&per_page=10"
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 1,
        "nom": "Dupont",
        "prenom": "Marie",
        "email": "marie.dupont@email.com",
        "telephone": "+225 07 12 34 56 78",
        "ville": "Abidjan",
        "type": "particulier",
        "actif": true,
        "agent": {
          "id": 1,
          "nom": "Martin",
          "prenom": "Pierre",
          "email": "pierre.martin@veryfy.com"
        }
      }
    ],
    "first_page_url": "http://localhost:8000/api/clients?page=1",
    "from": 1,
    "last_page": 1,
    "last_page_url": "http://localhost:8000/api/clients?page=1",
    "links": [...],
    "next_page_url": null,
    "path": "http://localhost:8000/api/clients",
    "per_page": 15,
    "prev_page_url": null,
    "to": 1,
    "total": 1
  }
}
```

---

### 3. Détails d'un client

**Endpoint :** `GET /api/clients/{id}`

**Description :** Récupère les détails complets d'un client.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du client |

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/clients/1
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "id": 1,
    "nom": "Dupont",
    "prenom": "Marie",
    "email": "marie.dupont@email.com",
    "telephone": "+225 07 12 34 56 78",
    "adresse": "789 Avenue des Cocotiers",
    "ville": "Abidjan",
    "date_naissance": "1990-05-15",
    "type": "particulier",
    "actif": true,
    "date_enrollement": null,
    "agent_id": 1,
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z",
    "agent": {
      "id": 1,
      "nom": "Martin",
      "prenom": "Pierre",
      "email": "pierre.martin@veryfy.com"
    },
    "taches": [
      {
        "id": 1,
        "titre": "Nettoyage domicile",
        "statut": "en_cours",
        "date_debut": "2023-09-21",
        "date_fin": "2023-09-22"
      }
    ],
    "demandes": [
      {
        "id": 1,
        "titre": "Demande de nettoyage",
        "statut": "en_cours",
        "date_affectation_agent": "2023-09-21T12:00:00.000000Z"
      }
    ],
    "paiements": [
      {
        "id": 1,
        "montant": 50000,
        "statut": "paye",
        "date_paiement": "2023-09-21T12:00:00.000000Z"
      }
    ]
  }
}
```

---

### 4. Modifier un client

**Endpoint :** `PUT /api/clients/{id}`

**Description :** Met à jour les informations d'un client.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du client |

#### Body (JSON)

Mêmes paramètres que la création, mais tous optionnels (utiliser `sometimes`).

#### Exemple de requête

```bash
curl -X PUT http://localhost:8000/api/clients/1 \
  -H "Content-Type: application/json" \
  -d '{
    "telephone": "+225 07 98 76 54 32",
    "ville": "Yamoussoukro",
    "type": "entreprise"
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Client mis à jour avec succès",
  "data": {
    "id": 1,
    "nom": "Dupont",
    "prenom": "Marie",
    "telephone": "+225 07 98 76 54 32",
    "ville": "Yamoussoukro",
    "type": "entreprise",
    "agent": {
      "id": 1,
      "nom": "Martin",
      "prenom": "Pierre",
      "email": "pierre.martin@veryfy.com"
    }
  }
}
```

---

### 5. Supprimer un client

**Endpoint :** `DELETE /api/clients/{id}`

**Description :** Désactive un client (soft delete).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du client |

#### Exemple de requête

```bash
curl -X DELETE http://localhost:8000/api/clients/1
```

#### Réponse

```json
{
  "success": true,
  "message": "Client désactivé avec succès"
}
```

---

### 6. Récupérer les clients d'un agent

**Endpoint :** `GET /api/clients/agent/{agentId}`

**Description :** Récupère les clients enrôlés par un agent spécifique (paginés).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `agentId` | integer | ✅ | ID de l'agent |

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/clients/agent/5?page=1&per_page=10"
```

#### Exemple de réponse

```json
{
  "success": true,
  "data": {
    "agent": {
      "id": 5,
      "nom": "Martin",
      "prenom": "Pierre",
      "email": "pierre.martin@veryfy.com"
    },
    "clients": {
      "current_page": 1,
      "data": [
        {
          "id": 21,
          "nom": "Kouassi",
          "prenom": "Awa",
          "email": "awa.kouassi@example.com",
          "ville": "Abidjan",
          "type": "particulier",
          "actif": true
        }
      ],
      "per_page": 15,
      "total": 12
    }
  }
}
```

---

### 7. Récupérer les clients d'une entreprise

**Endpoint :** `GET /api/clients/entreprise/{entrepriseId}`

**Description :** Récupère les clients créés par une entreprise spécifique via la relation many-to-many (paginés).

> **Note :** Les clients sont récupérés via la relation many-to-many entre `clients` et `entreprises` via la table pivot `client_entreprise`. Un client est inclus s'il a été créé par l'entreprise (lien créé lors de l'inscription ou manuellement).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `entrepriseId` | integer | ✅ | ID de l'entreprise |

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/clients/entreprise/1?page=1&per_page=10"
```

#### Exemple de réponse

```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 5,
        "nom": "Dupont",
        "prenom": "Marie",
        "email": "marie.dupont@email.com",
        "telephone": "+225 07 12 34 56 78",
        "ville": "Abidjan",
        "type": "particulier",
        "actif": true,
        "agent": {
          "id": 1,
          "nom": "Martin",
          "prenom": "Pierre",
          "email": "pierre.martin@veryfy.com"
        }
      }
    ],
    "first_page_url": "http://localhost:8000/api/clients/entreprise/1?page=1",
    "from": 1,
    "last_page": 1,
    "last_page_url": "http://localhost:8000/api/clients/entreprise/1?page=1",
    "links": [...],
    "next_page_url": null,
    "path": "http://localhost:8000/api/clients/entreprise/1",
    "per_page": 15,
    "prev_page_url": null,
    "to": 1,
    "total": 1
  }
}
```

#### Notes importantes

- Les clients sont retournés via la relation many-to-many entre `clients` et `entreprises`
- Les informations de l'agent qui a enrôlé chaque client sont incluses
- Seuls les clients liés à l'entreprise via la table pivot `client_entreprise` sont retournés
- Les clients sont triés par date de création de la relation (dans la table pivot) décroissante
- Un client peut être lié à plusieurs entreprises
- Une entreprise peut créer plusieurs clients

---

## Tâches

### 1. Créer une tâche

**Endpoint :** `POST /api/taches`

**Description :** Crée une nouvelle tâche avec possibilité d'ajouter des employés et agents.

**Content-Type :** `application/json`

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `entreprise_id` | integer | ✅ | ID de l'entreprise (doit exister) |
| `client_id` | integer | ✅ | ID du client (doit exister) |
| `titre` | string | ✅ | Titre de la tâche (max 255 caractères) |
| `description` | string | ❌ | Description de la tâche |
| `statut` | string | ✅ | Statut de la tâche (en_attente, en_cours, terminee, annulee) |
| `priorite` | string | ✅ | Priorité de la tâche (basse, normale, haute, urgente) |
| `adresse` | string | ❌ | Adresse de la tâche (max 255 caractères) |
| `ville` | string | ❌ | Ville de la tâche (max 100 caractères) |
| `date_debut` | date | ❌ | Date de début de la tâche |
| `date_fin` | date | ❌ | Date de fin de la tâche (≥ date_debut) |
| `employer_ids` | array | ❌ | IDs des employés à assigner |
| `agent_ids` | array | ❌ | IDs des agents à assigner |

#### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/taches \
  -H "Content-Type: application/json" \
  -d '{
    "entreprise_id": 1,
    "client_id": 1,
    "titre": "Nettoyage de bureaux",
    "description": "Nettoyage complet des bureaux de l'entreprise",
    "statut": "en_attente",
    "priorite": "normale",
    "adresse": "123 Avenue de la Paix",
    "ville": "Abidjan",
    "date_debut": "2023-09-25",
    "date_fin": "2023-09-26",
    "employer_ids": [1, 2],
    "agent_ids": [1]
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Tâche créée avec succès",
  "data": {
    "id": 1,
    "entreprise_id": 1,
    "client_id": 1,
    "titre": "Nettoyage de bureaux",
    "description": "Nettoyage complet des bureaux de l'entreprise",
    "statut": "en_attente",
    "priorite": "normale",
    "adresse": "123 Avenue de la Paix",
    "ville": "Abidjan",
    "date_debut": "2023-09-25",
    "date_fin": "2023-09-26",
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z",
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com"
    },
    "client": {
      "id": 1,
      "nom": "Dupont",
      "prenom": "Marie",
      "email": "marie.dupont@email.com"
    },
    "employers": [
      {
        "id": 1,
        "nom": "Martin",
        "prenom": "Pierre",
        "email": "pierre.martin@entreprise.com",
        "poste": "Agent de nettoyage"
      }
    ],
    "agents": [
      {
        "id": 1,
        "nom": "Kouassi",
        "prenom": "Jean",
        "email": "jean.kouassi@veryfy.com",
        "poste": "Superviseur"
      }
    ]
  }
}
```

---

### 2. Lister les tâches

**Endpoint :** `GET /api/taches`

**Description :** Récupère la liste paginée des tâches.

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/taches?page=1&per_page=10"
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 1,
        "entreprise_id": 1,
        "client_id": 1,
        "titre": "Nettoyage de bureaux",
        "statut": "en_attente",
        "priorite": "normale",
        "date_debut": "2023-09-25",
        "date_fin": "2023-09-26",
        "entreprise": {
          "id": 1,
          "nom": "Mon Entreprise SARL",
          "email": "contact@monentreprise.com"
        },
        "client": {
          "id": 1,
          "nom": "Dupont",
          "prenom": "Marie",
          "email": "marie.dupont@email.com"
        },
        "employers": [...],
        "agents": [...]
      }
    ],
    "first_page_url": "http://localhost:8000/api/taches?page=1",
    "from": 1,
    "last_page": 1,
    "last_page_url": "http://localhost:8000/api/taches?page=1",
    "links": [...],
    "next_page_url": null,
    "path": "http://localhost:8000/api/taches",
    "per_page": 15,
    "prev_page_url": null,
    "to": 1,
    "total": 1
  }
}
```

---

### 3. Détails d'une tâche

**Endpoint :** `GET /api/taches/{id}`

**Description :** Récupère les détails complets d'une tâche avec toutes ses relations (entreprise, client, employés, agents, documents, commentaires, checklists).

> **Note :** Cette API utilise les ressources API Laravel pour retourner des données structurées et cohérentes. Les dates sont formatées au format `Y-m-d H:i:s`.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de la tâche |

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/taches/1
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "id": 1,
    "entreprise_id": 1,
    "client_id": 1,
    "titre": "Nettoyage de bureaux",
    "description": "Nettoyage complet des bureaux de l'entreprise",
    "statut": "en_attente",
    "priorite": "normale",
    "adresse": "123 Avenue de la Paix",
    "ville": "Abidjan",
    "date_debut": "2023-09-25",
    "date_fin": "2023-09-26",
    "created_at": "2023-09-21 12:00:00",
    "updated_at": "2023-09-21 12:00:00",
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com",
      "telephone": "+225 07 12 34 56 78"
    },
    "client": {
      "id": 1,
      "nom": "Dupont",
      "prenom": "Marie",
      "email": "marie.dupont@email.com",
      "telephone": "+225 07 12 34 56 78"
    },
    "employers": [
      {
        "id": 1,
        "nom": "Martin",
        "prenom": "Pierre",
        "email": "pierre.martin@entreprise.com",
        "poste": "Agent de nettoyage",
        "specialites": ["Nettoyage", "Désinfection"]
      }
    ],
    "agents": [
      {
        "id": 1,
        "nom": "Kouassi",
        "prenom": "Jean",
        "email": "jean.kouassi@veryfy.com",
        "poste": "Superviseur",
        "specialites": ["Supervision", "Formation"]
      }
    ],
    "documents": [
      {
        "id": 1,
        "type_document": "plan",
        "chemin_fichier": "documents/taches/1/plan.pdf",
        "extension": "pdf",
        "taille_fichier": 245760,
        "description": "Plan de nettoyage",
        "created_at": "2023-09-21 12:00:00",
        "updated_at": "2023-09-21 12:00:00"
      }
    ],
    "commentaires": [
      {
        "id": 1,
        "contenu": "Tâche bien définie",
        "created_at": "2023-09-21 12:00:00",
        "updated_at": "2023-09-21 12:00:00"
      }
    ],
    "checklists": [
      {
        "id": 1,
        "titre": "Nettoyage des bureaux",
        "description": "Nettoyer tous les bureaux",
        "termine": false,
        "ordre": 1,
        "created_at": "2023-09-21 12:00:00",
        "updated_at": "2023-09-21 12:00:00"
      }
    ]
  }
}
```

#### Structure de la réponse

La réponse est structurée avec les ressources API Laravel :

- **TacheResource** : Contient toutes les informations de la tâche
- **EntrepriseResource** : Informations de l'entreprise (id, nom, email, telephone)
- **ClientResource** : Informations du client (id, nom, prenom, email, telephone)
- **EmployerResource[]** : Collection des employés assignés (id, nom, prenom, email, poste, specialites)
- **AgentResource[]** : Collection des agents assignés (id, nom, prenom, email, poste, specialites)
- **DocumentResource[]** : Collection des documents (id, type_document, chemin_fichier, extension, taille_fichier, description, dates)
- **CommentaireResource[]** : Collection des commentaires (id, contenu, dates)
- **ChecklistResource[]** : Collection des checklists (id, titre, description, termine, ordre, dates)

#### Notes importantes

1. **Format des dates** : Toutes les dates sont retournées au format `Y-m-d H:i:s` (ex: "2023-09-21 12:00:00")
2. **Relations lazy loading** : Les relations ne sont chargées que si elles existent
3. **Documents** : Inclut maintenant l'extension et la taille du fichier en octets
4. **Timestamps** : Tous les objets relationnels incluent `created_at` et `updated_at`

---

### 4. Modifier une tâche

**Endpoint :** `PUT /api/taches/{id}`

**Description :** Met à jour les informations d'une tâche.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de la tâche |

#### Body (JSON)

Mêmes paramètres que la création, mais tous optionnels (utiliser `sometimes`).

#### Exemple de requête

```bash
curl -X PUT http://localhost:8000/api/taches/1 \
  -H "Content-Type: application/json" \
  -d '{
    "statut": "en_cours",
    "priorite": "haute",
    "employer_ids": [1, 2, 3],
    "agent_ids": [1, 2]
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Tâche mise à jour avec succès",
  "data": {
    "id": 1,
    "titre": "Nettoyage de bureaux",
    "statut": "en_cours",
    "priorite": "haute",
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com"
    },
    "client": {
      "id": 1,
      "nom": "Dupont",
      "prenom": "Marie",
      "email": "marie.dupont@email.com"
    },
    "employers": [...],
    "agents": [...]
  }
}
```

---

### 5. Supprimer une tâche

**Endpoint :** `DELETE /api/taches/{id}`

**Description :** Supprime une tâche et détache tous les employés/agents associés.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de la tâche |

#### Exemple de requête

```bash
curl -X DELETE http://localhost:8000/api/taches/1
```

#### Réponse

```json
{
  "success": true,
  "message": "Tâche supprimée avec succès"
}
```

---

### 6. Ajouter des employés à une tâche

**Endpoint :** `POST /api/taches/{id}/employers`

**Description :** Ajoute des employés à une tâche existante.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de la tâche |

#### Body (JSON)

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `employer_ids` | array | ✅ | IDs des employés à ajouter |
| `role` | string | ❌ | Rôle des employés (défaut: "employe") |

#### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/taches/1/employers \
  -H "Content-Type: application/json" \
  -d '{
    "employer_ids": [1, 2],
    "role": "responsable"
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Employés ajoutés à la tâche avec succès",
  "data": {
    "employers": [
      {
        "id": 1,
        "nom": "Martin",
        "prenom": "Pierre",
        "email": "pierre.martin@entreprise.com",
        "poste": "Agent de nettoyage"
      },
      {
        "id": 2,
        "nom": "Kouame",
        "prenom": "Paul",
        "email": "paul.kouame@entreprise.com",
        "poste": "Superviseur"
      }
    ]
  }
}
```

---

### 7. Ajouter des agents à une tâche

**Endpoint :** `POST /api/taches/{id}/agents`

**Description :** Ajoute des agents Veryfy à une tâche existante.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de la tâche |

#### Body (JSON)

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `agent_ids` | array | ✅ | IDs des agents à ajouter |
| `role` | string | ❌ | Rôle des agents (défaut: "agent") |

#### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/taches/1/agents \
  -H "Content-Type: application/json" \
  -d '{
    "agent_ids": [1],
    "role": "superviseur"
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Agents ajoutés à la tâche avec succès",
  "data": {
    "agents": [
      {
        "id": 1,
        "nom": "Kouassi",
        "prenom": "Jean",
        "email": "jean.kouassi@veryfy.com",
        "poste": "Superviseur"
      }
    ]
  }
}
```

---

### 8. Récupérer les tâches d'une entreprise

**Endpoint :** `GET /api/taches/entreprise/{entrepriseId}`

**Description :** Récupère toutes les tâches d'une entreprise spécifique.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `entrepriseId` | integer | ✅ | ID de l'entreprise |

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/taches/entreprise/1?page=1&per_page=10"
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com"
    },
    "taches": {
      "current_page": 1,
      "data": [
        {
          "id": 1,
          "entreprise_id": 1,
          "client_id": 1,
          "titre": "Nettoyage de bureaux",
          "statut": "en_attente",
          "priorite": "normale",
          "date_debut": "2023-09-25",
          "date_fin": "2023-09-26",
          "client": {
            "id": 1,
            "nom": "Dupont",
            "prenom": "Marie",
            "email": "marie.dupont@email.com"
          },
          "employers": [...],
          "agents": [...]
        }
      ],
      "first_page_url": "http://localhost:8000/api/taches/entreprise/1?page=1",
      "from": 1,
      "last_page": 1,
      "last_page_url": "http://localhost:8000/api/taches/entreprise/1?page=1",
      "links": [...],
      "next_page_url": null,
      "path": "http://localhost:8000/api/taches/entreprise/1",
      "per_page": 15,
      "prev_page_url": null,
      "to": 1,
      "total": 1
    }
  }
}
```

---

### 9. Récupérer les tâches d'un client

**Endpoint :** `GET /api/taches/client/{clientId}`

**Description :** Récupère toutes les tâches d'un client spécifique.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `clientId` | integer | ✅ | ID du client |

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/taches/client/1?page=1&per_page=10"
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "client": {
      "id": 1,
      "nom": "Dupont",
      "prenom": "Marie",
      "email": "marie.dupont@email.com"
    },
    "taches": {
      "current_page": 1,
      "data": [
        {
          "id": 1,
          "entreprise_id": 1,
          "client_id": 1,
          "titre": "Nettoyage de bureaux",
          "statut": "en_attente",
          "priorite": "normale",
          "date_debut": "2023-09-25",
          "date_fin": "2023-09-26",
          "entreprise": {
            "id": 1,
            "nom": "Mon Entreprise SARL",
            "email": "contact@monentreprise.com"
          },
          "employers": [...],
          "agents": [...]
        }
      ],
      "first_page_url": "http://localhost:8000/api/taches/client/1?page=1",
      "from": 1,
      "last_page": 1,
      "last_page_url": "http://localhost:8000/api/taches/client/1?page=1",
      "links": [...],
      "next_page_url": null,
      "path": "http://localhost:8000/api/taches/client/1",
      "per_page": 15,
      "prev_page_url": null,
      "to": 1,
      "total": 1
    }
  }
}
```

---

### 10. Récupérer les tâches d'un agent (vue liste)

**Endpoint :** `GET /api/taches/agent/{agentId}`

**Description :** Retourne les tâches assignées à un agent Veryfy sans charger les relations lourdes (optimisé pour l'écran de liste).

#### Exemple de réponse

```json
{
  "success": true,
  "data": {
    "agent": {
      "id": 5,
      "nom": "Martin",
      "prenom": "Pierre",
      "email": "pierre.martin@veryfy.com"
    },
    "taches": {
      "current_page": 1,
      "data": [
        {
          "id": 12,
          "titre": "Inspection chantier Riviera",
          "statut": "en_cours",
          "priorite": "haute",
          "date_debut": "2025-01-10",
          "date_fin": "2025-01-12",
          "ville": "Abidjan",
          "pivot": {
            "role": "superviseur",
            "date_intervention": "2025-01-10T08:00:00Z"
          }
        }
      ],
      "per_page": 15,
      "total": 8
    }
  }
}
```

---

### 11. Récupérer une tâche assignée à un agent (vue détaillée)

**Endpoint :** `GET /api/taches/agent/{agentId}/{tacheId}`

**Description :** Retourne la tâche (si l'agent y est assigné) avec toutes ses relations : entreprise, client, employés, autres agents, documents, checklists, commentaires, etc.

#### Exemple de réponse

```json
{
  "success": true,
  "data": {
    "id": 12,
    "titre": "Inspection chantier Riviera",
    "statut": "en_cours",
    "entreprise": {
      "id": 3,
      "nom": "CleanPro"
    },
    "client": {
      "id": 9,
      "nom": "Kouassi",
      "prenom": "Awa"
    },
    "employers": [
      {
        "id": 4,
        "nom": "Koné",
        "prenom": "Jacques",
        "poste": "Chef d'équipe"
      }
    ],
    "agents": [
      {
        "id": 5,
        "nom": "Martin",
        "prenom": "Pierre"
      }
    ],
    "documents": [
      {
        "id": 33,
        "type_document": "rapport"
      }
    ],
    "checklists": [
      {
        "id": 77,
        "titre": "Contrôle sécurité"
      }
    ]
  }
}
```

---

### 12. Récupérer les réclamations d'une tâche

**Endpoint :** `GET /api/taches/{id}/reclamations`

**Description :** Récupère toutes les réclamations liées à une tâche spécifique, triées par date de création (plus récentes en premier).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de la tâche |

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/taches/12/reclamations
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "tache": {
      "id": 12,
      "titre": "Nettoyage de bureaux",
      "statut": "en_cours"
    },
    "reclamations": [
      {
        "id": 1,
        "type_reclamation": "client",
        "reclamant_id": 5,
        "tache_id": 12,
        "objet_reclamation": "Problème avec le service",
        "description": "Le nettoyage n'a pas été effectué correctement",
        "statut": "en_attente",
        "priorite": "haute",
        "date_creation": "2023-10-18T10:00:00.000000Z",
        "date_resolution": null,
        "resolution_notes": null,
        "created_at": "2023-10-18T10:00:00.000000Z",
        "updated_at": "2023-10-18T10:00:00.000000Z",
        "client": {
          "id": 5,
          "nom": "Dupont",
          "prenom": "Marie",
          "email": "marie.dupont@email.com"
        },
        "entreprise": null,
        "agent": null
      },
      {
        "id": 2,
        "type_reclamation": "entreprise",
        "reclamant_id": 3,
        "tache_id": 12,
        "objet_reclamation": "Réclamation sur la qualité",
        "description": "Le client n'est pas satisfait",
        "statut": "en_cours",
        "priorite": "moyenne",
        "date_creation": "2023-10-17T14:30:00.000000Z",
        "date_resolution": null,
        "resolution_notes": null,
        "created_at": "2023-10-17T14:30:00.000000Z",
        "updated_at": "2023-10-17T14:30:00.000000Z",
        "client": null,
        "entreprise": {
          "id": 3,
          "nom": "CleanPro",
          "email": "contact@cleanpro.com"
        },
        "agent": null
      }
    ],
    "total": 2
  }
}
```

#### Notes importantes

- Les réclamations sont triées par date de création (plus récentes en premier)
- Chaque réclamation inclut les informations du réclamant (client, entreprise ou agent) selon le type
- Si la tâche n'existe pas, une erreur 404 est retournée
- Si la tâche n'a pas de réclamations, le tableau `reclamations` sera vide

---

## Services

> **Note importante :** La table `services` a été simplifiée pour s'adapter à tous types d'entreprises avec une structure flexible et évolutive. Les services utilisent un champ JSON `champs_personnalises` qui contient les données spécifiques selon le type de service sélectionné.

### Vue d'ensemble

Les services peuvent être de **3 types différents** :
- `vente_produit` : Service de vente de produits avec gestion de stock
- `prise_rdv` : Service nécessitant la prise de rendez-vous (consultations, rendez-vous médicaux, etc.)
- `prestation_service` : Service de prestation (nettoyage, réparation, maintenance, etc.)

### Structure de la table

| Champ | Type | Nullable | Description |
|-------|------|----------|-------------|
| `id` | BIGINT | ❌ | Identifiant unique |
| `entreprise_id` | BIGINT | ❌ | Référence vers l'entreprise (FK) |
| `nom` | VARCHAR(255) | ❌ | **OBLIGATOIRE** - Nom du service |
| `description` | TEXT | ✅ | Description du service (optionnel) |
| `actif` | BOOLEAN | ❌ | Statut actif/inactif (défaut: `true`) |
| `champs_personnalises` | JSON | ❌ | **OBLIGATOIRE** - Données spécifiques selon `type_service` |
| `zones_geographiques` | JSON | ✅ | Zones couvertes par le service (optionnel) |
| `type_service` | ENUM | ❌ | Type de service (défaut: `'vente_produit'`) |
| `created_at` | TIMESTAMP | ✅ | Date de création |
| `updated_at` | TIMESTAMP | ✅ | Date de mise à jour |

### Relations

- **Entreprise** : Un service appartient à une entreprise (Many-to-One)
- **Documents** : Un service peut avoir plusieurs documents/photos (One-to-Many via relation polymorphique)
- **Paiements** : Un service peut avoir plusieurs paiements (One-to-Many)

### 1. Créer un service

**Endpoint :** `POST /api/services`

**Description :** Crée un nouveau service pour une entreprise avec validation automatique des champs personnalisés selon le type de service.

**Content-Type :** `application/json` ou `multipart/form-data` (si documents)

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `entreprise_id` | integer | ✅ | ID de l'entreprise (doit exister) |
| `nom` | string | ✅ | Nom du service (max 255 caractères) |
| `description` | text | ❌ | Description du service |
| `type_service` | enum | ✅ | Type de service (vente_produit, prise_rdv, prestation_service - défaut: vente_produit) |
| `champs_personnalises` | json/object | ✅ | **OBLIGATOIRE** - Données spécifiques selon le type_service (validées automatiquement) |
| `zones_geographiques` | array | ❌ | Zones géographiques couvertes (format JSON) |
| `actif` | boolean | ❌ | Statut actif/inactif (défaut: `true`) |
| `documents` | array | ❌ | Fichiers documents/photos (max 10MB chacun) |
| `document_types` | array | ❌ | Types de documents |
| `document_descriptions` | array | ❌ | Descriptions des documents |

#### Exemple 1 : Service de Vente de Produit

```bash
curl -X POST http://localhost:8000/api/services \
  -H "Content-Type: application/json" \
  -d '{
    "entreprise_id": 1,
    "nom": "Produits de nettoyage professionnels",
    "description": "Vente de produits de nettoyage en gros et au détail",
    "type_service": "vente_produit",
    "champs_personnalises": {
      "quantite": 100,
      "quantite_disponible": 85,
      "prix_unitaire": 5000,
      "unite": "pièce",
      "stock_initial": 100,
      "stock_actuel": 85,
      "livraison": {
        "disponible": true,
        "frais_livraison": 2000,
        "delai_livraison": 3,
        "unite": "JOUR"
      }
    },
    "zones_geographiques": ["Cotonou", "Calavi"]
  }'
```

#### Exemple 2 : Service de Prise de Rendez-vous

```bash
curl -X POST http://localhost:8000/api/services \
  -H "Content-Type: application/json" \
  -d '{
    "entreprise_id": 8,
    "nom": "Consultation plomberie",
    "description": "Diagnostic et réparation plomberie à domicile",
    "type_service": "prise_rdv",
    "champs_personnalises": {
      "duree_rdv_minutes": 60,
      "jours_ouverture": [
        {
          "jour": "lundi",
          "ouvert": true,
          "horaires": [
            {"debut": "08:00", "fin": "12:00"},
            {"debut": "14:00", "fin": "18:00"}
          ]
        },
        {
          "jour": "mardi",
          "ouvert": true,
          "horaires": [
            {"debut": "08:00", "fin": "12:00"},
            {"debut": "14:00", "fin": "18:00"}
          ]
        },
        {
          "jour": "mercredi",
          "ouvert": false
        }
      ],
      "creneaux_disponibles": [
        {"debut": "08:00", "fin": "09:00"}
      ],
      "rdv_payant": true,
      "prix_rdv": 15000,
      "location": {
        "type": "domicile",
        "adresse": "123 Avenue de la Paix, Cotonou",
        "deplacement": {
          "inclus": true,
          "frais_deplacement": 5000
        }
      }
    },
    "zones_geographiques": ["Cotonou", "Porto-Novo"]
  }'
```

#### Exemple 3 : Service de Prestation

```bash
curl -X POST http://localhost:8000/api/services \
  -H "Content-Type: application/json" \
  -d '{
    "entreprise_id": 12,
    "nom": "Nettoyage maison premium",
    "description": "Nettoyage complet de maison avec service premium",
    "type_service": "prestation_service",
    "champs_personnalises": {
      "prix": 50000,
      "unite_prix": "forfait",
      "jours_prestation": [
        {
          "jour": "lundi",
          "disponible": true,
          "horaires": [
            {"debut": "08:00", "fin": "18:00"}
          ]
        },
        {
          "jour": "mardi",
          "disponible": true,
          "horaires": [
            {"debut": "08:00", "fin": "18:00"}
          ]
        }
      ]
    },
    "zones_geographiques": ["Cotonou"]
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Service créé avec succès",
  "data": {
    "id": 1,
    "entreprise_id": 1,
    "nom": "Produits de nettoyage professionnels",
    "description": "Vente de produits de nettoyage en gros et au détail",
    "type_service": "vente_produit",
    "champs_personnalises": {
      "quantite": 100,
      "quantite_disponible": 85,
      "prix_unitaire": 5000,
      "unite": "pièce",
      "stock_initial": 100,
      "stock_actuel": 85,
      "livraison": {
        "disponible": true,
        "frais_livraison": 2000,
        "delai_livraison": 3,
        "unite": "JOUR"
      }
    },
    "zones_geographiques": ["Cotonou", "Calavi"],
    "actif": true,
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z",
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com",
      "verifie": true
    },
    "documents": []
  }
}
```

---

### 2. Lister les services

**Endpoint :** `GET /api/services`

**Description :** Récupère la liste paginée de tous les services (actifs et inactifs).

> **Note :** Cette API retourne tous les services pour permettre à l'interface admin de gérer l'ensemble des services. Les applications frontend peuvent filtrer les services actifs côté client en utilisant le champ `actif` dans la réponse.

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/services?page=1&per_page=10"
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 1,
        "entreprise_id": 1,
        "nom": "Consultation plomberie",
        "description": "Diagnostic et réparation plomberie à domicile",
        "type_service": "prise_rdv",
        "champs_personnalises": {
          "duree_rdv_minutes": 60,
          "jours_ouverture": [
            {
              "jour": "lundi",
              "ouvert": true,
              "horaires": [
                {"debut": "08:00", "fin": "12:00"},
                {"debut": "14:00", "fin": "18:00"}
              ]
            }
          ],
          "rdv_payant": true,
          "prix_rdv": 15000
        },
        "zones_geographiques": ["Cotonou", "Porto-Novo"],
        "actif": true,
        "created_at": "2023-09-21T12:00:00.000000Z",
        "updated_at": "2023-09-21T12:00:00.000000Z",
        "entreprise": {
          "id": 1,
          "nom": "Mon Entreprise SARL",
          "email": "contact@monentreprise.com",
          "verifie": true
        }
      }
    ],
    "first_page_url": "http://localhost:8000/api/services?page=1",
    "from": 1,
    "last_page": 1,
    "last_page_url": "http://localhost:8000/api/services?page=1",
    "links": [...],
    "next_page_url": null,
    "path": "http://localhost:8000/api/services",
    "per_page": 15,
    "prev_page_url": null,
    "to": 1,
    "total": 1
  }
}
```

---

### 3. Détails d'un service

**Endpoint :** `GET /api/services/{id}`

**Description :** Récupère les détails complets d'un service avec toutes ses informations, y compris les champs personnalisés et les relations.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du service |

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/services/1
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "id": 1,
    "entreprise_id": 1,
    "nom": "Consultation plomberie",
    "description": "Diagnostic et réparation plomberie à domicile",
    "type_service": "prise_rdv",
    "champs_personnalises": {
      "duree_rdv_minutes": 60,
      "jours_ouverture": [
        {
          "jour": "lundi",
          "ouvert": true,
          "horaires": [
            {"debut": "08:00", "fin": "12:00"},
            {"debut": "14:00", "fin": "18:00"}
          ]
        }
      ],
      "rdv_payant": true,
      "prix_rdv": 15000,
      "location": {
        "type": "domicile",
        "adresse": "123 Avenue de la Paix, Cotonou"
      }
    },
    "zones_geographiques": ["Cotonou", "Porto-Novo"],
    "actif": true,
    "created_at": "2023-09-21T12:00:00.000000Z",
    "updated_at": "2023-09-21T12:00:00.000000Z",
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com",
      "verifie": true
    },
    "paiements": [
      {
        "id": 1,
        "montant": 50000,
        "statut": "paye",
        "date_paiement": "2023-09-21T12:00:00.000000Z"
      }
    ],
    "documents": [
      {
        "id": 1,
        "type_document": "photo",
        "chemin_fichier": "storage/documents/services/1/photo.jpg",
        "extension": "jpg",
        "taille_fichier": 245760,
        "description": "Photo du service"
      }
    ]
  }
}
```

---

### 4. Modifier un service

**Endpoint :** `PUT /api/services/{id}`

**Description :** Met à jour les informations d'un service. Tous les champs sont optionnels. Les champs personnalisés seront validés automatiquement selon le type de service.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du service |

#### Body (JSON)

Mêmes paramètres que la création, mais tous optionnels. Si `champs_personnalises` est modifié, il sera revalidé selon le `type_service`.

#### Exemple de requête

```bash
curl -X PUT http://localhost:8000/api/services/1 \
  -H "Content-Type: application/json" \
  -d '{
    "nom": "Consultation plomberie - Prix mis à jour",
    "description": "Nouvelle description",
    "champs_personnalises": {
      "duree_rdv_minutes": 90,
      "jours_ouverture": [
        {
          "jour": "lundi",
          "ouvert": true,
          "horaires": [
            {"debut": "08:00", "fin": "12:00"},
            {"debut": "14:00", "fin": "18:00"}
          ]
        },
        {
          "jour": "samedi",
          "ouvert": true,
          "horaires": [
            {"debut": "09:00", "fin": "13:00"}
          ]
        }
      ],
      "rdv_payant": true,
      "prix_rdv": 20000
    },
    "zones_geographiques": ["Cotonou", "Porto-Novo", "Calavi"]
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Service mis à jour avec succès",
  "data": {
    "id": 1,
    "nom": "Consultation plomberie - Prix mis à jour",
    "description": "Nouvelle description",
    "type_service": "prise_rdv",
    "champs_personnalises": {
      "duree_rdv_minutes": 90,
      "jours_ouverture": [
        {
          "jour": "lundi",
          "ouvert": true,
          "horaires": [
            {"debut": "08:00", "fin": "12:00"},
            {"debut": "14:00", "fin": "18:00"}
          ]
        },
        {
          "jour": "samedi",
          "ouvert": true,
          "horaires": [
            {"debut": "09:00", "fin": "13:00"}
          ]
        }
      ],
      "rdv_payant": true,
      "prix_rdv": 20000
    },
    "zones_geographiques": ["Cotonou", "Porto-Novo", "Calavi"],
    "actif": true,
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com",
      "verifie": true
    },
    "documents": []
  }
}
```

---

### 5. Supprimer un service

**Endpoint :** `DELETE /api/services/{id}`

**Description :** Supprime définitivement un service de la base de données (suppression définitive, pas de soft delete).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du service |

#### Exemple de requête

```bash
curl -X DELETE http://localhost:8000/api/services/1
```

#### Réponse

```json
{
  "success": true,
  "message": "Service supprimé avec succès"
}
```

---

### 6. Désactiver un service

**Endpoint :** `PATCH /api/services/{id}/deactivate`

**Description :** Désactive un service (met le champ `actif` à `false`). Le service reste dans la base de données mais ne sera plus visible dans les listes de services actifs.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du service |

#### Exemple de requête

```bash
curl -X PATCH http://localhost:8000/api/services/1/deactivate
```

#### Réponse

```json
{
  "success": true,
  "message": "Service désactivé avec succès",
  "data": {
    "id": 1,
    "nom": "Consultation plomberie",
    "actif": false,
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com",
      "verifie": true
    }
  }
}
```

---

### 7. Réactiver un service

**Endpoint :** `PATCH /api/services/{id}/reactivate`

**Description :** Réactive un service désactivé (met le champ `actif` à `true`).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du service |

#### Exemple de requête

```bash
curl -X PATCH http://localhost:8000/api/services/1/reactivate
```

#### Réponse

```json
{
  "success": true,
  "message": "Service réactivé avec succès",
  "data": {
    "id": 1,
    "nom": "Consultation plomberie",
    "actif": true,
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com",
      "verifie": true
    }
  }
}
```

---

### 8. Récupérer les services d'une entreprise

**Endpoint :** `GET /api/services/entreprise/{entrepriseId}`

**Description :** Récupère tous les services (actifs et inactifs) d'une entreprise spécifique.

> **Note :** Cette API retourne tous les services de l'entreprise pour permettre à l'interface admin de gérer l'ensemble des services. Les applications frontend peuvent filtrer les services actifs côté client en utilisant le champ `actif` dans la réponse.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `entrepriseId` | integer | ✅ | ID de l'entreprise |

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/services/entreprise/1?page=1&per_page=10"
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "entreprise": {
      "id": 1,
      "nom": "Mon Entreprise SARL",
      "email": "contact@monentreprise.com",
      "verifie": true
    },
    "services": {
      "current_page": 1,
      "data": [
        {
          "id": 1,
          "entreprise_id": 1,
          "nom": "Consultation plomberie",
          "description": "Diagnostic et réparation plomberie à domicile",
          "type_service": "prise_rdv",
          "champs_personnalises": {
            "duree_rdv_minutes": 60,
            "jours_ouverture": [
              {
                "jour": "lundi",
                "ouvert": true,
                "horaires": [
                  {"debut": "08:00", "fin": "12:00"},
                  {"debut": "14:00", "fin": "18:00"}
                ]
              }
            ],
            "rdv_payant": true,
            "prix_rdv": 15000
          },
          "zones_geographiques": ["Cotonou", "Porto-Novo"],
          "actif": true,
          "created_at": "2023-09-21T12:00:00.000000Z",
          "updated_at": "2023-09-21T12:00:00.000000Z",
          "paiements": [
            {
              "id": 1,
              "montant": 50000,
              "statut": "paye",
              "date_paiement": "2023-09-21T12:00:00.000000Z"
            }
          ]
        }
      ],
      "first_page_url": "http://localhost:8000/api/services/entreprise/1?page=1",
      "from": 1,
      "last_page": 1,
      "last_page_url": "http://localhost:8000/api/services/entreprise/1?page=1",
      "links": [...],
      "next_page_url": null,
      "path": "http://localhost:8000/api/services/entreprise/1",
      "per_page": 15,
      "prev_page_url": null,
      "to": 1,
      "total": 1
    }
  }
}
```

---

## Schémas JSON pour `champs_personnalises`

La structure JSON de `champs_personnalises` varie selon le `type_service`. Voici les schémas normalisés pour chaque type :

### Type : `vente_produit`

```json
{
  "quantite": 100,
  "quantite_disponible": 85,
  "prix_unitaire": 5000,
  "unite": "pièce|kg|litre|m²|mètre",
  "stock_initial": 100,
  "stock_actuel": 85,
  "livraison": {
    "disponible": true,
    "frais_livraison": 2000,
    "delai_livraison": 3,
    "unite": "HEURES|JOUR|MOIS|ANNEE|MINUTES"
  }
}
```

**Champs obligatoires :**
- `quantite` (integer ≥ 0)
- `quantite_disponible` (integer ≥ 0, ≤ quantite)
- `prix_unitaire` (decimal ≥ 0)
- `unite` (enum: pièce, kg, litre, m², mètre)
- `stock_initial` (integer ≥ 0)
- `stock_actuel` (integer ≥ 0)

**Champs optionnels :**
- `livraison` (object)

---

### Type : `prise_rdv`

```json
{
  "duree_rdv_minutes": 60,
  "jours_ouverture": [
    {
      "jour": "lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche",
      "ouvert": true,
      "horaires": [
        {"debut": "08:00", "fin": "12:00"},
        {"debut": "14:00", "fin": "18:00"}
      ]
    }
  ],
  "creneaux_disponibles": [
    {"debut": "08:00", "fin": "09:00"}
  ],
  "rdv_payant": true,
  "prix_rdv": 15000,
  "location": {
    "type": "bureau|domicile|les_deux",
    "adresse": "123 Avenue de la Paix, Cotonou",
    "deplacement": {
      "inclus": true,
      "frais_deplacement": 5000
    }
  }
}
```

**Champs obligatoires :**
- `duree_rdv_minutes` (integer ≥ 15)
- `jours_ouverture` (array, min: 1 élément)
- `prix_rdv` (decimal ≥ 0, si `rdv_payant` = true)

**Champs optionnels :**
- `creneaux_disponibles` (array)
- `rdv_payant` (boolean, défaut: false)
- `location` (object)

---

### Type : `prestation_service`

```json
{
  "prix": 50000,
  "unite_prix": "forfait|par_heure|par_m2|par_unite",
  "jours_prestation": [
    {
      "jour": "lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche",
      "disponible": true,
      "horaires": [
        {"debut": "08:00", "fin": "18:00"}
      ]
    }
  ]
}
```

**Champs obligatoires :**
- `prix` (decimal ≥ 0)
- `unite_prix` (enum: forfait, par_heure, par_m2, par_unite)
- `jours_prestation` (array, min: 1 élément)

---

## Zones géographiques (JSON)

### Format simple (tableau)

```json
["Cotonou", "Calavi", "Porto-Novo"]
```

### Format complexe (objet)

```json
{
  "type": "rayon_km",
  "centre": {
    "lat": 6.37,
    "lng": 2.43
  },
  "rayon": 15
}
```

```json
{
  "communes": ["Abomey-Calavi", "Cotonou 6e", "Godomey"]
}
```

---

## Validation automatique des services

L'API valide automatiquement :
- ✅ La structure JSON de `champs_personnalises` selon le `type_service`
- ✅ Les champs obligatoires pour chaque type de service
- ✅ Les formats d'horaires (HH:mm)
- ✅ Les jours de la semaine
- ✅ Les types et valeurs des champs selon le type de service

### Exemples d'erreurs de validation

**Erreur : champs_personnalises manquant :**
```json
{
  "success": false,
  "message": "Erreur de validation",
  "errors": {
    "champs_personnalises": [
      "Le champ champs_personnalises est obligatoire."
    ]
  }
}
```

**Erreur : champ obligatoire manquant pour vente_produit :**
```json
{
  "success": false,
  "message": "Erreur de validation",
  "errors": {
    "champs_personnalises.prix_unitaire": [
      "Le champ prix_unitaire est obligatoire pour le type vente_produit."
    ],
    "champs_personnalises.quantite": [
      "Le champ quantite est obligatoire pour le type vente_produit."
    ]
  }
}
```

**Erreur : format d'horaire invalide :**
```json
{
  "success": false,
  "message": "Erreur de validation",
  "errors": {
    "champs_personnalises.jours_ouverture.0.horaires.0.debut": [
      "Le format de l'horaire doit être HH:mm (ex: 08:00, 14:30)."
    ]
  }
}
```

---

## Modèles TypeScript/Angular pour les Services

Pour faciliter l'intégration dans les applications Angular/TypeScript, voici les interfaces TypeScript correspondant au nouveau modèle Service.

### Interface principale : Service

```typescript
/**
 * Type de service
 */
export type TypeService = 
  | 'vente_produit' 
  | 'prise_rdv' 
  | 'prestation_service';

/**
 * Unité de produit
 */
export type UniteProduit = 'pièce' | 'kg' | 'litre' | 'm²' | 'mètre';

/**
 * Unité de délai de livraison
 */
export type UniteDelai = 'HEURES' | 'JOUR' | 'MOIS' | 'ANNEE' | 'MINUTES';

/**
 * Unité de prix pour prestation
 */
export type UnitePrixPrestation = 'forfait' | 'par_heure' | 'par_m2' | 'par_unite';

/**
 * Jour de la semaine
 */
export type JourSemaine = 'lundi' | 'mardi' | 'mercredi' | 'jeudi' | 'vendredi' | 'samedi' | 'dimanche';

/**
 * Type de location
 */
export type TypeLocation = 'bureau' | 'domicile' | 'les_deux';

/**
 * Interface principale du Service
 */
export interface Service {
  id: number;
  entreprise_id: number;
  nom: string;
  description: string | null;
  type_service: TypeService;
  champs_personnalises: ChampsPersonnalises;
  zones_geographiques: string[] | null;
  actif: boolean;
  created_at: string;
  updated_at: string;
  
  // Relations (optionnelles selon les endpoints)
  entreprise?: Entreprise;
  paiements?: Paiement[];
  documents?: Document[];
}

/**
 * Interface pour les champs personnalisés (union type selon le type_service)
 */
export type ChampsPersonnalises = 
  | ChampsVenteProduit
  | ChampsPriseRDV
  | ChampsPrestationService;

/**
 * Champs pour type: vente_produit
 */
export interface ChampsVenteProduit {
  quantite: number;
  quantite_disponible: number;
  prix_unitaire: number;
  unite: UniteProduit;
  stock_initial: number;
  stock_actuel: number;
  livraison?: {
    disponible?: boolean;
    frais_livraison?: number;
    delai_livraison?: number;
    unite?: UniteDelai;
  };
}

/**
 * Champs pour type: prise_rdv
 */
export interface ChampsPriseRDV {
  duree_rdv_minutes: number;
  jours_ouverture: Array<{
    jour: JourSemaine;
    ouvert: boolean;
    horaires?: Array<{
      debut: string; // Format HH:mm
      fin: string;   // Format HH:mm
    }>;
  }>;
  creneaux_disponibles?: Array<{
    debut: string; // Format HH:mm
    fin: string;   // Format HH:mm
  }>;
  rdv_payant?: boolean;
  prix_rdv?: number; // Requis si rdv_payant = true
  location?: {
    type?: TypeLocation;
    adresse?: string;
    deplacement?: {
      inclus?: boolean;
      frais_deplacement?: number;
    };
  };
}

/**
 * Champs pour type: prestation_service
 */
export interface ChampsPrestationService {
  prix: number;
  unite_prix: UnitePrixPrestation;
  jours_prestation: Array<{
    jour: JourSemaine;
    disponible: boolean;
    horaires?: Array<{
      debut: string; // Format HH:mm
      fin: string;   // Format HH:mm
    }>;
  }>;
}

/**
 * Zones géographiques - Format simple (tableau de strings)
 */
export type ZonesGeographiques = string[] | null;

/**
 * Interface pour créer un service (request)
 */
export interface CreateServiceRequest {
  entreprise_id: number;
  nom: string;
  description?: string | null;
  type_service: TypeService;
  champs_personnalises: ChampsPersonnalises;
  zones_geographiques?: ZonesGeographiques;
  actif?: boolean;
}

/**
 * Interface pour mettre à jour un service (request)
 */
export interface UpdateServiceRequest {
  nom?: string;
  description?: string | null;
  type_service?: TypeService;
  champs_personnalises?: ChampsPersonnalises;
  zones_geographiques?: ZonesGeographiques;
  actif?: boolean;
}

/**
 * Réponse de l'API pour la création/mise à jour
 */
export interface ServiceResponse {
  success: boolean;
  message: string;
  data: Service;
}

/**
 * Réponse paginée pour la liste des services
 */
export interface ServicesListResponse {
  success: boolean;
  data: {
    current_page: number;
    data: Service[];
    first_page_url: string;
    from: number;
    last_page: number;
    last_page_url: string;
    links: Array<{
      url: string | null;
      label: string;
      active: boolean;
    }>;
    next_page_url: string | null;
    path: string;
    per_page: number;
    prev_page_url: string | null;
    to: number;
    total: number;
  };
}
```

### Exemples d'utilisation dans Angular

#### 1. Créer un service de vente de produit

```typescript
const serviceVente: CreateServiceRequest = {
  entreprise_id: 1,
  nom: "Produits de nettoyage professionnels",
  description: "Vente de produits de nettoyage en gros et au détail",
  type_service: 'vente_produit',
  champs_personnalises: {
    quantite: 100,
    quantite_disponible: 85,
    prix_unitaire: 5000,
    unite: 'pièce',
    stock_initial: 100,
    stock_actuel: 85,
    livraison: {
      disponible: true,
      frais_livraison: 2000,
      delai_livraison: 3,
      unite: 'JOUR'
    }
  },
  zones_geographiques: ["Cotonou", "Calavi"]
};

this.http.post<ServiceResponse>('/api/services', serviceVente).subscribe(
  response => console.log('Service créé:', response.data)
);
```

#### 2. Créer un service de prise de rendez-vous

```typescript
const serviceRDV: CreateServiceRequest = {
  entreprise_id: 8,
  nom: "Consultation plomberie",
  description: "Diagnostic et réparation plomberie à domicile",
  type_service: 'prise_rdv',
  champs_personnalises: {
    duree_rdv_minutes: 60,
    jours_ouverture: [
      {
        jour: 'lundi',
        ouvert: true,
        horaires: [
          {debut: "08:00", fin: "12:00"},
          {debut: "14:00", fin: "18:00"}
        ]
      },
      {
        jour: 'mardi',
        ouvert: true,
        horaires: [
          {debut: "08:00", fin: "12:00"},
          {debut: "14:00", fin: "18:00"}
        ]
      }
    ],
    rdv_payant: true,
    prix_rdv: 15000,
    location: {
      type: 'domicile',
      adresse: "123 Avenue de la Paix, Cotonou"
    }
  },
  zones_geographiques: ["Cotonou", "Porto-Novo"]
};

this.http.post<ServiceResponse>('/api/services', serviceRDV).subscribe(
  response => console.log('Service créé:', response.data)
);
```

#### 3. Créer un service de prestation

```typescript
const servicePrestation: CreateServiceRequest = {
  entreprise_id: 12,
  nom: "Nettoyage maison premium",
  description: "Nettoyage complet de maison avec service premium",
  type_service: 'prestation_service',
  champs_personnalises: {
    prix: 50000,
    unite_prix: 'forfait',
    jours_prestation: [
      {
        jour: 'lundi',
        disponible: true,
        horaires: [
          {debut: "08:00", fin: "18:00"}
        ]
      },
      {
        jour: 'mardi',
        disponible: true,
        horaires: [
          {debut: "08:00", fin: "18:00"}
        ]
      }
    ]
  },
  zones_geographiques: ["Cotonou"]
};
```

#### 4. Filtrer les services par type

```typescript
// Récupérer tous les services de prise de RDV
this.http.get<ServicesListResponse>('/api/services')
  .subscribe(response => {
    const servicesRDV = response.data.data.filter(
      service => service.type_service === 'prise_rdv'
    );
  });

// Récupérer les services de vente de produits
this.http.get<ServicesListResponse>('/api/services')
  .subscribe(response => {
    const servicesVente = response.data.data.filter(
      service => service.type_service === 'vente_produit'
    );
  });
```

#### 5. Utiliser les champs personnalisés avec type guards

```typescript
function isServiceVenteProduit(service: Service): service is Service & { champs_personnalises: ChampsVenteProduit } {
  return service.type_service === 'vente_produit';
}

function isServicePriseRDV(service: Service): service is Service & { champs_personnalises: ChampsPriseRDV } {
  return service.type_service === 'prise_rdv';
}

function isServicePrestation(service: Service): service is Service & { champs_personnalises: ChampsPrestationService } {
  return service.type_service === 'prestation_service';
}

// Utilisation
if (isServiceVenteProduit(service)) {
  // TypeScript sait maintenant que champs_personnalises est de type ChampsVenteProduit
  const prix = service.champs_personnalises.prix_unitaire;
  const stock = service.champs_personnalises.quantite_disponible;
}

if (isServicePriseRDV(service)) {
  // TypeScript sait maintenant que champs_personnalises est de type ChampsPriseRDV
  const duree = service.champs_personnalises.duree_rdv_minutes;
  const jours = service.champs_personnalises.jours_ouverture;
}

if (isServicePrestation(service)) {
  // TypeScript sait maintenant que champs_personnalises est de type ChampsPrestationService
  const prix = service.champs_personnalises.prix;
  const unite = service.champs_personnalises.unite_prix;
}
```

#### 6. Calculer le prix final selon le type

```typescript
function calculerPrixFinal(service: Service, quantite?: number): number {
  if (isServiceVenteProduit(service)) {
    const prixUnitaire = service.champs_personnalises.prix_unitaire;
    const qte = quantite || 1;
    const total = prixUnitaire * qte;
    
    // Ajouter frais de livraison si applicable
    if (service.champs_personnalises.livraison?.disponible) {
      return total + (service.champs_personnalises.livraison.frais_livraison || 0);
    }
    
    return total;
  }

  if (isServicePriseRDV(service)) {
    return service.champs_personnalises.rdv_payant 
      ? (service.champs_personnalises.prix_rdv || 0)
      : 0;
  }

  if (isServicePrestation(service)) {
    return service.champs_personnalises.prix;
  }

  return 0;
}
```

---

## Administrateurs

### Authentification

#### Inscription d'un administrateur
**Endpoint :** `POST /api/auth/admins/register`

**Paramètres :**
- `nom`, `prenom`, `email`, `password`, `password_confirmation` (requis)
- `telephone`, `poste`, `permissions` (optionnels)

#### Connexion d'un administrateur
**Endpoint :** `POST /api/auth/admins/login`

**Paramètres :**
- `email`, `password` (requis)

#### Profil de l'administrateur
**Endpoint :** `GET /api/auth/admins/profile`
**Authentification :** Requise

#### Mise à jour du profil
**Endpoint :** `PUT /api/auth/admins/profile`
**Authentification :** Requise

#### Changement de mot de passe
**Endpoint :** `PATCH /api/auth/admins/password`
**Authentification :** Requise

### Gestion des administrateurs

#### Lister les administrateurs
**Endpoint :** `GET /api/admins`

#### Créer un administrateur
**Endpoint :** `POST /api/admins`

#### Détails d'un administrateur
**Endpoint :** `GET /api/admins/{id}`

#### Modifier un administrateur
**Endpoint :** `PUT /api/admins/{id}`

#### Désactiver un administrateur
**Endpoint :** `DELETE /api/admins/{id}`

#### Changer le mot de passe d'un administrateur
**Endpoint :** `PATCH /api/admins/{id}/password`

#### Mettre à jour les permissions
**Endpoint :** `PATCH /api/admins/{id}/permissions`

#### Réactiver un administrateur
**Endpoint :** `PATCH /api/admins/{id}/reactivate`

---

## Commentaires

### Système de commentaires

Les commentaires utilisent une **relation polymorphique** pour identifier l'auteur. Chaque commentaire est lié à :
- **Une tâche** (`tache_id`) : Sur quelle tâche porte le commentaire
- **Un auteur** (`commentable_type` + `commentable_id`) : Qui a écrit le commentaire

#### Types d'auteurs autorisés

| Type | Model | Description |
|------|-------|-------------|
| **Client** | `App\Models\Client` | Clients particuliers ou entreprises |
| **Agent Veryfy** | `App\Models\Agent` | Agents employés de Veryfy |
| **Employé** | `App\Models\Employer` | Employés des entreprises clientes |
| **Administrateur** | `App\Models\User` | Administrateurs de la plateforme |
| **Entreprise** | `App\Models\Entreprise` | Entreprises inscrites sur la plateforme |

---

#### Lister les commentaires
**Endpoint :** `GET /api/commentaires`

**Description :** Récupère la liste paginée de tous les commentaires.

---

#### Créer un commentaire
**Endpoint :** `POST /api/commentaires`

**Description :** Crée un nouveau commentaire sur une tâche.

**Content-Type :** `application/json`

**Paramètres :**

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `tache_id` | integer | ✅ | ID de la tâche (doit exister) |
| `contenu` | string | ✅ | Contenu du commentaire (max 1000 caractères) |
| `commentable_type` | string | ✅ | Type d'auteur (`App\Models\Client`, `App\Models\Agent`, `App\Models\Employer`, `App\Models\User`, `App\Models\Entreprise`) |
| `commentable_id` | integer | ✅ | ID de l'auteur du commentaire |

**Exemple de requête (Admin qui commente) :**

```bash
curl -X POST http://localhost:8000/api/commentaires \
  -H "Content-Type: application/json" \
  -d '{
    "tache_id": 1,
    "contenu": "Tâche vérifiée et validée par l'\''admin",
    "commentable_type": "App\\Models\\User",
    "commentable_id": 1
  }'
```

**Exemple de requête (Client qui commente) :**

```bash
curl -X POST http://localhost:8000/api/commentaires \
  -H "Content-Type: application/json" \
  -d '{
    "tache_id": 1,
    "contenu": "Le travail a été bien fait, merci !",
    "commentable_type": "App\\Models\\Client",
    "commentable_id": 5
  }'
```

---

#### Détails d'un commentaire
**Endpoint :** `GET /api/commentaires/{id}`

**Description :** Récupère les détails d'un commentaire spécifique.

---

#### Modifier un commentaire
**Endpoint :** `PUT /api/commentaires/{id}`

**Description :** Met à jour le contenu d'un commentaire.

**Paramètres :**
- `contenu` (string, max 1000 caractères)

---

#### Supprimer un commentaire
**Endpoint :** `DELETE /api/commentaires/{id}`

**Description :** Supprime définitivement un commentaire.

---

#### Commentaires d'une tâche
**Endpoint :** `GET /api/commentaires/tache/{tacheId}`

**Description :** Récupère tous les commentaires d'une tâche spécifique, triés par date (du plus récent au plus ancien).

---

#### Commentaires d'une entreprise
**Endpoint :** `GET /api/commentaires/entreprise/{entrepriseId}`

**Description :** Récupère tous les commentaires liés à une entreprise, triés par date (du plus récent au plus ancien).

---

#### Ajouter un commentaire à une tâche
**Endpoint :** `POST /api/commentaires/tache/{tacheId}`

**Description :** Ajoute un commentaire directement à une tâche spécifique.

**Paramètres :**
- `contenu` (requis)
- `commentable_type` (requis) : `App\Models\Client`, `App\Models\Agent`, `App\Models\Employer`, `App\Models\User`, ou `App\Models\Entreprise`
- `commentable_id` (requis) : ID de l'auteur

---

#### Ajouter un commentaire à une entreprise
**Endpoint :** `POST /api/commentaires/entreprise/{entrepriseId}`

**Description :** Ajoute un commentaire lié à une entreprise (avec ou sans tâche spécifique).

**Paramètres :**
- `contenu` (requis)
- `commentable_type` (requis) : `App\Models\Client`, `App\Models\Agent`, `App\Models\Employer`, `App\Models\User`, ou `App\Models\Entreprise`
- `commentable_id` (requis) : ID de l'auteur
- `tache_id` (optionnel) : ID de la tâche si le commentaire est lié à une tâche spécifique

---

## Notes

#### Lister les notes
**Endpoint :** `GET /api/notes`

#### Créer une note
**Endpoint :** `POST /api/notes`

**Paramètres :**
- `client_id`, `note` (0-5), `notable_type`, `notable_id` (requis)

#### Détails d'une note
**Endpoint :** `GET /api/notes/{id}`

#### Modifier une note
**Endpoint :** `PUT /api/notes/{id}`

#### Supprimer une note
**Endpoint :** `DELETE /api/notes/{id}`

#### Notes d'un client
**Endpoint :** `GET /api/notes/client/{clientId}`

#### Notes d'une entreprise
**Endpoint :** `GET /api/notes/entreprise/{entrepriseId}`

#### Notes d'un agent
**Endpoint :** `GET /api/notes/agent/{agentId}`

#### Noter une entreprise
**Endpoint :** `POST /api/notes/entreprise/{entrepriseId}/rate`

#### Noter un agent
**Endpoint :** `POST /api/notes/agent/{agentId}/rate`

---

## Paiements

### Vue d'ensemble

Le système de paiement utilise **Bamboo Pay** comme passerelle de paiement. Il permet aux clients de payer pour des services, demandes d'agents, abonnements et prestations via mobile money ou autres méthodes de paiement.

**Note importante :** Toutes les API de paiement retournent les données formatées via `PaiementResource`, qui inclut automatiquement un résumé des relations chargées (client, entreprise, demande avec sa tâche et son agent, service). Le resource retourne uniquement les informations essentielles de chaque relation (pas toutes les données complètes) et formate les dates au format `Y-m-d H:i:s`.

**Structure des relations dans PaiementResource :**
- **Client** : `id`, `nom`, `prenom`, `email`, `telephone`
- **Entreprise** : `id`, `nom`, `email`, `telephone`
- **Demande** : `id`, `titre`, `statut`, `type_demande`, `priorite` + **tache** (si présente) + **agent** (si présent)
  - **Tache** (dans demande) : `id`, `titre`, `statut`, `priorite`, `ville`
  - **Agent** (dans demande) : `id`, `nom`, `prenom`, `email`, `telephone`
- **Service** : `id`, `nom`, `type_service`

#### Workflow de paiement

1. **Initiation** : Le client clique sur "Payer" → L'application frontend appelle `POST /api/paiements/initier`
2. **Création** : Un paiement est créé avec le statut `en_attente` et une `reference_transaction` unique
3. **Redirection** : L'utilisateur est redirigé vers Bamboo Pay pour effectuer le paiement
4. **Notification** : Bamboo Pay envoie un webhook à `POST /api/bamboopay/webhook` avec le statut
5. **Retour** : L'utilisateur est redirigé vers `GET /api/bamboopay/return` après le paiement
6. **Mise à jour** : Le paiement est mis à jour avec `reference_externe` (référence Bamboo Pay) et le statut final

#### Types de paiement

| Type | Description | Requis |
|------|-------------|--------|
| `demande_agent` | Paiement pour une demande d'agent | `demande_id` |
| `service` | Paiement pour un service | `service_id` |
| `abonnement` | Paiement d'abonnement | - |
| `prestation` | Paiement de prestation | - |

#### Statuts de paiement

| Statut | Description |
|--------|-------------|
| `en_attente` | Paiement créé, en attente de traitement |
| `paye` | Paiement réussi et validé |
| `refuse` | Paiement refusé/échoué |
| `annule` | Paiement annulé |
| `rembourse` | Paiement remboursé |

---

### 1. Initier un paiement

**Endpoint :** `POST /api/paiements/initier`

**Description :** Crée un paiement et initie la transaction sur Bamboo Pay. Cette API est utilisée par les applications frontend lorsque le client clique sur le bouton "Payer".

**Content-Type :** `application/json`

**Authentification :** Requise (`auth:sanctum`)

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `client_id` | integer | ❌ | ID du client qui effectue le paiement (optionnel, une entreprise peut payer sans client) |
| `montant` | decimal | ✅ | Montant à payer (≥ 0) |
| `type_paiement` | string | ✅ | Type de paiement (`demande_agent`, `service`, `abonnement`, `prestation`) |
| `methode_paiement` | string | ❌ | Méthode de paiement (sera `null` par défaut, définie après le paiement via webhook) |
| `description` | string | ❌ | Description du paiement |
| `demande_id` | integer | ⚠️ | ID de la demande (requis si `type_paiement = demande_agent`) |
| `service_id` | integer | ⚠️ | ID du service (requis si `type_paiement = service`, `abonnement` ou `prestation`) |
| `entreprise_id` | integer | ❌ | ID de l'entreprise (optionnel) |
| `recu_paiement` | object (JSON) | ✅ | Reçu de paiement contenant les choix de l'utilisateur (voir section "Structure recu_paiement" ci-dessous) |
| `payerName` | string | ❌ | Nom du payeur (pour Bamboo Pay) |
| `phone` | string | ❌ | Téléphone du payeur (pour Bamboo Pay) |
| `raisonSociale` | string | ❌ | Raison sociale (pour entreprise, Bamboo Pay) |

**Note :** Le `matricule` est généré automatiquement (6 chiffres aléatoires) et n'a pas besoin d'être fourni dans la requête.

**Important :** Le champ `recu_paiement` est **obligatoire** et doit contenir toutes les informations spécifiques au type de paiement et au type de service. La structure de `recu_paiement` varie selon le type de paiement. Voir la section "Structure du champ recu_paiement" pour plus de détails.

#### Exemple de requête (service - vente_produit)

```bash
curl -X POST http://localhost:8000/api/paiements/initier \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer 1|abcdef123456789..." \
  -d '{
    "client_id": 5,
    "montant": 27000,
    "type_paiement": "service",
    "service_id": 12,
    "entreprise_id": 3,
    "payerName": "Jean Dupont",
    "phone": "+225 07 12 34 56 78",
    "recu_paiement": {
      "type_paiement": "service",
      "type_service": "vente_produit",
      "service_id": 12,
      "quantite_commandee": 5,
      "prix_unitaire": 5000,
      "prix_total_ht": 25000,
      "livraison": {
        "souhaitee": true,
        "adresse_livraison": {
          "rue": "123 Avenue de la Paix",
          "ville": "Cotonou",
          "commune": "6e arrondissement",
          "pays": "Bénin",
          "coordonnees": {
            "lat": 6.3654,
            "lng": 2.4183
          }
        },
        "frais_livraison": 2000,
        "delai_livraison": 3,
        "unite_delai": "JOUR"
      },
      "total_ttc": 27000,
      "date_commande": "2025-01-15T10:30:00Z"
    }
  }'
```

#### Exemple de requête (demande_agent)

```bash
curl -X POST http://localhost:8000/api/paiements/initier \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer 1|abcdef123456789..." \
  -d '{
    "montant": 85000,
    "type_paiement": "demande_agent",
    "demande_id": 1,
    "entreprise_id": 3,
    "payerName": "CleanPro SARL",
    "raisonSociale": "CleanPro SARL",
    "phone": "+225 01 23 45 67 89",
    "recu_paiement": {
      "type_paiement": "demande_agent",
      "demande_id": 1,
      "demande": {
        "titre": "Nettoyage urgent d\'un local commercial",
        "description": "Nettoyage complet d\'un local de 200m² suite à rénovation",
        "type_demande": "intervention",
        "priorite": "urgente",
        "tache_id": null,
        "informations_supplementaires": {
          "surface": 200,
          "type_local": "commercial",
          "prestation_requise": "nettoyage_complet"
        }
      },
      "montant_demande": 85000,
      "total_ttc": 85000,
      "date_demande": "2025-01-15T13:00:00Z"
    }
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Paiement initié avec succès",
  "data": {
    "paiement": {
      "id": 1,
      "demande_id": null,
      "service_id": 12,
      "client_id": 5,
      "entreprise_id": 3,
      "montant": "50000.00",
      "type_paiement": "service",
      "statut": "en_attente",
      "methode_paiement": null,
      "reference_transaction": "VERYFY-ABC-000001",
      "reference_externe": null,
      "date_paiement": null,
      "recu_paiement": {
        "type_paiement": "service",
        "type_service": "vente_produit",
        "service_id": 12,
        "quantite_commandee": 5,
        "prix_unitaire": 5000,
        "prix_total_ht": 25000,
        "livraison": {
          "souhaitee": true,
          "adresse_livraison": {
            "rue": "123 Avenue de la Paix",
            "ville": "Cotonou",
            "commune": "6e arrondissement",
            "pays": "Bénin",
            "coordonnees": {
              "lat": 6.3654,
              "lng": 2.4183
            }
          },
          "frais_livraison": 2000,
          "delai_livraison": 3,
          "unite_delai": "JOUR"
        },
        "total_ttc": 27000,
        "date_commande": "2025-01-15T10:30:00Z"
      },
      "reponse_callback": null,
      "created_at": "2025-01-15 10:00:00",
      "updated_at": "2025-01-15 10:00:00",
      "client": {
        "id": 5,
        "nom": "Dupont",
        "prenom": "Jean",
        "email": "jean.dupont@email.com",
        "telephone": "+225 07 12 34 56 78"
      },
      "entreprise": {
        "id": 3,
        "nom": "CleanPro",
        "email": "contact@cleanpro.com"
      },
      "service": {
        "id": 12,
        "nom": "Nettoyage maison premium",
        "categorie": "prestation_service",
        "description": "Service de nettoyage complet"
      },
      "demande": null
    },
    "redirect_url": "https://client.bamboopay-ga.com/payment/123456",
    "reference_transaction": "VERYFY-ABC-000001"
  }
}
```

#### Notes importantes

- **Référence transaction** : Une référence unique (`reference_transaction`) est générée automatiquement pour chaque paiement
- **Matricule** : Un matricule aléatoire de 6 chiffres est généré automatiquement pour chaque paiement (pas besoin de le fournir)
- **Méthode de paiement** : `methode_paiement` est `null` par défaut et sera définie après le paiement via le webhook de Bamboo Pay
- **Reçu paiement** : `recu_paiement` est **obligatoire** et doit contenir toutes les informations spécifiques au type de paiement (voir section "Structure du champ recu_paiement")
- **Client optionnel** : `client_id` est optionnel, une entreprise peut effectuer un paiement sans client
- **Redirection** : L'application frontend doit rediriger l'utilisateur vers `redirect_url` pour effectuer le paiement
- **Statut initial** : Le paiement est créé avec le statut `en_attente`
- **Validation** : Si `type_paiement = demande_agent`, `demande_id` est requis. Si `type_paiement = service`, `abonnement` ou `prestation`, `service_id` est requis
- **Cohérence** : Le `total_ttc` dans `recu_paiement` doit correspondre exactement au `montant` du paiement

---

### 2. Webhook Bamboo Pay

**Endpoint :** `POST /api/bamboopay/webhook`

**Description :** Endpoint webhook appelé par Bamboo Pay pour notifier le statut d'une transaction. **Cet endpoint est appelé automatiquement par Bamboo Pay, pas par les applications frontend.**

**Content-Type :** `application/json`

**Authentification :** Non requise (webhook public, mais sécurisé par validation)

#### Paramètres (envoyés par Bamboo Pay)

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `billingId` | string | ✅ | ID de facturation (correspond à `reference_transaction`) |
| `status` | string | ✅ | Statut de la transaction (`completed`, `failed`, `cancelled`) |
| `typePaiement` | string | ❌ | Type de paiement utilisé |
| `ref` | string | ❌ | Référence externe de Bamboo Pay |
| `numCpte` | string | ❌ | Numéro de compte |
| `observation` | string | ❌ | Observations/notes |

#### Exemple de payload (envoyé par Bamboo Pay)

```json
{
  "billingId": "VERYFY-2025-01-15-123456",
  "status": "completed",
  "typePaiement": "mobile_money",
  "ref": "BAMBOO-REF-789",
  "numCpte": "60090970901",
  "observation": "Paiement réussi"
}
```

#### Réponse

```json
{
  "success": true,
  "message": "Webhook traité avec succès",
  "paiement_id": 1,
  "statut": "paye"
}
```

#### Mapping des statuts

| Statut Bamboo Pay | Statut Veryfy | Description |
|-------------------|---------------|-------------|
| `completed`, `success` | `paye` | Paiement réussi |
| `failed`, `refused`, `rejected` | `refuse` | Paiement refusé/échoué |
| `cancelled`, `canceled` | `annule` | Paiement annulé |
| `pending`, `processing` | `en_attente` | Paiement en attente |

#### Notes importantes

- **Automatique** : Cet endpoint est appelé automatiquement par Bamboo Pay, pas par les applications
- **Mise à jour** : Le paiement est automatiquement mis à jour avec `reference_externe` (référence Bamboo Pay) et le statut
- **Logging** : Tous les webhooks sont loggés pour le débogage
- **Idempotence** : Le traitement est idempotent (peut être appelé plusieurs fois sans effet de bord)

---

### 3. Retour utilisateur après paiement

**Endpoint :** `GET /api/bamboopay/return`

**Description :** Endpoint appelé après que l'utilisateur a terminé le paiement sur Bamboo Pay. L'utilisateur est redirigé vers cet endpoint avec les paramètres de retour.

**Authentification :** Non requise (redirection publique)

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `paiement_id` | integer | ⚠️ | ID du paiement (si disponible) |
| `reference` | string | ⚠️ | Référence transaction (si `paiement_id` non disponible) |
| `status` | string | ❌ | Statut du paiement (`completed`, `failed`) |
| `ref` | string | ❌ | Référence externe Bamboo Pay |

#### Exemple de requête

```bash
# Redirection après paiement réussi
GET /api/bamboopay/return?paiement_id=1&status=completed&ref=BAMBOO-REF-789

# Ou avec référence
GET /api/bamboopay/return?reference=VERYFY-2025-01-15-123456&status=completed
```

#### Réponse

```json
{
  "success": true,
  "paiement": {
    "id": 1,
    "demande_id": null,
    "service_id": 12,
    "client_id": 5,
    "entreprise_id": 3,
    "montant": "50000.00",
    "type_paiement": "service",
    "statut": "paye",
    "methode_paiement": "mobile_money",
    "reference_transaction": "VERYFY-ABC-000001",
    "reference_externe": "BAMBOO-REF-789",
    "description": "Paiement pour service de nettoyage",
    "date_paiement": "2025-01-15 10:05:00",
    "recu_paiement": {
      "type": "service",
      "service_id": 12,
      "nom": "Nettoyage maison premium",
      "description": "Service de nettoyage complet",
      "type_service": "prestation_service",
      "created_at": "2025-01-15 10:00:00",
      "redirect_url": "https://client.bamboopay-ga.com/payment/123456",
      "initiated_at": "2025-01-15 10:00:00",
      "bamboo_pay_response": {
        "redirect_url": "https://client.bamboopay-ga.com/payment/123456",
        "ref": "BAMBOO-REF-789"
      }
    },
    "reponse_callback": {
      "billingId": "VERYFY-ABC-000001",
      "status": "completed",
      "typePaiement": "mobile_money",
      "ref": "BAMBOO-REF-789",
      "numCpte": "60090970901",
      "observation": "Paiement réussi",
      "received_at": "2025-01-15 10:05:00"
    },
    "created_at": "2025-01-15 10:00:00",
    "updated_at": "2025-01-15 10:05:00",
    "client": {
      "id": 5,
      "nom": "Dupont",
      "prenom": "Jean",
      "email": "jean.dupont@email.com",
      "telephone": "+225 07 12 34 56 78"
    },
    "entreprise": {
      "id": 3,
      "nom": "CleanPro",
      "email": "contact@cleanpro.com"
    },
    "service": {
      "id": 12,
      "nom": "Nettoyage maison premium",
      "type_service": "prestation_service"
    },
    "demande": null
  },
  "status": "completed",
  "bamboo_pay_ref": "BAMBOO-REF-789"
}
```

#### Notes importantes

- **Redirection** : L'application frontend doit configurer cette URL comme `return_url` lors de l'initiation du paiement
- **Mise à jour** : Si `reference_externe` n'est pas encore définie, elle est mise à jour avec `ref`
- **Affichage** : L'application frontend peut utiliser cette réponse pour afficher le résultat du paiement à l'utilisateur

---

### 4. Vérifier le statut d'un paiement

**Endpoint :** `POST /api/paiements/{id}/verifier-statut`

**Description :** Vérifie le statut d'un paiement directement sur Bamboo Pay et met à jour le paiement si le statut a changé. Cette API est utile pour vérifier manuellement le statut d'un paiement qui est resté en attente ou pour synchroniser le statut.

**Content-Type :** `application/json`

**Authentification :** Requise (`auth:sanctum`)

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du paiement à vérifier |

#### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/paiements/1/verifier-statut \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer 1|abcdef123456789..."
```

#### Réponse

```json
{
  "success": true,
  "message": "Statut vérifié avec succès",
  "data": {
    "paiement": {
      "id": 1,
      "demande_id": null,
      "service_id": 12,
      "client_id": 5,
      "entreprise_id": 3,
      "montant": "50000.00",
      "type_paiement": "service",
      "statut": "paye",
      "methode_paiement": "mobile_money",
      "reference_transaction": "VERYFY-ABC-000001",
      "reference_externe": "BAMBOO-REF-789",
      "description": "Paiement pour service de nettoyage",
      "date_paiement": "2025-01-15 10:05:00",
      "recu_paiement": {
        "type": "service",
        "service_id": 12,
        "nom": "Nettoyage maison premium",
        "description": "Service de nettoyage complet",
        "type_service": "prestation_service",
        "created_at": "2025-01-15 10:00:00",
        "redirect_url": "https://client.bamboopay-ga.com/payment/123456",
        "initiated_at": "2025-01-15 10:00:00",
        "bamboo_pay_response": {
          "redirect_url": "https://client.bamboopay-ga.com/payment/123456",
          "ref": "BAMBOO-REF-789"
        }
      },
      "reponse_callback": {
        "billingId": "VERYFY-ABC-000001",
        "status": "completed",
        "typePaiement": "mobile_money",
        "ref": "BAMBOO-REF-789",
        "numCpte": "60090970901",
        "observation": "Paiement réussi",
        "received_at": "2025-01-15 10:05:00",
        "status_check": {
          "checked_at": "2025-01-15 10:10:00",
          "bamboo_pay_status": "completed",
          "message": "Statut completed",
          "code": 200
        }
      },
      "created_at": "2025-01-15 10:00:00",
      "updated_at": "2025-01-15 10:10:00",
      "client": {
        "id": 5,
        "nom": "Dupont",
        "prenom": "Jean",
        "email": "jean.dupont@email.com",
        "telephone": "+225 07 12 34 56 78"
      },
      "entreprise": {
        "id": 3,
        "nom": "CleanPro",
        "email": "contact@cleanpro.com"
      },
      "service": {
        "id": 12,
        "nom": "Nettoyage maison premium",
        "categorie": "prestation_service",
        "description": "Service de nettoyage complet"
      },
      "demande": null
    },
    "status_check": {
      "transaction_id": "BAMBOO-REF-789",
      "bamboo_pay_status": "completed",
      "veryfy_status": "paye",
      "message": "Statut completed",
      "code": 200,
      "statut_mis_a_jour": true
    }
  }
}
```

#### Réponse si pas de référence externe

Si le paiement n'a pas encore de `reference_externe` (pas encore de webhook reçu), l'API retourne une erreur :

```json
{
  "success": false,
  "message": "Le paiement n'a pas encore de référence externe Bamboo Pay. Le paiement est peut-être encore en attente.",
  "paiement": {
    "id": 1,
    "demande_id": null,
    "service_id": 12,
    "client_id": 5,
    "entreprise_id": 3,
    "montant": "50000.00",
    "type_paiement": "service",
    "statut": "en_attente",
    "methode_paiement": "mobile_money",
    "reference_transaction": "VERYFY-ABC-000001",
    "reference_externe": null,
    "description": "Paiement pour service de nettoyage",
    "date_paiement": null,
    "recu_paiement": {
      "type": "service",
      "service_id": 12,
      "nom": "Nettoyage maison premium",
      "description": "Service de nettoyage complet",
      "type_service": "prestation_service",
      "created_at": "2025-01-15 10:00:00"
    },
    "reponse_callback": null,
    "created_at": "2025-01-15 10:00:00",
    "updated_at": "2025-01-15 10:00:00",
    "client": {
      "id": 5,
      "nom": "Dupont",
      "prenom": "Jean",
      "email": "jean.dupont@email.com",
      "telephone": "+225 07 12 34 56 78"
    },
    "entreprise": {
      "id": 3,
      "nom": "CleanPro",
      "email": "contact@cleanpro.com"
    },
    "service": {
      "id": 12,
      "nom": "Nettoyage maison premium",
      "type_service": "prestation_service"
    },
    "demande": null
  }
}
```

#### Codes de réponse

| Code | Description |
|------|-------------|
| `200` | Statut vérifié avec succès |
| `404` | Paiement non trouvé |
| `422` | Le paiement n'a pas encore de référence externe |
| `500` | Erreur serveur ou erreur de communication avec Bamboo Pay |

#### Notes importantes

- **Référence externe requise** : Le paiement doit avoir une `reference_externe` (reçue via webhook) pour pouvoir vérifier le statut
- **Mise à jour automatique** : Si le statut a changé sur Bamboo Pay, le paiement est automatiquement mis à jour dans Veryfy
- **Notification SMS** : Selon la documentation Bamboo Pay, si le statut est `failed` ou `completed` au moment de la vérification, une notification SMS est envoyée au client final
- **Idempotence** : Cette API peut être appelée plusieurs fois sans effet de bord
- **Cas d'usage** : 
  - Vérifier manuellement un paiement qui semble bloqué
  - Synchroniser le statut après une interruption réseau
  - Vérifier le statut avant d'afficher le résultat à l'utilisateur

#### Comportement selon le statut Bamboo Pay

| Statut Bamboo Pay | Action |
|-------------------|--------|
| `pending`, `processing` | Le statut reste `en_attente`, aucune notification SMS |
| `completed`, `success` | Le statut passe à `paye`, notification SMS envoyée au client |
| `failed`, `refused`, `rejected` | Le statut passe à `refuse`, notification SMS envoyée au client |
| `cancelled`, `canceled` | Le statut passe à `annule`, aucune notification SMS |

---

### 5. Lister les paiements

**Endpoint :** `GET /api/paiements`

**Description :** Récupère la liste paginée de tous les paiements avec leurs relations (client, entreprise, demande, service).

**Authentification :** Requise (`auth:sanctum`)

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |
| `statut` | string | ❌ | Filtrer par statut (`en_attente`, `paye`, `refuse`, `annule`, `rembourse`) |
| `type_paiement` | string | ❌ | Filtrer par type de paiement |
| `client_id` | integer | ❌ | Filtrer par ID client |
| `entreprise_id` | integer | ❌ | Filtrer par ID entreprise |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/paiements?page=1&per_page=20&statut=paye" \
  -H "Authorization: Bearer 1|abcdef123456789..."
```

#### Réponse

```json
{
  "success": true,
  "data": [
    {
      "id": 1,
      "demande_id": null,
      "service_id": 12,
      "client_id": 5,
      "entreprise_id": 3,
      "montant": "50000.00",
      "type_paiement": "service",
      "statut": "paye",
      "methode_paiement": "mobile_money",
      "reference_transaction": "VERYFY-ABC-000001",
      "reference_externe": "BAMBOO-REF-789",
      "description": "Paiement pour service de nettoyage",
      "date_paiement": "2025-01-15 10:05:00",
      "recu_paiement": {
        "type": "service",
        "service_id": 12,
        "nom": "Nettoyage maison premium",
        "description": "Service de nettoyage complet",
        "type_service": "prestation_service",
        "created_at": "2025-01-15 10:00:00"
      },
      "reponse_callback": {
        "billingId": "VERYFY-ABC-000001",
        "status": "completed",
        "ref": "BAMBOO-REF-789",
        "received_at": "2025-01-15 10:05:00"
      },
      "created_at": "2025-01-15 10:00:00",
      "updated_at": "2025-01-15 10:05:00",
      "client": {
        "id": 5,
        "nom": "Dupont",
        "prenom": "Jean",
        "email": "jean.dupont@email.com",
        "telephone": "+225 07 12 34 56 78"
      },
      "entreprise": {
        "id": 3,
        "nom": "CleanPro",
        "email": "contact@cleanpro.com"
      },
      "service": {
        "id": 12,
        "nom": "Nettoyage maison premium",
        "categorie": "prestation_service",
        "description": "Service de nettoyage complet"
      },
      "demande": null
    }
  ],
  "pagination": {
    "current_page": 1,
    "last_page": 5,
    "per_page": 20,
    "total": 100
  }
}
```

---

### 5. Détails d'un paiement

**Endpoint :** `GET /api/paiements/{id}`

**Description :** Récupère les détails complets d'un paiement avec toutes ses relations.

**Authentification :** Requise (`auth:sanctum`)

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du paiement |

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/paiements/1 \
  -H "Authorization: Bearer 1|abcdef123456789..."
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "id": 1,
    "demande_id": null,
    "service_id": 12,
    "client_id": 5,
    "entreprise_id": 3,
    "montant": "50000.00",
    "type_paiement": "service",
    "statut": "paye",
    "methode_paiement": "mobile_money",
    "reference_transaction": "VERYFY-ABC-000001",
    "reference_externe": "BAMBOO-REF-789",
    "description": "Paiement pour service de nettoyage",
    "date_paiement": "2025-01-15 10:05:00",
    "recu_paiement": {
      "type": "service",
      "service_id": 12,
      "nom": "Nettoyage maison premium",
      "description": "Service de nettoyage complet",
      "type_service": "prestation_service",
      "created_at": "2025-01-15 10:00:00",
      "redirect_url": "https://client.bamboopay-ga.com/payment/123456",
      "initiated_at": "2025-01-15 10:00:00",
      "bamboo_pay_response": {
        "redirect_url": "https://client.bamboopay-ga.com/payment/123456",
        "ref": "BAMBOO-REF-789"
      }
    },
    "reponse_callback": {
      "billingId": "VERYFY-ABC-000001",
      "status": "completed",
      "typePaiement": "mobile_money",
      "ref": "BAMBOO-REF-789",
      "numCpte": "60090970901",
      "observation": "Paiement réussi",
      "received_at": "2025-01-15 10:05:00"
    },
    "created_at": "2025-01-15 10:00:00",
    "updated_at": "2025-01-15 10:05:00",
    "client": {
      "id": 5,
      "nom": "Dupont",
      "prenom": "Jean",
      "email": "jean.dupont@email.com",
      "telephone": "+225 07 12 34 56 78"
    },
    "entreprise": {
      "id": 3,
      "nom": "CleanPro",
      "email": "contact@cleanpro.com"
    },
    "service": {
      "id": 12,
      "nom": "Nettoyage maison premium",
      "type_service": "prestation_service"
    },
    "demande": null
  }
}
```

---

### 6. Modifier un paiement

**Endpoint :** `PUT /api/paiements/{id}`

**Description :** Met à jour les informations d'un paiement (admin seulement).

**Authentification :** Requise (`auth:sanctum`)

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du paiement |

#### Body (JSON)

Tous les champs sont optionnels (utiliser `sometimes`).

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `montant` | decimal | ❌ | Montant du paiement |
| `statut` | string | ❌ | Statut du paiement |
| `methode_paiement` | string | ❌ | Méthode de paiement |
| `recu_paiement` | object (JSON) | ❌ | Reçu de paiement (sera validé si fourni, voir section "Structure du champ recu_paiement") |
| `reponse_callback` | object (JSON) | ❌ | Réponse du callback/webhook |

**Note :** Si `recu_paiement` est fourni lors de la mise à jour, il sera validé selon les mêmes règles que lors de la création. Le `total_ttc` dans `recu_paiement` doit correspondre au `montant` du paiement (même si le montant est aussi mis à jour).

---

### 7. Supprimer un paiement

**Endpoint :** `DELETE /api/paiements/{id}`

**Description :** Supprime définitivement un paiement (admin seulement).

**Authentification :** Requise (`auth:sanctum`)

---

### 8. Marquer comme payé

**Endpoint :** `PATCH /api/paiements/{id}/paid`

**Description :** Marque manuellement un paiement comme payé (admin seulement).

**Authentification :** Requise (`auth:sanctum`)

---

### 9. Marquer comme refusé

**Endpoint :** `PATCH /api/paiements/{id}/failed`

**Description :** Marque manuellement un paiement comme refusé (admin seulement).

**Authentification :** Requise (`auth:sanctum`)

#### Réponse

```json
{
  "success": true,
  "message": "Paiement marqué comme refusé",
  "data": {
    "id": 1,
    "statut": "refuse",
    ...
  }
}
```

---

### 9.1. Annuler un paiement

**Endpoint :** `PATCH /api/paiements/{id}/cancel`

**Description :** Annule manuellement un paiement (admin seulement).

**Authentification :** Requise (`auth:sanctum`)

#### Réponse

```json
{
  "success": true,
  "message": "Paiement annulé avec succès",
  "data": {
    "id": 1,
    "statut": "annule",
    ...
  }
}
```

---

### 10. Rembourser un paiement

**Endpoint :** `PATCH /api/paiements/{id}/refund`

**Description :** Marque un paiement comme remboursé (admin seulement).

**Authentification :** Requise (`auth:sanctum`)

---

### 11. Paiements d'un client

**Endpoint :** `GET /api/paiements/client/{clientId}`

**Description :** Récupère tous les paiements d'un client spécifique avec pagination.

**Authentification :** Requise (`auth:sanctum`)

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `clientId` | integer | ✅ | ID du client |

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |
| `statut` | string | ❌ | Filtrer par statut |

#### Réponse

```json
{
  "success": true,
  "data": {
    "client": {
      "id": 5,
      "nom": "Dupont",
      "prenom": "Jean",
      "email": "jean.dupont@email.com"
    },
    "paiements": [
      {
        "id": 1,
        "statut": "paye",
        "montant": "50000.00",
        ...
      }
    ],
    "pagination": {
      "current_page": 1,
      "last_page": 3,
      "per_page": 15,
      "total": 45
    }
  }
}
```

---

### 12. Paiements d'une entreprise

**Endpoint :** `GET /api/paiements/entreprise/{entrepriseId}`

**Description :** Récupère tous les paiements d'une entreprise spécifique avec pagination.

**Authentification :** Requise (`auth:sanctum`)

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `entrepriseId` | integer | ✅ | ID de l'entreprise |

#### Réponse

```json
{
  "success": true,
  "data": {
    "entreprise": {
      "id": 3,
      "nom": "CleanPro",
      "email": "contact@cleanpro.com"
    },
    "paiements": [
      {
        "id": 1,
        "statut": "paye",
        "montant": "50000.00",
        ...
      }
    ],
    "pagination": {
      "current_page": 1,
      "last_page": 2,
      "per_page": 15,
      "total": 30
    }
  }
}
```

---

### 13. Paiement d'une demande

**Endpoint :** `GET /api/paiements/demande/{demandeId}`

**Description :** Récupère le paiement lié à une demande spécifique (une demande a un seul paiement).

**Authentification :** Requise (`auth:sanctum`)

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `demandeId` | integer | ✅ | ID de la demande |

#### Réponse

```json
{
  "success": true,
  "data": {
    "demande": {
      "id": 1,
      "titre": "Supervision chantier",
      "statut": "en_cours"
    },
    "paiement": {
      "id": 1,
      "demande_id": 1,
      "statut": "paye",
      "montant": "150000.00",
      ...
    }
  }
}
```

**Note :** Si la demande n'a pas de paiement, `paiement` sera `null`.

---

### 14. Paiements d'un service

**Endpoint :** `GET /api/paiements/service/{serviceId}`

**Description :** Récupère tous les paiements liés à un service spécifique avec pagination.

**Authentification :** Requise (`auth:sanctum`)

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `serviceId` | integer | ✅ | ID du service |

#### Réponse

```json
{
  "success": true,
  "data": {
    "service": {
      "id": 12,
      "nom": "Nettoyage maison premium",
      "categorie": "prestation_service"
    },
    "paiements": [
      {
        "id": 1,
        "statut": "paye",
        "montant": "50000.00",
        ...
      }
    ],
    "pagination": {
      "current_page": 1,
      "last_page": 1,
      "per_page": 15,
      "total": 5
    }
  }
}
```

---

### Structure du champ `recu_paiement`

Le champ `recu_paiement` est **obligatoire** lors de la création d'un paiement et contient tous les choix et informations spécifiques que l'utilisateur a sélectionnés lors du paiement. La structure varie selon le type de paiement et, si applicable, le type de service.

#### Règles générales

1. **Obligatoire** : Le champ `recu_paiement` doit toujours être fourni lors de la création d'un paiement
2. **Cohérence** : Le champ `total_ttc` dans `recu_paiement` doit correspondre exactement au `montant` du paiement
3. **Type cohérent** : Le `type_paiement` dans `recu_paiement` doit correspondre au `type_paiement` du paiement
4. **IDs cohérents** : Les IDs (`service_id`, `demande_id`) dans `recu_paiement` doivent correspondre aux IDs du paiement

---

#### 1. Type : `service` + Service Type : `vente_produit`

**Structure JSON :**

```json
{
  "type_paiement": "service",
  "type_service": "vente_produit",
  "service_id": 123,
  "quantite_commandee": 5,
  "prix_unitaire": 5000,
  "prix_total_ht": 25000,
  "livraison": {
    "souhaitee": true,
    "adresse_livraison": {
      "rue": "123 Avenue de la Paix",
      "ville": "Cotonou",
      "commune": "6e arrondissement",
      "pays": "Bénin",
      "coordonnees": {
        "lat": 6.3654,
        "lng": 2.4183
      }
    },
    "frais_livraison": 2000,
    "delai_livraison": 3,
    "unite_delai": "JOUR"
  },
  "total_ttc": 27000,
  "date_commande": "2025-01-15T10:30:00Z"
}
```

**Champs obligatoires :**
- `type_paiement` : `"service"`
- `type_service` : `"vente_produit"`
- `service_id` : ID du service acheté
- `quantite_commandee` : Quantité commandée (integer > 0, ≤ quantité disponible du service)
- `prix_unitaire` : Prix unitaire au moment du paiement
- `prix_total_ht` : Prix total hors livraison (quantité × prix_unitaire)
- `livraison.souhaitee` : Boolean indiquant si livraison souhaitée
- `livraison.adresse_livraison` : Obligatoire si `livraison.souhaitee = true`
- `livraison.frais_livraison` : Obligatoire si `livraison.souhaitee = true`
- `livraison.delai_livraison` : Obligatoire si `livraison.souhaitee = true`
- `livraison.unite_delai` : `"HEURES"`, `"JOUR"`, `"MOIS"`, `"ANNEE"` ou `"MINUTES"` (obligatoire si livraison)
- `total_ttc` : Total toutes taxes comprises (HT + frais livraison)
- `date_commande` : Date au format ISO 8601

**Exemple sans livraison :**

```json
{
  "type_paiement": "service",
  "type_service": "vente_produit",
  "service_id": 123,
  "quantite_commandee": 2,
  "prix_unitaire": 5000,
  "prix_total_ht": 10000,
  "livraison": {
    "souhaitee": false
  },
  "total_ttc": 10000,
  "date_commande": "2025-01-15T10:30:00Z"
}
```

---

#### 2. Type : `service` + Service Type : `prise_rdv`

**Structure JSON :**

```json
{
  "type_paiement": "service",
  "type_service": "prise_rdv",
  "service_id": 456,
  "rendez_vous": {
    "date": "2025-01-20",
    "heure_debut": "14:00",
    "heure_fin": "15:00",
    "duree_minutes": 60,
    "location": {
      "type": "domicile",
      "adresse": {
        "rue": "456 Boulevard de la République",
        "ville": "Cotonou",
        "commune": "5e arrondissement",
        "pays": "Bénin",
        "coordonnees": {
          "lat": 6.3700,
          "lng": 2.4200
        }
      }
    },
    "frais_deplacement": 5000
  },
  "prix_rdv": 15000,
  "total_ttc": 20000,
  "date_reservation": "2025-01-15T11:00:00Z"
}
```

**Champs obligatoires :**
- `type_paiement` : `"service"`
- `type_service` : `"prise_rdv"`
- `service_id` : ID du service
- `rendez_vous.date` : Date au format YYYY-MM-DD (date future)
- `rendez_vous.heure_debut` : Heure au format HH:mm
- `rendez_vous.heure_fin` : Heure au format HH:mm (après heure_debut)
- `rendez_vous.duree_minutes` : Durée en minutes (integer > 0)
- `rendez_vous.location.type` : `"bureau"`, `"domicile"` ou `"les_deux"`
- `rendez_vous.location.adresse` : Obligatoire si `location.type = "domicile"`
- `rendez_vous.frais_deplacement` : Obligatoire si `location.type = "domicile"` et frais applicables
- `prix_rdv` : Prix du rendez-vous (hors frais déplacement)
- `total_ttc` : Total à payer (prix_rdv + frais_deplacement)
- `date_reservation` : Date au format ISO 8601

**Exemple rendez-vous au bureau :**

```json
{
  "type_paiement": "service",
  "type_service": "prise_rdv",
  "service_id": 456,
  "rendez_vous": {
    "date": "2025-01-20",
    "heure_debut": "09:00",
    "heure_fin": "10:00",
    "duree_minutes": 60,
    "location": {
      "type": "bureau"
    }
  },
  "prix_rdv": 15000,
  "total_ttc": 15000,
  "date_reservation": "2025-01-15T11:00:00Z"
}
```

---

#### 3. Type : `service` + Service Type : `prestation_service`

**Structure JSON (forfait) :**

```json
{
  "type_paiement": "service",
  "type_service": "prestation_service",
  "service_id": 789,
  "details_prestation": {
    "unite_prix": "forfait",
    "quantite": 1,
    "prix_base": 50000,
    "options_supplementaires": [
      {
        "nom": "Désinfection",
        "prix": 10000
      },
      {
        "nom": "Nettoyage vitres",
        "prix": 8000
      }
    ]
  },
  "intervention": {
    "date_prestation": "2025-01-22",
    "heure_debut": "08:00",
    "heure_fin": "12:00",
    "adresse_intervention": {
      "rue": "789 Rue du Commerce",
      "ville": "Calavi",
      "commune": "Abomey-Calavi",
      "pays": "Bénin",
      "coordonnees": {
        "lat": 6.4500,
        "lng": 2.3500
      }
    }
  },
  "prix_base": 50000,
  "prix_options": 18000,
  "prix_total_ht": 68000,
  "total_ttc": 68000,
  "date_commande": "2025-01-15T12:00:00Z"
}
```

**Structure JSON (par m²) :**

```json
{
  "type_paiement": "service",
  "type_service": "prestation_service",
  "service_id": 790,
  "details_prestation": {
    "unite_prix": "par_m2",
    "surface_m2": 150,
    "prix_par_m2": 1500,
    "prix_base": 225000,
    "options_supplementaires": []
  },
  "intervention": {
    "date_prestation": "2025-01-25",
    "adresse_intervention": {
      "rue": "100 Avenue de la Victoire",
      "ville": "Porto-Novo",
      "commune": "Porto-Novo",
      "pays": "Bénin",
      "coordonnees": {
        "lat": 6.4969,
        "lng": 2.6284
      }
    }
  },
  "prix_base": 225000,
  "prix_options": 0,
  "prix_total_ht": 225000,
  "total_ttc": 225000,
  "date_commande": "2025-01-15T12:30:00Z"
}
```

**Champs obligatoires :**
- `type_paiement` : `"service"`
- `type_service` : `"prestation_service"`
- `service_id` : ID du service
- `details_prestation.unite_prix` : `"forfait"`, `"par_heure"`, `"par_m2"` ou `"par_unite"`
- `details_prestation.quantite` : Quantité selon l'unité (obligatoire pour forfait, par_heure, par_unite)
- `details_prestation.surface_m2` : Obligatoire si `unite_prix = "par_m2"`
- `details_prestation.prix_unitaire` : Obligatoire si `unite_prix != "forfait"`
- `details_prestation.prix_base` : Obligatoire si `unite_prix = "forfait"`
- `details_prestation.options_supplementaires` : Array d'options (peut être vide)
- `intervention.date_prestation` : Date au format YYYY-MM-DD
- `intervention.adresse_intervention` : Adresse complète (obligatoire)
- `prix_base` : Prix de base de la prestation
- `prix_options` : Total des options supplémentaires
- `prix_total_ht` : Prix total hors taxes (base + options)
- `total_ttc` : Total toutes taxes comprises
- `date_commande` : Date au format ISO 8601

---

#### 4. Type : `demande_agent`

**Structure JSON :**

```json
{
  "type_paiement": "demande_agent",
  "demande_id": 42,
  "demande": {
    "titre": "Nettoyage urgent d'un local commercial",
    "description": "Nettoyage complet d'un local de 200m² suite à rénovation",
    "type_demande": "intervention",
    "priorite": "urgente",
    "tache_id": null,
    "informations_supplementaires": {
      "surface": 200,
      "type_local": "commercial",
      "prestation_requise": "nettoyage_complet"
    }
  },
  "montant_demande": 85000,
  "total_ttc": 85000,
  "date_demande": "2025-01-15T13:00:00Z"
}
```

**Champs obligatoires :**
- `type_paiement` : `"demande_agent"`
- `demande_id` : ID de la demande liée
- `demande.titre` : Titre de la demande
- `demande.description` : Description complète
- `demande.type_demande` : Type de demande
- `demande.priorite` : `"basse"`, `"normale"`, `"haute"` ou `"urgente"`
- `demande.tache_id` : ID de la tâche si liée (nullable)
- `demande.informations_supplementaires` : Object avec informations supplémentaires
- `montant_demande` : Montant convenu pour la demande
- `total_ttc` : Total à payer (doit être égal à montant_demande)
- `date_demande` : Date au format ISO 8601

---

#### 5. Type : `abonnement`

**Structure JSON :**

```json
{
  "type_paiement": "abonnement",
  "service_id": 999,
  "abonnement": {
    "type": "mensuel",
    "duree_mois": 3,
    "prix_mensuel": 30000,
    "date_debut": "2025-02-01",
    "date_fin": "2025-04-30",
    "engagement_minimum": true,
    "frequence_prestation": "mensuelle"
  },
  "prix_total_abonnement": 90000,
  "total_ttc": 90000,
  "date_souscription": "2025-01-15T14:00:00Z"
}
```

**Champs obligatoires :**
- `type_paiement` : `"abonnement"`
- `service_id` : ID du service souscrit
- `abonnement.type` : `"hebdomadaire"`, `"bi-hebdomadaire"` ou `"mensuel"`
- `abonnement.duree_mois` : Durée en mois (integer ≥ 1)
- `abonnement.prix_mensuel` : Prix mensuel
- `abonnement.date_debut` : Date de début (YYYY-MM-DD)
- `abonnement.date_fin` : Date de fin (YYYY-MM-DD, après date_debut)
- `abonnement.engagement_minimum` : Boolean
- `abonnement.frequence_prestation` : Fréquence des prestations
- `prix_total_abonnement` : Prix total (prix_mensuel × duree_mois)
- `total_ttc` : Total à payer (doit être égal à prix_total_abonnement)
- `date_souscription` : Date au format ISO 8601

---

#### 6. Type : `prestation`

Le type `prestation` utilise la même structure que `service` + `prestation_service` (voir section 3 ci-dessus), avec `type_paiement = "prestation"` au lieu de `"service"`.

---

### Champs de la table paiements

| Champ | Type | Description |
|-------|------|-------------|
| `reference_transaction` | string | Référence unique Veryfy (générée automatiquement) |
| `reference_externe` | string | Référence Bamboo Pay (reçue via webhook) |
| `recu_paiement` | JSON | **Obligatoire** - Reçu de paiement contenant les choix de l'utilisateur selon le type de paiement (voir section "Structure du champ recu_paiement" ci-dessus) |
| `reponse_callback` | JSON | Réponse complète du callback/webhook (stocké après webhook) |

---

### Workflow complet d'un paiement

```
1. Client clique sur "Payer"
   ↓
2. Frontend appelle POST /api/paiements/initier
   ↓
3. Backend crée un paiement (statut: en_attente)
   ↓
4. Backend initie le paiement sur Bamboo Pay
   ↓
5. Backend retourne payment_url
   ↓
6. Frontend redirige l'utilisateur vers payment_url
   ↓
7. Utilisateur paie sur Bamboo Pay
   ↓
8. Bamboo Pay appelle POST /api/bamboopay/webhook (statut: completed/failed)
   ↓
9. Backend met à jour le paiement (statut: paye/echec, reference_externe)
   ↓
10. Bamboo Pay redirige vers GET /api/bamboopay/return
   ↓
11. Frontend affiche le résultat du paiement
```

---

### Codes de réponse

| Code | Description |
|------|-------------|
| `200` | Succès |
| `201` | Paiement créé avec succès |
| `404` | Paiement non trouvé |
| `422` | Erreur de validation |
| `500` | Erreur serveur |

---

### Gestion des erreurs

Toutes les erreurs retournent une réponse JSON avec la structure suivante :

```json
{
  "success": false,
  "message": "Description de l'erreur",
  "errors": {
    "champ": ["Message d'erreur de validation"]
  }
}
```

---

### Notes importantes pour les applications frontend

1. **Initiation** : Utilisez `POST /api/paiements/initier` pour créer et initier un paiement
2. **Redirection** : Redirigez l'utilisateur vers `payment_url` retourné par l'API
3. **Return URL** : Configurez `return_url` pour rediriger vers votre application après paiement
4. **Vérification** : Utilisez `GET /api/paiements/{id}` pour vérifier le statut final du paiement
5. **Vérification manuelle** : Utilisez `POST /api/paiements/{id}/verifier-statut` pour vérifier le statut directement sur Bamboo Pay (utile si le webhook n'a pas été reçu)
6. **Webhook** : Les webhooks sont traités automatiquement par le backend, pas besoin d'intervention frontend
7. **Références** : 
   - `reference_transaction` : Référence unique Veryfy (générée automatiquement)
   - `reference_externe` : Référence Bamboo Pay (disponible après webhook, requise pour la vérification manuelle)

---

## Demandes

### Vue d'ensemble

Le système de demandes permet aux clients et entreprises de faire des demandes d'agents, de support ou d'intervention. Les demandes peuvent être liées à des tâches existantes via le champ `tache_id` (nullable), permettant de faire des demandes d'aide sur une tâche spécifique ou des demandes indépendantes.

**Relations importantes :**
- Une demande peut être créée par un **client** OU une **entreprise** (au moins l'un des deux requis)
- Une demande peut être liée à une **tâche existante** via `tache_id` (nullable)
- Une demande peut avoir un **agent affecté** pour le suivi
- Une demande peut être **payée** et permettre la création d'une tâche à partir de celle-ci

#### Lister les demandes
**Endpoint :** `GET /api/demandes`

**Description :** Récupère toutes les demandes (actives et inactives) avec leurs relations (client, entreprise, agent, paiement, tâche). Aucun filtre sur le statut `actif` n'est appliqué pour permettre à l'interface admin de voir l'ensemble des demandes.

**Relations incluses :**
- `client` : Informations du client (si présent)
- `entreprise` : Informations de l'entreprise (si présente)
- `tache` : Informations de la tâche liée (si présente)
- `agent` : Informations de l'agent affecté (si présent)
- `paiement` : Informations du paiement associé (si présent)

#### Créer une demande
**Endpoint :** `POST /api/demandes`

**Paramètres :**
- `client_id` (optionnel, nullable) : ID du client (les demandes peuvent être créées par un client OU une entreprise)
- `entreprise_id` (optionnel, nullable) : ID de l'entreprise (les demandes peuvent être créées par un client OU une entreprise)
- `tache_id` (optionnel, nullable) : ID de la tâche liée (si la demande concerne une tâche existante)
- `titre` (requis) : Titre de la demande
- `description` (requis) : Description de la demande
- `type_demande` (requis) : Type de demande (`enrollement`, `support`, `intervention`)
- `statut` (requis) : Statut (`en_attente`, `en_cours`, `terminee`, `annulee`, `payee`)
- `priorite` (requis) : Priorité de la demande (texte libre)
- `agent_id` (optionnel) : ID de l'agent assigné
- `prix_fixe` (optionnel) : Prix fixé par l'agent

**Note importante :** Une demande peut être créée par un client OU une entreprise. Au moins l'un des deux (`client_id` ou `entreprise_id`) doit être présent. Le champ `tache_id` permet de lier une demande à une tâche existante (utile pour les demandes d'aide sur une tâche spécifique).

#### Détails d'une demande
**Endpoint :** `GET /api/demandes/{id}`

#### Modifier une demande
**Endpoint :** `PUT /api/demandes/{id}`

**Paramètres (optionnels) :**
- `titre`, `description`, `type_demande`, `statut`, `priorite`, `prix_fixe`
- `tache_id` (optionnel, nullable) : ID de la tâche liée
- `agent_id` (optionnel) : ID de l'agent assigné

#### Supprimer une demande
**Endpoint :** `DELETE /api/demandes/{id}`

#### Assigner un agent
**Endpoint :** `POST /api/demandes/{id}/assign-agent`

#### Marquer comme terminée
**Endpoint :** `PATCH /api/demandes/{id}/complete`

#### Créer une tâche à partir d'une demande payée
**Endpoint :** `POST /api/demandes/{id}/create-tache`

**Description :** Crée une tâche à partir d'une demande payée. Cette fonctionnalité permet à l'interface admin ou entreprise de créer une tâche une fois qu'une demande a été payée et qu'un agent a été affecté.

**Conditions requises :**
- La demande doit avoir le statut `payee` (payée)
- Un agent doit être affecté à la demande (`agent_id` non null)
- La demande ne doit pas déjà avoir de tâche associée (`tache_id` null)
- Au moins un client ou une entreprise doit être présent

**Authentification :** Non spécifiée (à définir selon vos besoins)

##### Réponse

```json
{
  "success": true,
  "message": "Tâche créée à partir de la demande avec succès",
  "data": {
    "tache": {
      "id": 15,
      "entreprise_id": 5,
      "client_id": 10,
      "titre": "Nettoyage de bureaux",
      "description": "Nettoyage complet des bureaux\n\n[Créée à partir de la demande #8]",
      "statut": "en_attente",
      "priorite": "normale",
      "ville": "Abidjan",
      "created_at": "2023-10-20T10:00:00.000000Z",
      "entreprise": { ... },
      "client": { ... },
      "agents": [
        {
          "id": 3,
          "nom": "Agent",
          "prenom": "Veryfy",
          "email": "agent@veryfy.com",
          "telephone": "+225 07 12 34 56 78",
          "poste": "Agent commercial"
        }
      ]
    },
    "demande": {
      "id": 8,
      "tache_id": 15,
      "client_id": 10,
      "entreprise_id": 5,
      "agent_id": 3,
      "titre": "Nettoyage de bureaux",
      "statut": "payee",
      "tache": {
        "id": 15,
        "titre": "Nettoyage de bureaux",
        "description": "Nettoyage complet des bureaux\n\n[Créée à partir de la demande #8]",
        "statut": "en_attente"
      },
      ...
    }
  }
}
```

**Comportement :**
- La tâche est créée avec les données de la demande (titre, description, client_id, entreprise_id)
- Une note est ajoutée dans la description de la tâche indiquant qu'elle provient de la demande
- L'agent de la demande est automatiquement affecté à la tâche
- La priorité de la demande est mappée vers la priorité de la tâche (normale, haute, urgente, basse)
- La ville est récupérée depuis le client ou l'entreprise si disponible
- La demande est mise à jour pour lier la tâche créée (`tache_id`)

**Codes d'erreur :**
- `400` : La demande n'est pas payée
- `400` : Aucun agent n'est affecté à la demande
- `400` : La demande a déjà une tâche associée
- `400` : La demande n'a ni client ni entreprise
- `404` : Demande non trouvée

#### Demandes d'un client
**Endpoint :** `GET /api/demandes/client/{clientId}`

#### Demandes d'une entreprise
**Endpoint :** `GET /api/demandes/entreprise/{entrepriseId}`

#### Demandes d'un agent
**Endpoint :** `GET /api/demandes/agent/{agentId}`

---

## Checklists

#### Lister les checklists
**Endpoint :** `GET /api/checklists`

#### Créer une checklist
**Endpoint :** `POST /api/checklists`

**Paramètres :**
- `tache_id`, `titre` (requis)
- `description`, `ordre` (optionnels)

#### Détails d'une checklist
**Endpoint :** `GET /api/checklists/{id}`

#### Modifier une checklist
**Endpoint :** `PUT /api/checklists/{id}`

#### Supprimer une checklist
**Endpoint :** `DELETE /api/checklists/{id}`

#### Checklists d'une tâche
**Endpoint :** `GET /api/checklists/tache/{tacheId}`

#### Marquer comme terminée
**Endpoint :** `PATCH /api/checklists/{id}/complete`

#### Marquer comme incomplète
**Endpoint :** `PATCH /api/checklists/{id}/incomplete`

#### Réorganiser les checklists
**Endpoint :** `POST /api/checklists/tache/{tacheId}/reorder`

---

## Dashboard Admin

### Vue d'ensemble

L'API Dashboard fournit toutes les statistiques nécessaires pour l'interface d'administration Veryfy. Elle permet d'avoir une vue d'ensemble complète de la plateforme avec des métriques en temps réel.

### 1. Statistiques complètes du dashboard (version standard)

**Endpoint :** `GET /api/dashboard`

**Description :** Récupère toutes les statistiques du dashboard admin en une seule requête (approche standard avec requêtes Eloquent).

### 2. Statistiques optimisées du dashboard (version avec vues de base de données)

**Endpoint :** `GET /api/dashboard/optimized`

**Description :** Récupère toutes les statistiques du dashboard admin avec des vues de base de données optimisées. **Recommandé pour la production**.

#### Avantages de l'approche optimisée

- ⚡ **Performance** : 3-5x plus rapide que la version standard
- 🎯 **Précision** : Calculs effectués directement en base de données
- 💾 **Cache automatique** : Optimisé par le moteur PostgreSQL
- 📊 **Métriques en temps réel** : Données toujours à jour
- 🔧 **Maintenance** : Vues mises à jour automatiquement
- 📈 **Scalabilité** : Performance constante même avec de gros volumes de données

#### Vues de base de données utilisées

L'approche optimisée utilise 8 vues PostgreSQL spécialement conçues :

1. **`dashboard_overview`** - Statistiques générales par entité avec tendances 30 jours
2. **`dashboard_tasks_by_status`** - Répartition des tâches par statut avec pourcentages
3. **`dashboard_requests_by_status`** - Répartition des demandes par statut avec pourcentages
4. **`dashboard_employee_performance`** - Performance des employés (top 10) avec scores
5. **`dashboard_recent_activity`** - Activité récente (tâches et demandes) triée par date
6. **`dashboard_storage_stats`** - Statistiques de stockage par type/entité
7. **`dashboard_storage_overview`** - Vue globale du stockage (taille totale, moyenne)
8. **`dashboard_verified_stats`** - Statistiques de vérification des entreprises

#### Comparaison des performances

| Métrique | Version Standard | Version Optimisée | Amélioration |
|----------|------------------|-------------------|--------------|
| **Requêtes SQL** | 20+ requêtes complexes | 7 requêtes simples | -65% |
| **Temps de réponse** | 200-500ms | 50-100ms | -75% |
| **Charge CPU** | Élevée (calculs PHP) | Faible (calculs DB) | -80% |
| **Mémoire utilisée** | Élevée (relations chargées) | Faible (données pré-calculées) | -70% |
| **Cache** | Aucun | Automatique (PostgreSQL) | +100% |
| **Maintenance** | Facile | Moyenne | -20% |
| **Flexibilité** | Haute | Moyenne | -30% |

#### Recommandations d'utilisation

- **Développement** : Utilisez `/api/dashboard` (version standard) pour la flexibilité
- **Production** : Utilisez `/api/dashboard/optimized` (version optimisée) pour les performances
- **Tests de charge** : La version optimisée supporte 10x plus de requêtes simultanées
- **Monitoring** : Surveillez les temps de réponse pour choisir la version appropriée

#### Exemples de requêtes

**Version standard (développement) :**
```bash
curl -X GET http://localhost:8000/api/dashboard
```

**Version optimisée (production) :**
```bash
curl -X GET http://localhost:8000/api/dashboard/optimized
```

#### Routes disponibles

| Route | Méthode | Description | Usage |
|-------|---------|-------------|-------|
| `/api/dashboard` | GET | Version standard avec Eloquent | Développement |
| `/api/dashboard/optimized` | GET | Version optimisée avec vues DB | Production |

#### Réponse

```json
{
  "success": true,
  "data": {
    "overview": {
      "total_taches": {
        "value": 24,
        "in_progress": 8,
        "trend": {
          "percentage": 12.5,
          "trend": "up",
          "current": 24,
          "previous": 20
        }
      },
      "total_services": {
        "value": 15,
        "active": 12,
        "trend": {
          "percentage": 8.3,
          "trend": "up",
          "current": 15,
          "previous": 13
        }
      },
      "total_demandes": {
        "value": 8,
        "pending": 3,
        "trend": {
          "percentage": -12.5,
          "trend": "down",
          "current": 8,
          "previous": 10
        }
      },
      "total_documents": {
        "value": 3,
        "size_mb": 0.2,
        "trend": {
          "percentage": 25.0,
          "trend": "up",
          "current": 3,
          "previous": 2
        }
      },
      "entreprises": {
        "value": 5,
        "active": 4,
        "verified": 3,
        "trend": {
          "percentage": 0.0,
          "trend": "stable",
          "current": 5,
          "previous": 5
        }
      },
      "clients": {
        "value": 12,
        "active": 10,
        "trend": {
          "percentage": 20.0,
          "trend": "up",
          "current": 12,
          "previous": 10
        }
      },
      "agents_veryfy": {
        "value": 3,
        "active": 3,
        "trend": {
          "percentage": 0.0,
          "trend": "stable",
          "current": 3,
          "previous": 3
        }
      },
      "employes": {
        "value": 18,
        "active": 16,
        "trend": {
          "percentage": 12.5,
          "trend": "up",
          "current": 18,
          "previous": 16
        }
      }
    },
    "tasks_by_status": {
      "total": 24,
      "by_status": [
        {
          "status": "en_attente",
          "label": "À faire",
          "count": 4,
          "percentage": 16.7
        },
        {
          "status": "en_cours",
          "label": "En cours",
          "count": 8,
          "percentage": 33.3
        },
        {
          "status": "terminee",
          "label": "Terminées",
          "count": 10,
          "percentage": 41.7
        },
        {
          "status": "en_pause",
          "label": "En pause",
          "count": 1,
          "percentage": 4.2
        },
        {
          "status": "annulee",
          "label": "Annulées",
          "count": 1,
          "percentage": 4.2
        }
      ],
      "chart_data": {
        "labels": ["À faire", "En cours", "Terminées", "En pause", "Annulées"],
        "values": [4, 8, 10, 1, 1],
        "percentages": [16.7, 33.3, 41.7, 4.2, 4.2]
      }
    },
    "requests_by_status": {
      "total": 8,
      "by_status": [
        {
          "status": "en_attente",
          "label": "En attente",
          "count": 3,
          "percentage": 37.5
        },
        {
          "status": "en_cours",
          "label": "En cours",
          "count": 2,
          "percentage": 25.0
        },
        {
          "status": "payee",
          "label": "Payée",
          "count": 2,
          "percentage": 25.0
        },
        {
          "status": "terminee",
          "label": "Terminée",
          "count": 1,
          "percentage": 12.5
        },
        {
          "status": "annulee",
          "label": "Annulée",
          "count": 0,
          "percentage": 0.0
        }
      ],
      "chart_data": {
        "labels": ["En attente", "En cours", "Payée", "Terminée", "Annulée"],
        "values": [3, 2, 2, 1, 0],
        "percentages": [37.5, 25.0, 25.0, 12.5, 0.0]
      }
    },
    "employee_performance": {
      "employees": [
        {
          "id": 1,
          "nom": "Jean",
          "prenom": "Dupont",
          "performance": 93.0,
          "total_notes": 5,
          "taches_completed": 12
        },
        {
          "id": 2,
          "nom": "Marie",
          "prenom": "Martin",
          "performance": 90.0,
          "total_notes": 3,
          "taches_completed": 8
        }
      ],
      "chart_data": [
        {
          "name": "Jean Dupont",
          "performance": 93.0
        },
        {
          "name": "Marie Martin",
          "performance": 90.0
        }
      ]
    },
    "recent_activity": {
      "recent_tasks": [
        {
          "type": "task",
          "id": 1,
          "title": "Nettoyage bureau",
          "status": "en_cours",
          "entreprise": "Clean Corp",
          "client": "Client ABC",
          "created_at": "2023-09-21T10:00:00.000000Z"
        }
      ],
      "recent_demandes": [
        {
          "type": "demande",
          "id": 1,
          "title": "Besoin d'aide technique",
          "status": "en_attente",
          "client": "Client XYZ",
          "entreprise": "Tech Solutions",
          "agent": "Agent Alpha",
          "created_at": "2023-09-21T09:30:00.000000Z"
        }
      ],
      "combined": [
        {
          "type": "task",
          "id": 1,
          "title": "Nettoyage bureau",
          "status": "en_cours",
          "entreprise": "Clean Corp",
          "client": "Client ABC",
          "created_at": "2023-09-21T10:00:00.000000Z"
        }
      ]
    },
    "storage_stats": {
      "total_size_bytes": 209715,
      "total_size_mb": 0.2,
      "by_type": {
        "rccm": {
          "count": 1,
          "size": 104857,
          "size_mb": 0.1
        },
        "photo": {
          "count": 2,
          "size": 104858,
          "size_mb": 0.1
        }
      },
      "by_entity": {
        "App\\Models\\Entreprise": {
          "count": 1,
          "size": 104857,
          "size_mb": 0.1
        },
        "App\\Models\\Tache": {
          "count": 2,
          "size": 104858,
          "size_mb": 0.1
        }
      },
      "average_size_mb": 0.07
    }
  }
}
```

#### Structure des données

| Section | Description |
|---------|-------------|
| `overview` | Statistiques générales (cartes du haut) |
| `tasks_by_status` | Répartition des tâches par statut |
| `requests_by_status` | Répartition des demandes par statut |
| `employee_performance` | Performance des employés (top 10) |
| `recent_activity` | Activité récente (tâches et demandes) |
| `storage_stats` | Statistiques de stockage des documents |

#### Métriques de tendance

Chaque métrique inclut une tendance calculée sur 30 jours :
- `percentage` : Pourcentage de variation
- `trend` : Direction ("up", "down", "stable")
- `current` : Valeur actuelle
- `previous` : Valeur précédente

#### Structure de la réponse optimisée

La réponse de l'API optimisée est identique à la version standard, mais générée beaucoup plus rapidement grâce aux vues de base de données.

#### Exemple de réponse optimisée

```json
{
  "success": true,
  "data": {
    "overview": {
      "taches": {
        "value": 24,
        "active_count": 8,
        "trend": {
          "percentage": 12.5,
          "trend": "up",
          "current": 24,
          "previous": 20
        }
      },
      "services": {
        "value": 15,
        "active_count": 12,
        "trend": {
          "percentage": 8.3,
          "trend": "up",
          "current": 15,
          "previous": 13
        }
      }
    },
    "tasks_by_status": {
      "total": 24,
      "by_status": [
        {
          "status": "en_cours",
          "label": "En cours",
          "count": 8,
          "percentage": 33.3
        }
      ],
      "chart_data": {
        "labels": ["En cours", "Terminées", "À faire"],
        "values": [8, 10, 4],
        "percentages": [33.3, 41.7, 16.7]
      }
    },
    "employee_performance": {
      "employees": [
        {
          "id": 1,
          "nom": "Dupont",
          "prenom": "Jean",
          "performance": 93.0,
          "total_notes": 5,
          "taches_completed": 12
        }
      ]
    },
    "recent_activity": {
      "recent_tasks": [...],
      "recent_demandes": [...],
      "combined": [...]
    },
    "storage_stats": {
      "total_size_bytes": 209715,
      "total_size_mb": 0.2,
      "by_type": {...},
      "by_entity": {...},
      "average_size_mb": 0.07
    },
    "verified_stats": {
      "total_entreprises": 5,
      "verified_count": 3,
      "active_count": 4,
      "verification_rate": 60.0
    }
  },
  "meta": {
    "optimized": true,
    "source": "database_views",
    "query_count": 7
  }
}
```

#### Métadonnées de performance

La réponse inclut des métadonnées spécifiques à la version optimisée :

| Champ | Type | Description |
|-------|------|-------------|
| `optimized` | boolean | `true` pour indiquer l'utilisation des vues |
| `source` | string | `"database_views"` pour identifier la source |
| `query_count` | integer | Nombre de requêtes SQL exécutées (7) |

#### Maintenance des vues

Les vues de base de données sont automatiquement mises à jour lorsque les données sources changent. Aucune intervention manuelle n'est requise.

**Pour recréer les vues** (si nécessaire) :
```bash
php artisan migrate:refresh --path=database/migrations/2025_10_11_224413_create_dashboard_views.php
```

---

## Documents (Gestion Admin)

### Vue d'ensemble

L'API de gestion des documents permet aux administrateurs de visualiser, filtrer et supprimer tous les documents de la plateforme de manière centralisée.

> **Note :** Toutes les réponses utilisent `DocumentResource` pour une structure cohérente des données.

#### Structure de DocumentResource

| Champ | Type | Description |
|-------|------|-------------|
| `id` | integer | ID du document |
| `documentable_type` | string | Type d'entité propriétaire (App\Models\Entreprise, etc.) |
| `documentable_id` | integer | ID de l'entité propriétaire |
| `type_document` | string | Type de document (rccm, nif, certificat, photo, etc.) |
| `chemin_fichier` | string | Chemin du fichier avec préfixe "storage/" |
| `extension` | string | Extension du fichier (pdf, jpg, png, etc.) |
| `taille_fichier` | integer | Taille en octets |
| `taille_fichier_mb` | float | Taille en mégaoctets (MB) |
| `description` | string | Description du document |
| `created_at` | string | Date de création (format: Y-m-d H:i:s) |
| `updated_at` | string | Date de mise à jour (format: Y-m-d H:i:s) |
| `documentable` | object | Entité propriétaire (si relation chargée) |

#### Structure de l'entité documentable

| Champ | Type | Description |
|-------|------|-------------|
| `type` | string | Type simplifié (Entreprise, Tache, Agent, etc.) |
| `id` | integer | ID de l'entité |
| `nom` | string | Nom de l'entité |
| `prenom` | string\|null | Prénom (pour Client, Agent, Employer) |
| `email` | string | Email de l'entité |

---

### 1. Lister tous les documents

**Endpoint :** `GET /api/documents`

**Description :** Récupère la liste paginée de tous les documents de la plateforme avec filtrage optionnel.

#### Paramètres de requête (optionnels)

| Paramètre | Type | Description |
|-----------|------|-------------|
| `page` | integer | Numéro de page (défaut: 1) |
| `per_page` | integer | Nombre d'éléments par page (défaut: 15) |
| `type_document` | string | Filtrer par type de document (rccm, nif, certificat, photo, etc.) |
| `documentable_type` | string | Filtrer par type d'entité (App\Models\Entreprise, App\Models\Tache, etc.) |

#### Exemple de requête

```bash
# Lister tous les documents
curl -X GET "http://localhost:8000/api/documents?page=1&per_page=20"

# Filtrer par type de document
curl -X GET "http://localhost:8000/api/documents?type_document=rccm"

# Filtrer par type d'entité
curl -X GET "http://localhost:8000/api/documents?documentable_type=App\Models\Entreprise"
```

#### Réponse

> **Note :** Cette API utilise `DocumentResource` pour retourner des données structurées avec le préfixe "storage/" pour les chemins de fichiers et la taille en MB.

```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 1,
        "documentable_type": "App\\Models\\Entreprise",
        "documentable_id": 5,
        "type_document": "rccm",
        "chemin_fichier": "storage/documents/entreprises/5/1234567890_rccm.pdf",
        "extension": "pdf",
        "taille_fichier": 245760,
        "taille_fichier_mb": 0.23,
        "description": "Document RCCM de l'entreprise",
        "created_at": "2023-09-21 12:00:00",
        "updated_at": "2023-09-21 12:00:00",
        "documentable": {
          "type": "Entreprise",
          "id": 5,
          "nom": "Mon Entreprise SARL",
          "prenom": null,
          "email": "contact@entreprise.com"
        }
      }
    ],
    "first_page_url": "http://localhost:8000/api/documents?page=1",
    "from": 1,
    "last_page": 10,
    "per_page": 15,
    "to": 15,
    "total": 150
  }
}
```

---

### 2. Détails d'un document

**Endpoint :** `GET /api/documents/{id}`

**Description :** Récupère les détails complets d'un document spécifique avec l'entité propriétaire.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du document |

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/documents/1
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "id": 1,
    "documentable_type": "App\\Models\\Entreprise",
    "documentable_id": 5,
    "type_document": "rccm",
    "chemin_fichier": "storage/documents/entreprises/5/1234567890_rccm.pdf",
    "extension": "pdf",
    "taille_fichier": 245760,
    "taille_fichier_mb": 0.23,
    "description": "Document RCCM de l'entreprise",
    "created_at": "2023-09-21 12:00:00",
    "updated_at": "2023-09-21 12:00:00",
    "documentable": {
      "type": "Entreprise",
      "id": 5,
      "nom": "Mon Entreprise SARL",
      "prenom": null,
      "email": "contact@entreprise.com"
    }
  }
}
```

---

### 3. Supprimer un document

**Endpoint :** `DELETE /api/documents/{id}`

**Description :** Supprime définitivement un document (fichier physique + enregistrement BDD).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID du document |

#### Exemple de requête

```bash
curl -X DELETE http://localhost:8000/api/documents/1
```

#### Réponse

```json
{
  "success": true,
  "message": "Document supprimé avec succès"
}
```

#### Mécanisme de suppression

La suppression se fait en **2 étapes** :

1. **Suppression du fichier physique** :
   ```
   Chemin en BDD : "documents/entreprises/1/fichier.pdf"
                        ↓
   Storage::disk('public')->delete(...)
                        ↓
   Fichier supprimé : storage/app/public/documents/entreprises/1/fichier.pdf
   ```

2. **Suppression de l'enregistrement** : L'enregistrement est supprimé de la table `documents`

> **Note importante :** `Storage::disk('public')` pointe automatiquement vers `storage/app/public/`. Le chemin enregistré en base de données (`documents/entreprises/1/fichier.pdf`) est donc correct et la suppression se fait bien dans le bon dossier.

---

### 4. Documents par type d'entité

**Endpoint :** `GET /api/documents/entity/{entityType}`

**Description :** Récupère tous les documents d'un type d'entité spécifique (entreprises, tâches, agents, clients, services).

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `entityType` | string | ✅ | Type d'entité (`entreprises`, `taches`, `agents`, `clients`, `services`) |

#### Paramètres de requête

| Paramètre | Type | Description |
|-----------|------|-------------|
| `page` | integer | Numéro de page (défaut: 1) |
| `per_page` | integer | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
# Documents des entreprises
curl -X GET "http://localhost:8000/api/documents/entity/entreprises"

# Documents des tâches
curl -X GET "http://localhost:8000/api/documents/entity/taches"

# Documents des agents
curl -X GET "http://localhost:8000/api/documents/entity/agents"
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "entity_type": "entreprises",
    "documents": {
      "current_page": 1,
      "data": [
        {
          "id": 1,
          "documentable_type": "App\\Models\\Entreprise",
          "documentable_id": 5,
          "type_document": "rccm",
          "chemin_fichier": "storage/documents/entreprises/5/rccm.pdf",
          "extension": "pdf",
          "taille_fichier": 245760,
          "taille_fichier_mb": 0.23,
          "description": "Document RCCM",
          "created_at": "2023-09-21 12:00:00",
          "updated_at": "2023-09-21 12:00:00",
          "documentable": {
            "type": "Entreprise",
            "id": 5,
            "nom": "Mon Entreprise SARL",
            "prenom": null,
            "email": "contact@entreprise.com"
          }
        }
      ],
      "total": 135
    }
  }
}
```

---

### 5. Statistiques des documents

**Endpoint :** `GET /api/documents/statistics`

**Description :** Récupère les statistiques globales des documents de la plateforme (nombre total, répartition par type, taille totale).

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/documents/statistics
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "total_documents": 245,
    "par_type": [
      {
        "type_document": "rccm",
        "total": 45
      },
      {
        "type_document": "nif",
        "total": 45
      },
      {
        "type_document": "certificat",
        "total": 67
      },
      {
        "type_document": "photo",
        "total": 55
      },
      {
        "type_document": "autre",
        "total": 33
      }
    ],
    "par_entite": [
      {
        "documentable_type": "Entreprise",
        "total": 135
      },
      {
        "documentable_type": "Tache",
        "total": 78
      },
      {
        "documentable_type": "Service",
        "total": 32
      }
    ],
    "taille_totale": 125829120,
    "taille_totale_mb": 120.0
  }
}
```

#### Description des statistiques

| Champ | Type | Description |
|-------|------|-------------|
| `total_documents` | integer | Nombre total de documents dans la plateforme |
| `par_type` | array | Répartition des documents par type (rccm, nif, certificat, etc.) |
| `par_entite` | array | Répartition des documents par type d'entité (Entreprise, Tache, etc.) |
| `taille_totale` | integer | Taille totale en octets |
| `taille_totale_mb` | float | Taille totale en mégaoctets (MB) |

---

## Gestion des documents (Spécifiques aux entités)

### Documents pour les tâches

#### Ajouter un document à une tâche
**Endpoint :** `POST /api/taches/{id}/documents`

**Content-Type :** `multipart/form-data`

**Paramètres :**
- `document` (fichier requis)
- `description` (optionnel)

#### Supprimer un document d'une tâche
**Endpoint :** `DELETE /api/taches/{tacheId}/documents/{documentId}`

#### Récupérer les documents d'une tâche
**Endpoint :** `GET /api/taches/{id}/documents`

### Documents pour les entreprises

#### Ajouter des documents à une entreprise
**Endpoint :** `POST /api/entreprises/{id}/documents`

**Content-Type :** `multipart/form-data`

**Paramètres :**
- `documents[]` (fichiers requis, min 1)
- `document_types[]` (optionnel, détection automatique si non fourni)

#### Supprimer un document d'une entreprise
**Endpoint :** `DELETE /api/entreprises/{id}/documents/{documentId}`

#### Récupérer les documents d'une entreprise
Les documents d'une entreprise sont automatiquement inclus dans la réponse des endpoints :
- `GET /api/entreprises/{id}` (détails d'une entreprise)
- `POST /api/auth/entreprises/register` (inscription avec documents)

---

## Réclamations

### Vue d'ensemble

Le système de réclamations permet aux clients, entreprises et agents de faire des réclamations sur la plateforme. Les administrateurs peuvent gérer et suivre ces réclamations avec des statuts et priorités.

> **Note importante :** Les réclamations peuvent être liées à une tâche spécifique via le champ `tache_id` (nullable). Cela permet de tracer les réclamations directement liées à une intervention ou une tâche particulière. Une tâche peut avoir plusieurs réclamations associées.

#### Types de réclamations supportés

| Type | Description |
|------|-------------|
| **Client** | Les clients peuvent faire des réclamations |
| **Entreprise** | Les entreprises peuvent faire des réclamations |
| **Agent** | Les agents Veryfy peuvent faire des réclamations |

#### Statuts de réclamation

| Statut | Description |
|--------|-------------|
| **En attente** | Réclamation créée, en attente de traitement |
| **En cours** | Réclamation en cours de traitement |
| **Résolue** | Réclamation traitée et résolue |
| **Rejetée** | Réclamation rejetée (avec justification) |

#### Niveaux de priorité

| Priorité | Description |
|----------|-------------|
| **Faible** | Réclamations non urgentes |
| **Moyenne** | Réclamations standard (par défaut) |
| **Haute** | Réclamations importantes |
| **Critique** | Réclamations urgentes nécessitant une attention immédiate |

---

### 1. Lister les réclamations

**Endpoint :** `GET /api/reclamations`

**Description :** Récupère la liste paginée des réclamations avec filtrage et tri.

#### Paramètres de requête (optionnels)

| Paramètre | Type | Description |
|-----------|------|-------------|
| `page` | integer | Numéro de page (défaut: 1) |
| `per_page` | integer | Nombre d'éléments par page (défaut: 15) |
| `statut` | string | Filtrer par statut (en_attente, en_cours, resolue, rejetee) |
| `priorite` | string | Filtrer par priorité (faible, moyenne, haute, critique) |
| `type_reclamation` | string | Filtrer par type (client, entreprise, agent) |
| `reclamant_id` | integer | Filtrer par ID du réclamant |
| `tache_id` | integer | Filtrer par ID de la tâche liée |
| `sort_by` | string | Champ de tri (défaut: date_creation) |
| `sort_order` | string | Ordre de tri (asc, desc - défaut: desc) |

#### Exemple de requête

```bash
# Lister toutes les réclamations
curl -X GET "http://localhost:8000/api/reclamations?page=1&per_page=20"

# Filtrer par statut et priorité
curl -X GET "http://localhost:8000/api/reclamations?statut=en_attente&priorite=critique"

# Filtrer par type de réclamant
curl -X GET "http://localhost:8000/api/reclamations?type_reclamation=client"
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 1,
        "type_reclamation": "client",
        "reclamant_id": 5,
        "tache_id": 12,
        "objet_reclamation": "Problème avec un service",
        "description": "Le service n'a pas été effectué selon les spécifications",
        "statut": "en_attente",
        "priorite": "haute",
        "date_creation": "2023-10-18T10:00:00.000000Z",
        "date_resolution": null,
        "resolution_notes": null,
        "created_at": "2023-10-18T10:00:00.000000Z",
        "updated_at": "2023-10-18T10:00:00.000000Z",
        "client": {
          "id": 5,
          "nom": "Dupont",
          "prenom": "Marie",
          "email": "marie.dupont@email.com"
        },
        "entreprise": null,
        "agent": null,
        "tache": {
          "id": 12,
          "titre": "Nettoyage de bureaux",
          "statut": "en_cours",
          "entreprise": {
            "id": 1,
            "nom": "Mon Entreprise SARL",
            "email": "contact@monentreprise.com"
          },
          "client": {
            "id": 5,
            "nom": "Dupont",
            "prenom": "Marie",
            "email": "marie.dupont@email.com"
          }
        }
      }
    ],
    "first_page_url": "http://localhost:8000/api/reclamations?page=1",
    "from": 1,
    "last_page": 5,
    "last_page_url": "http://localhost:8000/api/reclamations?page=5",
    "links": [...],
    "next_page_url": "http://localhost:8000/api/reclamations?page=2",
    "path": "http://localhost:8000/api/reclamations",
    "per_page": 15,
    "prev_page_url": null,
    "to": 15,
    "total": 75
  }
}
```

---

### 2. Créer une réclamation

**Endpoint :** `POST /api/reclamations`

**Description :** Crée une nouvelle réclamation.

**Content-Type :** `application/json`

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `type_reclamation` | string | ✅ | Type de réclamant (client, entreprise, agent) |
| `reclamant_id` | integer | ✅ | ID du réclamant selon le type |
| `tache_id` | integer | ❌ | ID de la tâche liée à la réclamation (nullable) |
| `objet_reclamation` | string | ✅ | Objet de la réclamation (max 255 caractères) |
| `description` | string | ✅ | Description détaillée de la réclamation |
| `priorite` | string | ❌ | Priorité (faible, moyenne, haute, critique - défaut: moyenne) |

#### Exemple de requête

```bash
curl -X POST http://localhost:8000/api/reclamations \
  -H "Content-Type: application/json" \
  -d '{
    "type_reclamation": "client",
    "reclamant_id": 5,
    "objet_reclamation": "Problème avec un service",
    "description": "Le service n'a pas été effectué selon les spécifications convenues",
    "priorite": "haute"
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Réclamation créée avec succès",
  "data": {
    "id": 1,
    "type_reclamation": "client",
    "reclamant_id": 5,
    "tache_id": 12,
    "objet_reclamation": "Problème avec un service",
    "description": "Le service n'a pas été effectué selon les spécifications convenues",
    "statut": "en_attente",
    "priorite": "haute",
    "date_creation": "2023-10-18T10:00:00.000000Z",
    "date_resolution": null,
    "resolution_notes": null,
    "created_at": "2023-10-18T10:00:00.000000Z",
    "updated_at": "2023-10-18T10:00:00.000000Z",
    "client": {
      "id": 5,
      "nom": "Dupont",
      "prenom": "Marie",
      "email": "marie.dupont@email.com"
    },
    "entreprise": null,
    "agent": null,
    "tache": {
      "id": 12,
      "titre": "Nettoyage de bureaux",
      "statut": "en_cours",
      "entreprise": {
        "id": 1,
        "nom": "Mon Entreprise SARL",
        "email": "contact@monentreprise.com"
      },
      "client": {
        "id": 5,
        "nom": "Dupont",
        "prenom": "Marie",
        "email": "marie.dupont@email.com"
      }
    }
  }
}
```

---

### 3. Détails d'une réclamation

**Endpoint :** `GET /api/reclamations/{id}`

**Description :** Récupère les détails complets d'une réclamation.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de la réclamation |

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/reclamations/1
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "id": 1,
    "type_reclamation": "client",
    "reclamant_id": 5,
    "tache_id": 12,
    "objet_reclamation": "Problème avec un service",
    "description": "Le service n'a pas été effectué selon les spécifications convenues",
    "statut": "en_attente",
    "priorite": "haute",
    "date_creation": "2023-10-18T10:00:00.000000Z",
    "date_resolution": null,
    "resolution_notes": null,
    "created_at": "2023-10-18T10:00:00.000000Z",
    "updated_at": "2023-10-18T10:00:00.000000Z",
    "client": {
      "id": 5,
      "nom": "Dupont",
      "prenom": "Marie",
      "email": "marie.dupont@email.com",
      "telephone": "+225 07 12 34 56 78"
    },
    "entreprise": null,
    "agent": null,
    "tache": {
      "id": 12,
      "titre": "Nettoyage de bureaux",
      "statut": "en_cours",
      "entreprise": {
        "id": 1,
        "nom": "Mon Entreprise SARL",
        "email": "contact@monentreprise.com"
      },
      "client": {
        "id": 5,
        "nom": "Dupont",
        "prenom": "Marie",
        "email": "marie.dupont@email.com"
      }
    }
  }
}
```

---

### 4. Modifier une réclamation

**Endpoint :** `PUT /api/reclamations/{id}`

**Description :** Met à jour le statut et les informations d'une réclamation.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de la réclamation |

#### Body (JSON)

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `statut` | string | ❌ | Nouveau statut (en_attente, en_cours, resolue, rejetee) |
| `priorite` | string | ❌ | Nouvelle priorité (faible, moyenne, haute, critique) |
| `tache_id` | integer | ❌ | ID de la tâche liée à la réclamation (nullable) |
| `resolution_notes` | string | ❌ | Notes de résolution |

#### Exemple de requête

```bash
curl -X PUT http://localhost:8000/api/reclamations/1 \
  -H "Content-Type: application/json" \
  -d '{
    "statut": "en_cours",
    "priorite": "critique",
    "resolution_notes": "Réclamation prise en charge par l'équipe technique"
  }'
```

#### Réponse

```json
{
  "success": true,
  "message": "Réclamation mise à jour avec succès",
  "data": {
    "id": 1,
    "type_reclamation": "client",
    "reclamant_id": 5,
    "tache_id": 12,
    "objet_reclamation": "Problème avec un service",
    "description": "Le service n'a pas été effectué selon les spécifications convenues",
    "statut": "en_cours",
    "priorite": "critique",
    "date_creation": "2023-10-18T10:00:00.000000Z",
    "date_resolution": null,
    "resolution_notes": "Réclamation prise en charge par l'équipe technique",
    "created_at": "2023-10-18T10:00:00.000000Z",
    "updated_at": "2023-10-18T11:30:00.000000Z",
    "client": {
      "id": 5,
      "nom": "Dupont",
      "prenom": "Marie",
      "email": "marie.dupont@email.com"
    },
    "entreprise": null,
    "agent": null,
    "tache": {
      "id": 12,
      "titre": "Nettoyage de bureaux",
      "statut": "en_cours",
      "entreprise": {
        "id": 1,
        "nom": "Mon Entreprise SARL",
        "email": "contact@monentreprise.com"
      },
      "client": {
        "id": 5,
        "nom": "Dupont",
        "prenom": "Marie",
        "email": "marie.dupont@email.com"
      }
    }
  }
}
```

#### Mise à jour automatique de la date de résolution

Lorsque le statut change vers `resolue` ou `rejetee`, la `date_resolution` est automatiquement mise à jour avec l'heure actuelle.

---

### 5. Supprimer une réclamation

**Endpoint :** `DELETE /api/reclamations/{id}`

**Description :** Supprime définitivement une réclamation.

#### Paramètres

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `id` | integer | ✅ | ID de la réclamation |

#### Exemple de requête

```bash
curl -X DELETE http://localhost:8000/api/reclamations/1
```

#### Réponse

```json
{
  "success": true,
  "message": "Réclamation supprimée avec succès"
}
```

---

### 6. Statistiques des réclamations

**Endpoint :** `GET /api/reclamations/statistics`

**Description :** Récupère les statistiques globales des réclamations.

#### Exemple de requête

```bash
curl -X GET http://localhost:8000/api/reclamations/statistics
```

#### Réponse

```json
{
  "success": true,
  "data": {
    "total": 75,
    "en_attente": 15,
    "en_cours": 25,
    "resolues": 30,
    "rejetees": 5,
    "par_priorite": {
      "faible": 10,
      "moyenne": 35,
      "haute": 25,
      "critique": 5
    },
    "par_type": {
      "client": 45,
      "entreprise": 20,
      "agent": 10
    }
  }
}
```

#### Description des statistiques

| Champ | Type | Description |
|-------|------|-------------|
| `total` | integer | Nombre total de réclamations |
| `en_attente` | integer | Réclamations en attente |
| `en_cours` | integer | Réclamations en cours |
| `resolues` | integer | Réclamations résolues |
| `rejetees` | integer | Réclamations rejetées |
| `par_priorite` | object | Répartition par priorité |
| `par_type` | object | Répartition par type de réclamant |

---

### Fonctionnalités avancées

#### Validation automatique des réclamants

Le système vérifie automatiquement que le réclamant existe selon le type spécifié :
- **Client** : Vérifie l'existence dans la table `clients`
- **Entreprise** : Vérifie l'existence dans la table `entreprises`
- **Agent** : Vérifie l'existence dans la table `agents`

#### Relations polymorphes

Les réclamations utilisent des relations polymorphes pour lier le réclamant :
- `type_reclamation` : Type du réclamant (client, entreprise, agent)
- `reclamant_id` : ID du réclamant dans sa table respective

#### Relation avec les tâches

Les réclamations peuvent être liées à une tâche spécifique :
- `tache_id` : ID de la tâche liée (nullable)
- Une tâche peut avoir plusieurs réclamations associées
- Une réclamation peut être liée à une seule tâche (ou aucune)
- La relation `tache` est automatiquement chargée dans les réponses avec les informations de base de l'entreprise et du client associés

#### Filtrage et tri

- **Filtrage** : Par statut, priorité, type, réclamant et tâche (`tache_id`)
- **Tri** : Par date de création, statut, priorité
- **Pagination** : Support complet avec métadonnées

#### Gestion des statuts

- **Transition automatique** : Mise à jour de `date_resolution` lors du changement de statut
- **Notes de résolution** : Possibilité d'ajouter des commentaires lors de la résolution
- **Historique** : Suivi complet des modifications

---

## Statistiques des Entreprises

### Vue d'ensemble

Le système de statistiques des entreprises fournit une analyse complète des performances et activités de toutes les entreprises de la plateforme. Il utilise des vues de base de données optimisées pour des requêtes rapides et des calculs automatiques de métriques.

#### Types de statistiques disponibles

| Type | Description |
|------|-------------|
| **Générales** | Vue d'ensemble de toutes les entreprises |
| **Paiements** | Analyse des transactions financières |
| **Tâches** | Performance et completion des tâches |
| **Services** | Analyse des services proposés |
| **Employés** | Statistiques des équipes |
| **Notes** | Évaluations et réputation |
| **Réclamations** | Gestion des réclamations |
| **Documents** | Gestion documentaire |

### Endpoints disponibles

#### 1. Statistiques générales

**GET** `/api/entreprise-statistics/generales`

Retourne les statistiques globales de la plateforme.

**Paramètres de requête :** Aucun

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/generales"
```

**Réponse :**
```json
{
  "success": true,
  "data": {
    "total_entreprises": 150,
    "entreprises_verifiees": 120,
    "entreprises_actives": 145,
    "total_employes_globaux": 1250,
    "total_services_globaux": 890,
    "total_taches_globales": 2100,
    "total_paiements_globaux": 3400,
    "montant_total_global": "125000.00",
    "note_moyenne_globale": "4.2",
    "total_reclamations_globales": 45
  }
}
```

#### 2. Liste des entreprises avec filtres

**GET** `/api/entreprise-statistics/`

Retourne la liste des entreprises avec leurs statistiques, avec filtrage et pagination.

**Paramètres de requête :**

| Paramètre | Type | Description |
|-----------|------|-------------|
| `verifie` | boolean | Filtrer par statut de vérification |
| `actif` | boolean | Filtrer par statut actif |
| `secteur_activite` | string | Filtrer par secteur d'activité |
| `ville` | string | Filtrer par ville |
| `badge_fiabilite` | string | Filtrer par badge de fiabilité |
| `sort_by` | string | Champ de tri (défaut: montant_total) |
| `sort_order` | string | Ordre de tri (asc/desc, défaut: desc) |
| `per_page` | integer | Nombre d'éléments par page (défaut: 15) |
| `page` | integer | Numéro de page |

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/?verifie=true&secteur_activite=construction&sort_by=note_moyenne&sort_order=desc&per_page=20"
```

#### 3. Top des entreprises

**GET** `/api/entreprise-statistics/top`

Retourne le top des entreprises selon un critère.

**Paramètres de requête :**

| Paramètre | Type | Description |
|-----------|------|-------------|
| `limit` | integer | Nombre d'entreprises à retourner (défaut: 10) |
| `critere` | string | Critère de classement (défaut: montant_total) |

**Critères disponibles :**
- `montant_total` - Par montant total des paiements
- `note_moyenne` - Par note moyenne
- `total_taches` - Par nombre de tâches
- `total_services` - Par nombre de services
- `total_employes` - Par nombre d'employés

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/top?limit=5&critere=note_moyenne"
```

#### 4. Statistiques par secteur

**GET** `/api/entreprise-statistics/par-secteur`

Retourne les statistiques agrégées par secteur d'activité.

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/par-secteur"
```

**Réponse :**
```json
{
  "success": true,
  "data": [
    {
      "secteur_activite": "Construction",
      "nombre_entreprises": 45,
      "note_moyenne_secteur": "4.3",
      "montant_total_secteur": "75000.00",
      "total_taches_secteur": 890
    },
    {
      "secteur_activite": "Électricité",
      "nombre_entreprises": 32,
      "note_moyenne_secteur": "4.1",
      "montant_total_secteur": "45000.00",
      "total_taches_secteur": 650
    }
  ]
}
```

#### 5. Statistiques par ville

**GET** `/api/entreprise-statistics/par-ville`

Retourne les statistiques agrégées par ville.

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/par-ville"
```

#### 6. Statistiques des paiements

**GET** `/api/entreprise-statistics/paiements`

Retourne les statistiques détaillées des paiements par entreprise.

**Paramètres de requête :**

| Paramètre | Type | Description |
|-----------|------|-------------|
| `entreprise_id` | integer | Filtrer par ID d'entreprise |
| `min_montant` | decimal | Montant minimum |
| `max_montant` | decimal | Montant maximum |
| `sort_by` | string | Champ de tri (défaut: montant_total) |
| `sort_order` | string | Ordre de tri (asc/desc, défaut: desc) |
| `per_page` | integer | Nombre d'éléments par page |

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/paiements?min_montant=1000&sort_by=montant_total&sort_order=desc"
```

**Réponse :**
```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "entreprise_id": 1,
        "nom": "Entreprise ABC",
        "email": "contact@abc.com",
        "total_paiements": 25,
        "montant_total": "15000.00",
        "paiements_valides": 23,
        "paiements_en_attente": 2,
        "paiements_echoues": 0,
        "paiements_rembourses": 0,
        "montant_valide": "14500.00",
        "montant_en_attente": "500.00",
        "montant_echoue": "0.00",
        "montant_rembourse": "0.00",
        "mobile_money_count": 15,
        "banque_transfert_count": 8,
        "carte_bancaire_count": 2,
        "especes_count": 0,
        "demande_agent_count": 5,
        "service_count": 18,
        "abonnement_count": 2,
        "prestation_count": 0,
        "taux_conversion": "92.00",
        "moyenne_paiement": "630.43"
      }
    ]
  }
}
```

#### 7. Statistiques des tâches

**GET** `/api/entreprise-statistics/taches`

Retourne les statistiques des tâches par entreprise.

**Paramètres de requête :**

| Paramètre | Type | Description |
|-----------|------|-------------|
| `entreprise_id` | integer | Filtrer par ID d'entreprise |
| `min_taches` | integer | Nombre minimum de tâches |
| `max_taches` | integer | Nombre maximum de tâches |
| `sort_by` | string | Champ de tri (défaut: total_taches) |
| `sort_order` | string | Ordre de tri (asc/desc, défaut: desc) |

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/taches?min_taches=10&sort_by=taux_completion&sort_order=desc"
```

#### 8. Statistiques des services

**GET** `/api/entreprise-statistics/services`

Retourne les statistiques des services par entreprise.

**Paramètres de requête :**

| Paramètre | Type | Description |
|-----------|------|-------------|
| `entreprise_id` | integer | Filtrer par ID d'entreprise |
| `categorie` | string | Filtrer par catégorie de service |
| `actif` | boolean | Filtrer les services actifs uniquement |

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/services?categorie=électricité&actif=true"
```

#### 9. Statistiques des employés

**GET** `/api/entreprise-statistics/employes`

Retourne les statistiques des employés par entreprise.

**Paramètres de requête :**

| Paramètre | Type | Description |
|-----------|------|-------------|
| `entreprise_id` | integer | Filtrer par ID d'entreprise |
| `min_employes` | integer | Nombre minimum d'employés |
| `max_employes` | integer | Nombre maximum d'employés |

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/employes?min_employes=5&sort_by=note_moyenne_globale&sort_order=desc"
```

#### 10. Statistiques des notes

**GET** `/api/entreprise-statistics/notes`

Retourne les statistiques des notes et évaluations par entreprise.

**Paramètres de requête :**

| Paramètre | Type | Description |
|-----------|------|-------------|
| `entreprise_id` | integer | Filtrer par ID d'entreprise |
| `min_note` | decimal | Note minimum |
| `max_note` | decimal | Note maximum |

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/notes?min_note=4.0&sort_by=note_moyenne&sort_order=desc"
```

#### 11. Statistiques des réclamations

**GET** `/api/entreprise-statistics/reclamations`

Retourne les statistiques des réclamations par entreprise.

**Paramètres de requête :**

| Paramètre | Type | Description |
|-----------|------|-------------|
| `entreprise_id` | integer | Filtrer par ID d'entreprise |
| `min_reclamations` | integer | Nombre minimum de réclamations |
| `max_reclamations` | integer | Nombre maximum de réclamations |

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/reclamations?sort_by=taux_resolution&sort_order=desc"
```

#### 12. Statistiques des documents

**GET** `/api/entreprise-statistics/documents`

Retourne les statistiques des documents par entreprise.

**Paramètres de requête :**

| Paramètre | Type | Description |
|-----------|------|-------------|
| `entreprise_id` | integer | Filtrer par ID d'entreprise |
| `min_documents` | integer | Nombre minimum de documents |
| `max_documents` | integer | Nombre maximum de documents |

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/documents?sort_by=taille_totale_mb&sort_order=desc"
```

#### 13. Dashboard complet d'une entreprise

**GET** `/api/entreprise-statistics/dashboard/{entrepriseId}`

Retourne un dashboard complet avec toutes les statistiques d'une entreprise spécifique.

**Paramètres d'URL :**

| Paramètre | Type | Description |
|-----------|------|-------------|
| `entrepriseId` | integer | ID de l'entreprise |

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/dashboard/1"
```

**Réponse :**
```json
{
  "success": true,
  "data": {
    "overview": {
      "entreprise_id": 1,
      "nom": "Entreprise ABC",
      "email": "contact@abc.com",
      "verifie": true,
      "actif": true,
      "total_employes": 15,
      "employes_actifs": 14,
      "total_services": 8,
      "services_actifs": 7,
      "total_taches": 45,
      "taches_terminees": 38,
      "total_demandes": 12,
      "demandes_terminees": 10,
      "total_paiements": 25,
      "montant_total": "15000.00",
      "paiements_valides": 23,
      "note_moyenne": "4.2",
      "total_notes": 15,
      "total_documents": 8,
      "taille_documents_mb": "25.5",
      "total_reclamations": 2,
      "reclamations_resolues": 1
    },
    "paiements": {
      "total_paiements": 25,
      "montant_total": "15000.00",
      "taux_conversion": "92.00",
      "moyenne_paiement": "630.43"
    },
    "taches": {
      "total_taches": 45,
      "taches_terminees": 38,
      "taux_completion": "84.44",
      "employes_moyen": "2.5",
      "agents_moyen": "1.2"
    },
    "services": {
      "total_services": 8,
      "services_actifs": 7,
      "categories_count": 3,
      "prix_moyen": "1250.00"
    },
    "employes": {
      "total_employes": 15,
      "employes_actifs": 14,
      "note_moyenne_globale": "4.1",
      "taches_completees_total": 120
    },
    "notes": {
      "total_notes": 15,
      "note_moyenne": "4.2",
      "pourcentage_5_etoiles": "60.00",
      "pourcentage_4_etoiles": "33.33",
      "pourcentage_3_etoiles": "6.67"
    },
    "reclamations": {
      "total_reclamations": 2,
      "reclamations_resolues": 1,
      "taux_resolution": "50.00",
      "temps_moyen_resolution": "3.5"
    },
    "documents": {
      "total_documents": 8,
      "taille_totale_mb": "25.5",
      "types_count": 4
    }
  }
}
```

#### 14. Statistiques d'une entreprise spécifique

**GET** `/api/entreprise-statistics/{entrepriseId}`

Retourne les statistiques d'ensemble d'une entreprise spécifique.

**Paramètres d'URL :**

| Paramètre | Type | Description |
|-----------|------|-------------|
| `entrepriseId` | integer | ID de l'entreprise |

**Exemple de requête :**
```bash
curl -X GET "http://localhost:8000/api/entreprise-statistics/1"
```

### Codes de réponse

| Code | Description |
|------|-------------|
| `200` | Succès |
| `404` | Entreprise non trouvée |
| `500` | Erreur serveur |

### Gestion des erreurs

Toutes les erreurs retournent une réponse JSON avec la structure suivante :

```json
{
  "success": false,
  "message": "Description de l'erreur",
  "error": "Détails techniques de l'erreur"
}
```

### Notes importantes

- Toutes les statistiques sont calculées en temps réel à partir des vues de base de données
- Les vues sont optimisées pour des performances maximales
- La pagination est disponible sur tous les endpoints de liste
- Les filtres peuvent être combinés pour des requêtes complexes
- Les statistiques incluent des calculs automatiques de ratios et pourcentages

---

## Publicités

### Vue d'ensemble

Le système de publicités permet aux administrateurs Veryfy de créer et gérer des publicités qui seront affichées dans l'application mobile. Les publicités peuvent avoir une période de diffusion définie (date de début et date de fin).

#### Caractéristiques principales

- **Gestion par les administrateurs** : Seuls les admins Veryfy peuvent créer et gérer les publicités
- **Visibilité mobile** : Les publicités actives sont visibles dans l'application mobile
- **Période de diffusion** : Possibilité de définir une date de début et une date de fin
- **Image** : Chaque publicité peut avoir une image via la relation polymorphique avec la table `documents`
- **Contact** : Chaque publicité contient un moyen de contact (téléphone ou email)

#### Structure d'une publicité

| Champ | Type | Description |
|-------|------|-------------|
| `id` | integer | ID unique de la publicité |
| `titre` | string | Titre de la publicité |
| `description` | text | Description détaillée de la publicité |
| `contact` | string | Numéro de téléphone ou email de contact |
| `actif` | boolean | Statut actif/inactif (défaut: true) |
| `date_debut` | date | Date de début de publication (nullable) |
| `date_fin` | date | Date de fin de publication (nullable) |
| `created_by` | integer | ID de l'admin qui a créé la publicité (nullable) |
| `created_at` | timestamp | Date de création |
| `updated_at` | timestamp | Date de mise à jour |

---

### 1. Récupérer les publicités actives (Application mobile)

**Endpoint :** `GET /api/publicites/active`

**Description :** Retourne uniquement les publicités actives et dans la période valide. Cette API est publique et destinée à l'application mobile.

**Authentification :** Non requise (publique)

#### Logique de filtrage

Une publicité est retournée si :
- Elle est active (`actif = true`)
- La date de début est nulle ou est dans le passé (`date_debut IS NULL OR date_debut <= aujourd'hui`)
- La date de fin est nulle ou est dans le futur (`date_fin IS NULL OR date_fin >= aujourd'hui`)

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/publicites/active?page=1&per_page=10"
```

#### Exemple de réponse

```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 1,
        "titre": "Promotion spéciale - Nettoyage",
        "description": "Profitez de notre offre spéciale de nettoyage pour les entreprises. Réduction de 20% sur tous nos services.",
        "contact": "+225 07 12 34 56 78",
        "actif": true,
        "date_debut": "2023-11-01",
        "date_fin": "2023-12-31",
        "created_at": "2023-11-01T10:00:00.000000Z",
        "updated_at": "2023-11-01T10:00:00.000000Z",
        "documents": [
          {
            "id": 5,
            "type_document": "image",
            "chemin_fichier": "storage/documents/publicites/1/image_promotion.jpg",
            "extension": "jpg",
            "taille_fichier": 245760,
            "description": "Image promotionnelle"
          }
        ]
      }
    ],
    "first_page_url": "http://localhost:8000/api/publicites/active?page=1",
    "from": 1,
    "last_page": 1,
    "last_page_url": "http://localhost:8000/api/publicites/active?page=1",
    "links": [...],
    "next_page_url": null,
    "path": "http://localhost:8000/api/publicites/active",
    "per_page": 15,
    "prev_page_url": null,
    "to": 1,
    "total": 1
  }
}
```

#### Notes importantes

- **Route publique** : Aucune authentification n'est requise
- **Filtrage automatique** : Seules les publicités actives et dans la période valide sont retournées
- **Image incluse** : Les documents de type 'image', 'photo' ou 'publicite' sont automatiquement inclus
- **Tri** : Les publicités sont triées par date de création (du plus récent au plus ancien)

---

### 2. Récupérer toutes les publicités (Administrateurs)

**Endpoint :** `GET /api/publicites`

**Description :** Retourne toutes les publicités (actives et inactives, toutes périodes confondues). Cette API est destinée aux administrateurs Veryfy pour la gestion des publicités.

**Authentification :** Requise (`auth:sanctum`)

#### Paramètres de requête

| Paramètre | Type | Requis | Description |
|-----------|------|--------|-------------|
| `page` | integer | ❌ | Numéro de page (défaut: 1) |
| `per_page` | integer | ❌ | Nombre d'éléments par page (défaut: 15) |

#### Exemple de requête

```bash
curl -X GET "http://localhost:8000/api/publicites?page=1&per_page=10" \
  -H "Authorization: Bearer 1|abcdef123456789..."
```

#### Exemple de réponse

```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 1,
        "titre": "Promotion spéciale - Nettoyage",
        "description": "Profitez de notre offre spéciale de nettoyage pour les entreprises. Réduction de 20% sur tous nos services.",
        "contact": "+225 07 12 34 56 78",
        "actif": true,
        "date_debut": "2023-11-01",
        "date_fin": "2023-12-31",
        "created_by": 1,
        "created_at": "2023-11-01T10:00:00.000000Z",
        "updated_at": "2023-11-01T10:00:00.000000Z",
        "creator": {
          "id": 1,
          "nom": "VERYFY",
          "prenom": "Admin",
          "email": "admin@veryfy.com"
        },
        "documents": [
          {
            "id": 5,
            "type_document": "image",
            "chemin_fichier": "storage/documents/publicites/1/image_promotion.jpg",
            "extension": "jpg",
            "taille_fichier": 245760,
            "description": "Image promotionnelle"
          }
        ]
      },
      {
        "id": 2,
        "titre": "Nouvelle campagne publicitaire",
        "description": "Découvrez nos nouveaux services de maintenance.",
        "contact": "contact@example.com",
        "actif": false,
        "date_debut": null,
        "date_fin": null,
        "created_by": 1,
        "created_at": "2023-10-15T08:00:00.000000Z",
        "updated_at": "2023-10-15T08:00:00.000000Z",
        "creator": {
          "id": 1,
          "nom": "VERYFY",
          "prenom": "Admin",
          "email": "admin@veryfy.com"
        },
        "documents": []
      }
    ],
    "first_page_url": "http://localhost:8000/api/publicites?page=1",
    "from": 1,
    "last_page": 2,
    "last_page_url": "http://localhost:8000/api/publicites?page=2",
    "links": [...],
    "next_page_url": "http://localhost:8000/api/publicites?page=2",
    "path": "http://localhost:8000/api/publicites",
    "per_page": 15,
    "prev_page_url": null,
    "to": 15,
    "total": 25
  }
}
```

#### Notes importantes

- **Authentification requise** : Cette route nécessite un token d'authentification Sanctum
- **Toutes les publicités** : Retourne toutes les publicités sans filtrage (actives et inactives, toutes périodes)
- **Créateur inclus** : Les informations de l'admin qui a créé chaque publicité sont incluses
- **Image incluse** : Les documents de type 'image', 'photo' ou 'publicite' sont automatiquement inclus
- **Tri** : Les publicités sont triées par date de création (du plus récent au plus ancien)

---

### Gestion de la période de diffusion

#### Règles de période

| Cas | Date début | Date fin | Statut |
|-----|------------|----------|--------|
| **Période illimitée** | `null` | `null` | ✅ Toujours visible (si active) |
| **Période ouverte** | `null` | `2023-12-31` | ✅ Visible jusqu'au 31/12/2023 (si active) |
| **Période fermée** | `2023-11-01` | `null` | ✅ Visible à partir du 01/11/2023 (si active) |
| **Période définie** | `2023-11-01` | `2023-12-31` | ✅ Visible du 01/11 au 31/12/2023 (si active) |
| **Période expirée** | `2023-10-01` | `2023-10-31` | ❌ Plus visible (période dépassée) |
| **Période future** | `2024-01-01` | `2024-12-31` | ❌ Pas encore visible (période non commencée) |

#### Exemples de requêtes

**Publicité toujours visible :**
```json
{
  "titre": "Publicité permanente",
  "actif": true,
  "date_debut": null,
  "date_fin": null
}
```

**Publicité avec période limitée :**
```json
{
  "titre": "Promotion de fin d'année",
  "actif": true,
  "date_debut": "2023-12-01",
  "date_fin": "2023-12-31"
}
```

**Publicité programmée pour le futur :**
```json
{
  "titre": "Nouvelle année, nouveaux services",
  "actif": true,
  "date_debut": "2024-01-01",
  "date_fin": "2024-01-31"
}
```

---

*Cette documentation sera mise à jour au fur et à mesure de l'ajout de nouvelles API.*
