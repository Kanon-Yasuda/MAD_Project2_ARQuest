
const { setGlobalOptions } = require("firebase-functions");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const {
  getFirestore,
  FieldValue
} = require("firebase-admin/firestore");

initializeApp();

const db = getFirestore();

setGlobalOptions({
  maxInstances: 10,
  region: "us-central1"
});

// Validate document ID
function validId(id) {
  return typeof id === "string"
    && id.trim() !== ""
    && !id.includes("/")
    && id !== "."
    && id !== ".."
    && Buffer.byteLength(id, "utf8") <= 1000;
}

// Validate location coordinates
function validLocation(latitude, longitude) {
  return Number.isFinite(latitude)
    && Number.isFinite(longitude)
    && latitude >= -90
    && latitude <= 90
    && longitude >= -180
    && longitude <= 180;
}

// Calculate distance in meters
function calculateDistance(lat1, lon1, lat2, lon2) {
  const earthRadius = 6371000;

  const toRadians = (degree) => {
    return degree * Math.PI / 180;
  };

  const dLat = toRadians(lat2 - lat1);
  const dLon = toRadians(lon2 - lon1);

  const a =
    Math.sin(dLat / 2) ** 2
    + Math.cos(toRadians(lat1))
    * Math.cos(toRadians(lat2))
    * Math.sin(dLon / 2) ** 2;

  const safeA = Math.min(1, Math.max(0, a));

  const c = 2 * Math.atan2(
    Math.sqrt(safeA),
    Math.sqrt(1 - safeA)
  );

  return earthRadius * c;
}

// Start a hunt and create initial progress
exports.startHunt = onCall(async (request) => {

  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "You must be logged in."
    );
  }

  const userId = request.auth.uid;
  const huntId = request.data?.huntId;

  if (!validId(huntId)) {
    throw new HttpsError(
      "invalid-argument",
      "A valid hunt ID is required."
    );
  }

  const progressId = `${userId}_${huntId}`;

  const huntRef = db.collection("hunts").doc(huntId);

  const progressRef = db
    .collection("progress")
    .doc(progressId);

  return await db.runTransaction(async (transaction) => {

    const huntDoc = await transaction.get(huntRef);

    if (!huntDoc.exists) {
      throw new HttpsError(
        "not-found",
        "Hunt not found."
      );
    }

    if (huntDoc.data().isPublished !== true) {
      throw new HttpsError(
        "failed-precondition",
        "This hunt is not published."
      );
    }

    const progressDoc = await transaction.get(progressRef);

    if (progressDoc.exists) {
      const progress = progressDoc.data();

      if (
        progress.userId !== userId ||
        progress.huntId !== huntId
      ) {
        throw new HttpsError(
          "permission-denied",
          "Invalid progress ownership."
        );
      }

      return {
        success: true,
        progressId: progressId,
        alreadyStarted: true
      };
    }

    transaction.set(progressRef, {
      userId: userId,
      huntId: huntId,
      completedClues: [],
      score: 0,
      completed: false,
      startedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
      completedAt: null
    });

    return {
      success: true,
      progressId: progressId,
      alreadyStarted: false
    };
  });
});

// Complete a clue and award points
exports.completeClue = onCall(async (request) => {

  // Check authentication
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "You must be logged in."
    );
  }

  const userId = request.auth.uid;

  const {
    huntId,
    clueId,
    latitude,
    longitude
  } = request.data || {};

  // Validate hunt and clue IDs
  if (!validId(huntId) || !validId(clueId)) {
    throw new HttpsError(
      "invalid-argument",
      "Valid hunt and clue IDs are required."
    );
  }

  // Validate submitted location
  if (!validLocation(latitude, longitude)) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid location coordinates."
    );
  }

  const huntRef = db
    .collection("hunts")
    .doc(huntId);

  const progressRef = db
    .collection("progress")
    .doc(`${userId}_${huntId}`);

  const cluesQuery = huntRef
    .collection("clues")
    .orderBy("order");

  return await db.runTransaction(async (transaction) => {

    // Read hunt
    const huntDoc = await transaction.get(huntRef);

    if (!huntDoc.exists) {
      throw new HttpsError(
        "not-found",
        "Hunt not found."
      );
    }

    if (huntDoc.data().isPublished !== true) {
      throw new HttpsError(
        "failed-precondition",
        "This hunt is not published."
      );
    }

    // Read progress
    const progressDoc = await transaction.get(progressRef);

    if (!progressDoc.exists) {
      throw new HttpsError(
        "failed-precondition",
        "Start the hunt first."
      );
    }

    const progress = progressDoc.data();

    // Check progress ownership
    if (
      progress.userId !== userId ||
      progress.huntId !== huntId
    ) {
      throw new HttpsError(
        "permission-denied",
        "Invalid progress ownership."
      );
    }

    const completedClues = progress.completedClues;

    // Read ordered clues
    const cluesSnapshot = await transaction.get(cluesQuery);

    const clues = cluesSnapshot.docs;

    const clueDoc = clues.find(
      (doc) => doc.id === clueId
    );

    if (!clueDoc) {
      throw new HttpsError(
        "not-found",
        "Clue not found."
      );
    }

    // Validate clue order
    for (let i = 0; i < clues.length; i++) {
      if (clues[i].data().order !== i + 1) {
        throw new HttpsError(
          "failed-precondition",
          "Invalid hunt clue order."
        );
      }
    }

    // Prevent duplicate points
    if (completedClues.includes(clueId)) {
      return {
        success: true,
        alreadyCompleted: true,
        pointsEarned: 0,
        score: progress.score,
        completed: progress.completed
      };
    }

    // Check game completion
    if (progress.completed === true) {
      throw new HttpsError(
        "failed-precondition",
        "This hunt is already completed."
      );
    }

    // Check next required clue
    const nextClue = clues[completedClues.length];

    if (!nextClue || nextClue.id !== clueId) {
      throw new HttpsError(
        "failed-precondition",
        "Complete the clues in order."
      );
    }

    const clue = clueDoc.data();

    // Validate stored clue location
    if (
      !validLocation(clue.latitude, clue.longitude) ||
      !Number.isFinite(clue.radiusMeters) ||
      clue.radiusMeters <= 0
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid clue location."
      );
    }

    // Calculate distance from submitted location
    const distance = calculateDistance(
      latitude,
      longitude,
      clue.latitude,
      clue.longitude
    );

    // Check discovery radius
    if (distance > clue.radiusMeters) {
      throw new HttpsError(
        "failed-precondition",
        "You are too far from the clue."
      );
    }

    // Read points from Firestore, not the client
    const points = clue.points;

    if (
      !Number.isSafeInteger(points) ||
      points <= 0
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid clue points."
      );
    }

    const newScore = progress.score + points;

    if (!Number.isSafeInteger(newScore)) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid total score."
      );
    }

    const newCompletedClues = [
      ...completedClues,
      clueId
    ];

    const isCompleted =
      newCompletedClues.length === clues.length;

    // Update progress and score together
    transaction.update(progressRef, {
      completedClues: newCompletedClues,
      score: newScore,
      completed: isCompleted,
      updatedAt: FieldValue.serverTimestamp(),
      completedAt: isCompleted
        ? FieldValue.serverTimestamp()
        : null
    });

    return {
      success: true,
      alreadyCompleted: false,
      pointsEarned: points,
      score: newScore,
      completed: isCompleted
    };
  });
});
