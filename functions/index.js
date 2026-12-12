
const { setGlobalOptions } = require("firebase-functions");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { onDocumentWritten } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const {
  getFirestore,
  FieldValue
} = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

const db = getFirestore();


setGlobalOptions({
  maxInstances: 10,
  region: "us-central1"
});

// Game settings
const MAX_CLUES = 10;
const MAX_CLUE_POINTS = 100;
const MAX_HUNT_POINTS = 1000;
// Validate public leaderboard display name
function safeLeaderboardName(username) {
  if (
    typeof username !== "string" ||
    username.trim() === "" ||
    username.includes("@")
  ) {
    return "ARQuest Player";
  }

  return username.trim().slice(0, 30);
}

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

// Validate all clues in a hunt
function validateHuntClues(hunt, clues) {

  if (clues.length === 0) {
    throw new HttpsError(
      "failed-precondition",
      "At least one clue is required."
    );
  }

  if (clues.length > MAX_CLUES) {
    throw new HttpsError(
      "failed-precondition",
      "A hunt can have a maximum of 10 clues."
    );
  }

  const boundary = hunt.boundary;

  if (
    !boundary ||
    !validLocation(
      boundary.latitude,
      boundary.longitude
    ) ||
    !Number.isFinite(boundary.radiusMeters) ||
    boundary.radiusMeters <= 0
  ) {
    throw new HttpsError(
      "failed-precondition",
      "Invalid hunt boundary."
    );
  }

  let totalPoints = 0;

  for (let i = 0; i < clues.length; i++) {

    const clue = clues[i].data();

    if (clue.order !== i + 1) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid clue order."
      );
    }

    if (
      typeof clue.hint !== "string" ||
      clue.hint.trim() === ""
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid clue hint."
      );
    }

    if (
      !Number.isInteger(clue.points) ||
      clue.points < 1 ||
      clue.points > MAX_CLUE_POINTS
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Clue points must be between 1 and 100."
      );
    }

    if (
      !validLocation(
        clue.latitude,
        clue.longitude
      ) ||
      !Number.isFinite(clue.radiusMeters) ||
      clue.radiusMeters <= 0
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid clue location."
      );
    }

    const distance = calculateDistance(
      boundary.latitude,
      boundary.longitude,
      clue.latitude,
      clue.longitude
    );

    if (
      distance + clue.radiusMeters >
      boundary.radiusMeters
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Clue is outside the hunt boundary."
      );
    }

    totalPoints += clue.points;
  }

  if (totalPoints > MAX_HUNT_POINTS) {
    throw new HttpsError(
      "failed-precondition",
      "Maximum hunt score is 1000 points."
    );
  }

  return totalPoints;
}

// Read and sort all hunt clues
async function readHuntClues(transaction, huntRef) {

  const snapshot = await transaction.get(
    huntRef.collection("clues").limit(MAX_CLUES + 1)
  );

  return snapshot.docs.sort(
    (a, b) => a.data().order - b.data().order
  );
}

// Publish a hunt
exports.publishHunt = onCall(async (request) => {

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

  const huntRef = db.collection("hunts").doc(huntId);

  return await db.runTransaction(async (transaction) => {

    const huntDoc = await transaction.get(huntRef);

    if (!huntDoc.exists) {
      throw new HttpsError(
        "not-found",
        "Hunt not found."
      );
    }

    const hunt = huntDoc.data();

    if (hunt.ownerId !== userId) {
      throw new HttpsError(
        "permission-denied",
        "Only the owner can publish this hunt."
      );
    }

    const clues = await readHuntClues(
      transaction,
      huntRef
    );

    const totalPoints = validateHuntClues(
      hunt,
      clues
    );

    if (hunt.isPublished === true) {
      return {
        success: true,
        alreadyPublished: true,
        clueCount: clues.length,
        totalPoints: totalPoints
      };
    }

    transaction.update(huntRef, {
      isPublished: true
    });

    return {
      success: true,
      alreadyPublished: false,
      clueCount: clues.length,
      totalPoints: totalPoints
    };
  });
});

// Start a hunt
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

  const huntRef = db
    .collection("hunts")
    .doc(huntId);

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

    const hunt = huntDoc.data();

    if (hunt.isPublished !== true) {
      throw new HttpsError(
        "failed-precondition",
        "This hunt is not published."
      );
    }

    // Revalidate published hunts
    const clues = await readHuntClues(
      transaction,
      huntRef
    );

    validateHuntClues(hunt, clues);

    const progressDoc = await transaction.get(
      progressRef
    );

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

// Complete a clue and update scores
exports.completeClue = onCall(async (request) => {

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

  if (!validId(huntId) || !validId(clueId)) {
    throw new HttpsError(
      "invalid-argument",
      "Valid hunt and clue IDs are required."
    );
  }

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

  const userRef = db
    .collection("users")
    .doc(userId);

  const leaderboardRef = db
    .collection("leaderboard")
    .doc(userId);

  return await db.runTransaction(async (transaction) => {

    // Read hunt
    const huntDoc = await transaction.get(huntRef);

    if (!huntDoc.exists) {
      throw new HttpsError(
        "not-found",
        "Hunt not found."
      );
    }

    const hunt = huntDoc.data();

    if (hunt.isPublished !== true) {
      throw new HttpsError(
        "failed-precondition",
        "This hunt is not published."
      );
    }

    // Read progress
    const progressDoc = await transaction.get(
      progressRef
    );

    if (!progressDoc.exists) {
      throw new HttpsError(
        "failed-precondition",
        "Start the hunt first."
      );
    }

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

    // Read and validate all clues
    const clues = await readHuntClues(
      transaction,
      huntRef
    );

    const maximumScore = validateHuntClues(
      hunt,
      clues
    );

    const clueDoc = clues.find(
      (doc) => doc.id === clueId
    );

    if (!clueDoc) {
      throw new HttpsError(
        "not-found",
        "Clue not found."
      );
    }

    const completedClues = progress.completedClues;

    // Validate stored progress
    if (
      !Array.isArray(completedClues) ||
      completedClues.length > clues.length ||
      !Number.isSafeInteger(progress.score) ||
      progress.score < 0 ||
      progress.score > maximumScore
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid progress data."
      );
    }

    // Check previously completed clues
    let expectedScore = 0;

    for (let i = 0; i < completedClues.length; i++) {

      if (completedClues[i] !== clues[i].id) {
        throw new HttpsError(
          "failed-precondition",
          "Invalid completed clue order."
        );
      }

      expectedScore += clues[i].data().points;
    }

    if (expectedScore !== progress.score) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid stored score."
      );
    }

    // Prevent duplicate points
    if (completedClues.includes(clueId)) {
      return {
        success: true,
        alreadyCompleted: true,
        pointsEarned: 0,
        rankingPointsEarned: 0,
        score: progress.score,
        completed: progress.completed
      };
    }

    if (progress.completed === true) {
      throw new HttpsError(
        "failed-precondition",
        "This hunt is already completed."
      );
    }

    // Check clue order
    const nextClue = clues[completedClues.length];

    if (!nextClue || nextClue.id !== clueId) {
      throw new HttpsError(
        "failed-precondition",
        "Complete the clues in order."
      );
    }

    const clue = clueDoc.data();

    // Check distance
    const distance = calculateDistance(
      latitude,
      longitude,
      clue.latitude,
      clue.longitude
    );

    if (distance > clue.radiusMeters) {
      throw new HttpsError(
        "failed-precondition",
        "You are too far from the clue."
      );
    }

    const points = clue.points;
    const newScore = progress.score + points;

    if (
      !Number.isSafeInteger(newScore) ||
      newScore > maximumScore
    ) {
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

    // Own hunts do not award ranking points
    const eligibleForRanking =
      hunt.ownerId !== userId;

    const rankingPoints = eligibleForRanking
      ? points
      : 0;

    // Read user profile before any writes
    const userDoc = await transaction.get(userRef);

    const profile = userDoc.exists
      ? userDoc.data()
      : null;

    // A profile is required for ranking points
    if (eligibleForRanking && !profile) {
      throw new HttpsError(
        "failed-precondition",
        "Create your user profile first."
      );
    }

    let newTotalPoints = 0;
    let newCompletedHunts = 0;
    let showOnLeaderboard = false;

    if (profile) {

      const currentPoints = profile.totalPoints ?? 0;
      const currentHunts = profile.completedHunts ?? 0;

      if (
        !Number.isSafeInteger(currentPoints) ||
        currentPoints < 0 ||
        !Number.isSafeInteger(currentHunts) ||
        currentHunts < 0
      ) {
        throw new HttpsError(
          "failed-precondition",
          "Invalid user score data."
        );
      }

      newTotalPoints = currentPoints + rankingPoints;

      newCompletedHunts = currentHunts +
        (eligibleForRanking && isCompleted ? 1 : 0);

      if (
        !Number.isSafeInteger(newTotalPoints) ||
        !Number.isSafeInteger(newCompletedHunts)
      ) {
        throw new HttpsError(
          "failed-precondition",
          "Invalid total points."
        );
      }

      // Only show users who opted in
      showOnLeaderboard =
        profile.preferences?.showOnLeaderboard === true;
    }

    // Update individual hunt progress
    transaction.update(progressRef, {
      completedClues: newCompletedClues,
      score: newScore,
      completed: isCompleted,
      updatedAt: FieldValue.serverTimestamp(),
      completedAt: isCompleted
        ? FieldValue.serverTimestamp()
        : null
    });

    // Update private user statistics
    if (profile && eligibleForRanking) {

      transaction.update(userRef, {
        totalPoints: newTotalPoints,
        completedHunts: newCompletedHunts
      });
    }

    // Update public leaderboard
    if (profile && showOnLeaderboard) {

      transaction.set(leaderboardRef, {
        userId: userId,
        username: safeLeaderboardName(profile.username),
        totalPoints: newTotalPoints,
        completedHunts: newCompletedHunts,
        updatedAt: FieldValue.serverTimestamp()
      });

    } else {

      // Remove public entry when sharing is disabled
      transaction.delete(leaderboardRef);
    }

    return {
      success: true,
      alreadyCompleted: false,
      pointsEarned: points,
      rankingPointsEarned: rankingPoints,
      score: newScore,
      totalPoints: newTotalPoints,
      completed: isCompleted
    };
  });
});

// Synchronize user profile with the leaderboard
exports.syncLeaderboardProfile = onDocumentWritten(
  "users/{userId}",
  async (event) => {

    const userId = event.params.userId;

    const userRef = db
      .collection("users")
      .doc(userId);

    const leaderboardRef = db
      .collection("leaderboard")
      .doc(userId);

    await db.runTransaction(async (transaction) => {

      // Read the latest user profile
      const userDoc = await transaction.get(userRef);

      // Remove leaderboard entry if user was deleted
      if (!userDoc.exists) {
        transaction.delete(leaderboardRef);
        return;
      }

      const profile = userDoc.data();

      // Check privacy preference
      const showOnLeaderboard =
        profile.preferences?.showOnLeaderboard === true;

      // Remove private users from the leaderboard
      if (!showOnLeaderboard) {
        transaction.delete(leaderboardRef);
        return;
      }

      const totalPoints = profile.totalPoints ?? 0;
      const completedHunts = profile.completedHunts ?? 0;

      // Validate user statistics
      if (
        !Number.isSafeInteger(totalPoints) ||
        totalPoints < 0 ||
        !Number.isSafeInteger(completedHunts) ||
        completedHunts < 0
      ) {
        transaction.delete(leaderboardRef);
        return;
      }

      // Use a safe display name
const username = safeLeaderboardName(profile.username);

      // Synchronize leaderboard data
      transaction.set(leaderboardRef, {
        userId: userId,
        username: username,
        totalPoints: totalPoints,
        completedHunts: completedHunts,
        updatedAt: FieldValue.serverTimestamp()
      });
    });

    console.log(
      "Leaderboard profile synchronized:",
      userId
    );
  }
);


// Create a notification when a hunt is completed
exports.onHuntCompleted = onDocumentWritten(
  "progress/{progressId}",
  async (event) => {

    const before = event.data?.before;
    const after = event.data?.after;

    // Ignore document deletion
    if (!after || !after.exists) {
      return;
    }

    const previous = before?.exists
      ? before.data()
      : null;

    const current = after.data();

    // Run only when a hunt becomes completed
    if (
      current.completed !== true ||
      previous?.completed === true
    ) {
      return;
    }

    const progressId = event.params.progressId;
    const userId = current.userId;
    const huntId = current.huntId;
    const score = current.score;

    // Validate progress data
    if (
      !validId(userId) ||
      !validId(huntId) ||
      !Number.isSafeInteger(score) ||
      score < 0 ||
      score > MAX_HUNT_POINTS
    ) {
      console.error("Invalid completed hunt data");
      return;
    }

    const huntRef = db
      .collection("hunts")
      .doc(huntId);

    // Use a fixed ID to prevent duplicate notifications
    const notificationRef = db
      .collection("notifications")
      .doc(progressId);

    const created = await db.runTransaction(
      async (transaction) => {

        const notificationDoc =
          await transaction.get(notificationRef);

        // Ignore duplicate trigger executions
        if (notificationDoc.exists) {
          return false;
        }

        const huntDoc =
          await transaction.get(huntRef);

        const huntTitle = huntDoc.exists
          ? huntDoc.data().title
          : "Treasure Hunt";

        transaction.set(notificationRef, {
          notificationId: progressId,
          userId: userId,
          huntId: huntId,
          type: "hunt_completed",
          title: "Hunt Completed!",
          body: `You completed ${huntTitle} and earned ${score} game points!`,
          score: score,
          isRead: false,
          createdAt: FieldValue.serverTimestamp()
        });

        return true;
      }
    );

    if (created) {
      console.log(
        "Hunt completion notification created:",
        progressId
      );
    } else {
      console.log(
        "Duplicate notification skipped:",
        progressId
      );
    }
  }
);


exports.registerDevice = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please sign in first."
    );
  }

  const userId = request.auth.uid;
  const installationId = request.data?.installationId;
  const platform = request.data?.platform;

  if (
    !validId(installationId) ||
    installationId.length > 128
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid installation ID."
    );
  }

  if (!["android", "ios"].includes(platform)) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid device platform."
    );
  }

  const deviceRef = db
    .collection("devices")
    .doc(installationId);

  return await db.runTransaction(async (transaction) => {
    const deviceDoc = await transaction.get(deviceRef);

    if (deviceDoc.exists) {
      const device = deviceDoc.data();

      if (device.userId !== userId) {
        throw new HttpsError(
          "permission-denied",
          "Device belongs to another account."
        );
      }

      transaction.update(deviceRef, {
        platform: platform,
        enabled: true,
        updatedAt: FieldValue.serverTimestamp(),
      });

      return {
        success: true,
        alreadyRegistered: true,
      };
    }

    transaction.set(deviceRef, {
      installationId: installationId,
      userId: userId,
      platform: platform,
      enabled: true,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });

    return {
      success: true,
      alreadyRegistered: false,
    };
  });
});


exports.sendHuntNotification = onDocumentWritten(
  "notifications/{notificationId}",
  async (event) => {
    const before = event.data?.before;
    const after = event.data?.after;

    // Only process newly created notifications.
    if (!after || !after.exists || before?.exists) {
      return;
    }

    const notification = after.data();

    if (notification.type !== "hunt_completed") {
      return;
    }

    const userId = notification.userId;

    if (!validId(userId)) {
      return;
    }

    // Find enabled devices belonging to the user.
    const devices = await db
      .collection("devices")
      .where("userId", "==", userId)
      .get();

    const enabledDevices = devices.docs.filter(
      (doc) => doc.data().enabled === true
    );

    if (enabledDevices.length === 0) {
      console.log("No enabled devices found.");
      return;
    }

    // Prevent real FCM requests during emulator tests.
    if (process.env.FUNCTIONS_EMULATOR === "true") {
      console.log(
        "FCM emulator test: eligible devices:",
        enabledDevices.length
      );

      return;
    }

    for (const deviceDoc of enabledDevices) {
      const device = deviceDoc.data();

      try {
        await getMessaging().send({
          fid: device.installationId,
          notification: {
            title: "ARQuest",
            body: "You have a new notification!",
          },
          data: {
            type: "hunt_completed",
          },
        });

        console.log("Push notification sent.");
      } catch (error) {
        console.error(
          "Push notification failed:",
          error.code || "unknown"
        );
      }
    }
  }
);
