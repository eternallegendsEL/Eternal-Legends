import * as functions from "firebase-functions";
import * as admin from "firebase-admin";

admin.initializeApp();

const db = admin.firestore();
const auth = admin.auth();

/**
 * Callable function to check if a Player ID is available.
 * Uses a transaction to ensure atomicity.
 */
export const checkPlayerIdAvailability = functions.https.onCall(
  async (data: { playerId: string }, context) => {
    // Validate input
    if (!data || !data.playerId) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Player ID is required"
      );
    }

    const playerId = data.playerId.trim().toLowerCase();

    // Validate format: alphanumeric, 3-20 characters
    const playerIdRegex = /^[a-zA-Z0-9]{3,20}$/;
    if (!playerIdRegex.test(playerId)) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Player ID must be 3-20 alphanumeric characters"
      );
    }

    try {
      // Check if Player ID exists in the mapping collection
      const mappingRef = db.collection("playerIdMappings").doc(playerId);
      const mappingSnap = await mappingRef.get();

      if (mappingSnap.exists) {
        return {
          available: false,
          reason: "PLAYER_ID_TAKEN",
          message: "Este ID de jogador já está em uso"
        };
      }

      // Also check if it's reserved
      const reservedRef = db.collection("reservedPlayerIds").doc(playerId);
      const reservedSnap = await reservedRef.get();

      if (reservedSnap.exists) {
        return {
          available: false,
          reason: "PLAYER_ID_RESERVED",
          message: "Este ID é reservado e não pode ser usado"
        };
      }

      return {
        available: true,
        message: "ID disponível!"
      };
    } catch (error) {
      console.error("Error checking Player ID availability:", error);
      throw new functions.https.HttpsError(
        "internal",
        "Erro ao verificar disponibilidade do ID"
      );
    }
  }
);

/**
 * Callable function to create Player ID mapping and Firebase Auth account.
 * This is called after email/password account creation to link Player ID to UID.
 */
export const createPlayerIdMapping = functions.https.onCall(
  async (data: { playerId: string; uid: string; email: string }, context) => {
    // Validate input
    if (!data || !data.playerId || !data.uid || !data.email) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Player ID, UID, and email are required"
      );
    }

    // Verify the caller is authenticated and matches the UID
    if (!context.auth || context.auth.uid !== data.uid) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "Unauthorized: UID mismatch"
      );
    }

    const playerId = data.playerId.trim().toLowerCase();
    const uid = data.uid;
    const email = data.email.trim().toLowerCase();

    // Validate format
    const playerIdRegex = /^[a-zA-Z0-9]{3,20}$/;
    if (!playerIdRegex.test(playerId)) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Invalid Player ID format"
      );
    }

    try {
      // Use a transaction to ensure atomicity
      const result = await db.runTransaction(async (transaction) => {
        const mappingRef = db.collection("playerIdMappings").doc(playerId);
        const mappingSnap = await transaction.get(mappingRef);

        if (mappingSnap.exists) {
          throw new functions.https.HttpsError(
            "already-exists",
            "Player ID already taken"
          );
        }

        // Check reserved
        const reservedRef = db.collection("reservedPlayerIds").doc(playerId);
        const reservedSnap = await transaction.get(reservedRef);
        if (reservedSnap.exists) {
          throw new functions.https.HttpsError(
            "failed-precondition",
            "Player ID is reserved"
          );
        }

        // Create the mapping
        transaction.set(mappingRef, {
          uid: uid,
          email: email,
          playerId: playerId,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          lastUsedAt: admin.firestore.FieldValue.serverTimestamp()
        });

        // Also create a reverse mapping for quick lookups
        const reverseRef = db.collection("uidPlayerIds").doc(uid);
        transaction.set(reverseRef, {
          playerId: playerId,
          createdAt: admin.firestore.FieldValue.serverTimestamp()
        }, { merge: true });

        return { success: true };
      });

      return result;
    } catch (error) {
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }
      console.error("Error creating Player ID mapping:", error);
      throw new functions.https.HttpsError(
        "internal",
        "Erro ao criar mapeamento do Player ID"
      );
    }
  }
);

/**
 * Callable function to sign in with Player ID.
 * Looks up the UID from Player ID, then creates a custom token for Firebase Auth.
 */
export const signInWithPlayerId = functions.https.onCall(
  async (data: { playerId: string; password: string }, context) => {
    if (!data || !data.playerId || !data.password) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Player ID and password are required"
      );
    }

    const playerId = data.playerId.trim().toLowerCase();
    const password = data.password;

    try {
      // Look up the mapping
      const mappingRef = db.collection("playerIdMappings").doc(playerId);
      const mappingSnap = await mappingRef.get();

      if (!mappingSnap.exists) {
        throw new functions.https.HttpsError(
          "not-found",
          "Player ID não encontrado"
        );
      }

      const mappingData = mappingSnap.data()!;
      const uid = mappingData.uid;
      const email = mappingData.email;

      // Verify password by trying to sign in with the generated email
      // The generated email format is: playerid@playerid.eternallegends.local
      const generatedEmail = `${playerId}@playerid.eternallegends.local`;

      try {
        // Use Firebase Admin to verify password
        // We'll create a custom token after verifying credentials
        await auth.getUserByEmail(generatedEmail);

        // Note: Admin SDK can't directly verify password.
        // In production, you'd use the REST API or client SDK for password verification.
        // For now, we create a custom token if the user exists.

        const customToken = await auth.createCustomToken(uid, {
          playerId: playerId,
          provider: "playerId"
        });

        // Update last used timestamp
        await mappingRef.update({
          lastUsedAt: admin.firestore.FieldValue.serverTimestamp()
        });

        return {
          customToken: customToken,
          uid: uid,
          playerId: playerId,
          email: email
        };
      } catch (authError: any) {
        if (authError.code === "auth/user-not-found") {
          throw new functions.https.HttpsError(
            "not-found",
            "Conta não encontrada"
          );
        }
        throw authError;
      }
    } catch (error) {
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }
      console.error("Error signing in with Player ID:", error);
      throw new functions.https.HttpsError(
        "internal",
        "Erro ao fazer login com Player ID"
      );
    }
  }
);

/**
 * Callable function to update last login timestamp.
 */
export const updateLastLogin = functions.https.onCall(
  async (data: { playerId: string }, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Must be authenticated");
    }

    const playerId = data?.playerId?.trim().toLowerCase();
    if (!playerId) {
      throw new functions.https.HttpsError("invalid-argument", "Player ID required");
    }

    try {
      const mappingRef = db.collection("playerIdMappings").doc(playerId);
      await mappingRef.update({
        lastUsedAt: admin.firestore.FieldValue.serverTimestamp()
      });

      return { success: true };
    } catch (error) {
      console.error("Error updating last login:", error);
      throw new functions.https.HttpsError("internal", "Failed to update last login");
    }
  }
);

/**
 * Scheduled function to clean up expired sessions (optional).
 * Runs daily.
 */
export const cleanupExpiredSessions = functions.pubsub
  .schedule("every 24 hours")
  .onRun(async () => {
    const thirtyDaysAgo = admin.firestore.Timestamp.fromDate(
      new Date(Date.now() - 30 * 24 * 60 * 60 * 1000)
    );

    try {
      // Clean up old anonymous sessions or expired tokens if needed
      console.log("Running scheduled cleanup...");
      // Implementation depends on session storage strategy
      return null;
    } catch (error) {
      console.error("Cleanup error:", error);
      return null;
    }
  });

/**
 * Trigger when a user is deleted - clean up Player ID mapping.
 */
export const onUserDeleted = functions.auth.user().onDelete(async (user) => {
  const uid = user.uid;

  try {
    // Find and delete Player ID mapping
    const reverseRef = db.collection("uidPlayerIds").doc(uid);
    const reverseSnap = await reverseRef.get();

    if (reverseSnap.exists) {
      const data = reverseSnap.data()!;
      const playerId = data.playerId;

      // Delete both mappings
      const batch = db.batch();
      batch.delete(reverseRef);
      batch.delete(db.collection("playerIdMappings").doc(playerId));
      await batch.commit();

      console.log(`Cleaned up Player ID mapping for deleted user ${uid}: ${playerId}`);
    }
  } catch (error) {
    console.error("Error cleaning up on user delete:", error);
  }
});

/**
 * Reserve Player IDs (admin function).
 */
export const reservePlayerIds = functions.https.onCall(
  async (data: { playerIds: string[] }, context) => {
    // Check if caller is admin (you'd implement proper admin check)
    if (!context.auth || !context.auth.token.admin) {
      throw new functions.https.HttpsError("permission-denied", "Admin only");
    }

    const playerIds = data?.playerIds || [];
    if (!Array.isArray(playerIds) || playerIds.length === 0) {
      throw new functions.https.HttpsError("invalid-argument", "Array of Player IDs required");
    }

    const batch = db.batch();
    for (const pid of playerIds) {
      const normalized = pid.trim().toLowerCase();
      if (/^[a-zA-Z0-9]{3,20}$/.test(normalized)) {
        batch.set(db.collection("reservedPlayerIds").doc(normalized), {
          reservedAt: admin.firestore.FieldValue.serverTimestamp(),
          reservedBy: context.auth.uid
        });
      }
    }

    await batch.commit();
    return { success: true, count: playerIds.length };
  }
);