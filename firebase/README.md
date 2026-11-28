# Firebase Setup for Eternal Legends

This document describes the Firebase configuration needed for the Eternal Legends MMORPG.

## Project Structure

```
firebase/
├── functions/           # Cloud Functions (TypeScript)
│   ├── src/
│   │   └── index.ts    # Main functions
│   ├── package.json
│   └── tsconfig.json
├── firestore.rules     # Firestore security rules
├── storage.rules       # Storage security rules
├── firestore.indexes.json  # Firestore indexes
└── firebase.json       # Firebase CLI config
```

## Cloud Functions

The following callable functions are implemented:

### 1. `checkPlayerIdAvailability`
Checks if a Player ID is available for registration.

**Request:**
```json
{ "playerId": "string" }
```

**Response:**
```json
{
  "available": true,
  "message": "ID disponível!"
}
```

### 2. `createPlayerIdMapping`
Creates the Player ID → UID mapping after email/password account creation.

**Request:**
```json
{ "playerId": "string", "uid": "string", "email": "string" }
```

**Response:**
```json
{ "success": true }
```

### 3. `signInWithPlayerId`
Signs in using Player ID by creating a custom token.

**Request:**
```json
{ "playerId": "string", "password": "string" }
```

**Response:**
```json
{
  "customToken": "string",
  "uid": "string",
  "playerId": "string",
  "email": "string"
}
```

### 4. `updateLastLogin`
Updates the last login timestamp for a Player ID.

### 5. `reservePlayerIds` (Admin)
Reserves Player IDs (admin only).

## Firestore Collections

### `playerIdMappings`
Maps Player ID → UID for authentication.

```json
{
  "uid": "string",
  "email": "string",
  "playerId": "string",
  "createdAt": "timestamp",
  "lastUsedAt": "timestamp"
}
```

### `reservedPlayerIds`
Reserved Player IDs that cannot be registered.

```json
{
  "reservedAt": "timestamp",
  "reservedBy": "uid"
}
```

### `uidPlayerIds`
Reverse mapping: UID → Player ID.

```json
{
  "playerId": "string",
  "createdAt": "timestamp"
}
```

### `users`
User profiles.

```json
{
  "uid": "string",
  "email": "string",
  "displayName": "string",
  "playerId": "string",
  "photoURL": "string",
  "createdAt": "timestamp",
  "lastLoginAt": "timestamp",
  "level": 1,
  "experience": 0,
  "settings": {}
}
```

### `players/{uid}/` subcollections
- `inventory` - Player items
- `quests` - Active/completed quests
- `achievements` - Unlocked achievements

## Firebase Console Setup

### 1. Authentication Providers
Enable in Firebase Console > Authentication > Sign-in method:
- **Email/Password** ✅
- **Google** ✅
- **Anonymous** (optional, for guest play)

### 2. Authorized Domains
Add your domains:
- `localhost` (for development)
- Your production domain
- `eternallegends.local` (for Player ID generated emails)

### 3. Firestore Database
- Create database in **Native mode**
- Choose region (e.g., `us-central1` or `southamerica-east1` for Brazil)
- Deploy rules: `firebase deploy --only firestore:rules`
- Deploy indexes: `firebase deploy --only firestore:indexes`

### 4. Cloud Functions
```bash
cd firebase/functions
npm install
npm run build
firebase deploy --only functions
```

### 5. Storage
- Enable Storage in Firebase Console
- Deploy rules: `firebase deploy --only storage`

## Player ID Authentication Flow

Since Firebase Auth doesn't support arbitrary username login, we use this workaround:

1. **Registration with Player ID:**
   - User provides Player ID + password
   - Client calls `checkPlayerIdAvailability` Cloud Function
   - If available, client creates Firebase Auth account with generated email: `playerid@playerid.eternallegends.local`
   - Client calls `createPlayerIdMapping` Cloud Function to link Player ID → UID
   - Mapping stored in Firestore `playerIdMappings` collection

2. **Login with Player ID:**
   - User provides Player ID + password
   - Client calls `signInWithPlayerId` Cloud Function
   - Function looks up UID from `playerIdMappings`
   - Function creates custom token for that UID
   - Client signs in with custom token via `signInWithCustomToken`

3. **Generated Email Format:**
   - `{playerId}@playerid.eternallegends.local`
   - This email is never shown to the user
   - Used only internally for Firebase Auth

## Security Considerations

- All Firestore writes go through Cloud Functions (server-side validation)
- Client can only read own data and check Player ID availability
- Custom tokens include `provider: "playerId"` claim for audit trail
- Password verification for Player ID login uses generated email

## Environment Variables

For production, set in Cloud Functions config:
```bash
firebase functions:config:set app.name="Eternal Legends"
firebase functions:config:set app.version="1.0.0"
```

## Local Development

```bash
# Start emulators
firebase emulators:start

# Functions emulator runs on port 5001
# Firestore emulator on port 8080
# Auth emulator on port 9099
# Storage emulator on port 9199
# UI on port 4000
```

## Deploy Commands

```bash
# Deploy everything
firebase deploy

# Deploy only functions
firebase deploy --only functions

# Deploy only Firestore rules
firebase deploy --only firestore:rules

# Deploy only Storage rules
firebase deploy --only storage
```

## Testing Functions

```bash
# Using firebase functions:shell
firebase functions:shell

# In shell:
# checkPlayerIdAvailability({playerId: "testuser123"})
# createPlayerIdMapping({playerId: "testuser123", uid: "abc123", email: "test@example.com"})
```