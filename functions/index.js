const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

const db = admin.firestore();
const messaging = admin.messaging();

// ============================================================
// 1. NEW BLOOD REQUEST → Push notification to all users
// ============================================================
// ============================================================
// 1. NEW BLOOD REQUEST (Only if Open/Emergency)
// ============================================================
exports.onNewBloodRequest = functions.firestore
    .document("blood_requests/{requestId}")
    .onCreate(async (snapshot, context) => {
        const request = snapshot.data();
        // If pending, notify ADMINS only.
        if (request.status === 'pending') {
            console.log("New pending request - Notifying Admins");
            const adminsSnapshot = await db
                .collection("users")
                .where("role", "==", "admin")
                .where("fcmToken", "!=", null)
                .get();

            if (adminsSnapshot.empty) {
                console.log("No admins found to notify");
                return;
            }

            const adminTokens = [];
            adminsSnapshot.forEach((doc) => {
                // Exclude the creator if they are an admin
                if (doc.id === request.createdBy) return;

                const token = doc.data().fcmToken;
                if (token) adminTokens.push(token);
            });

            if (adminTokens.length > 0) {
                await messaging.sendEachForMulticast({
                    tokens: adminTokens,
                    notification: {
                        title: "New Request Pending Approval",
                        body: `${patientName} needs ${bloodGroup} blood. Review now.`,
                    },
                    data: {
                        type: "admin_request_review",
                        requestId: requestId,
                    }
                });
                console.log(`Notified ${adminTokens.length} admins.`);
            }
            return;
        }

        const requestId = context.params.requestId;

        const isEmergency = request.isEmergency === true;
        const bloodGroup = request.bloodGroup || "Unknown";
        const patientName = request.patientName || "Someone";
        const hospital = request.hospital || "";
        const city = request.city || "";
        const unitsNeeded = request.unitsNeeded || 1;

        const title = isEmergency
            ? `🚨 EMERGENCY: ${bloodGroup} Blood Needed!`
            : `🩸 New Request: ${bloodGroup} Blood Needed`;

        const body = `${patientName} needs ${unitsNeeded} unit(s) of ${bloodGroup}${hospital ? ` at ${hospital}` : ""
            }${city ? `, ${city}` : ""}`;

        // Send multicast to all users EXCEPT requester
        await _sendMulticastNotification(
            title,
            body,
            request.createdBy,
            {
                type: "blood_request",
                requestId: requestId,
                bloodGroup: bloodGroup,
                isEmergency: String(isEmergency),
            },
            isEmergency
        );
    });

// ============================================================
// 1b. BLOOD REQUEST UPDATE (Pending -> Open)
// ============================================================
exports.onBloodRequestUpdate = functions.firestore
    .document("blood_requests/{requestId}")
    .onUpdate(async (change, context) => {
        const before = change.before.data();
        const after = change.after.data();

        // Check if status changed from 'pending' to 'open'
        if (before.status === 'pending' && after.status === 'open') {
            const request = after;
            const requestId = context.params.requestId;

            const isEmergency = request.isEmergency === true;
            const bloodGroup = request.bloodGroup || "Unknown";
            const patientName = request.patientName || "Someone";
            const hospital = request.hospital || "";
            const city = request.city || "";
            const unitsNeeded = request.unitsNeeded || 1;

            const title = isEmergency
                ? `🚨 EMERGENCY: ${bloodGroup} Blood Needed!`
                : `🩸 New Request: ${bloodGroup} Blood Needed`;

            const body = `${patientName} needs ${unitsNeeded} unit(s) of ${bloodGroup}${hospital ? ` at ${hospital}` : ""
                }${city ? `, ${city}` : ""}`;

            // Send multicast to all users EXCEPT requester
            await _sendMulticastNotification(
                title,
                body,
                request.createdBy,
                {
                    type: "blood_request",
                    requestId: requestId,
                    bloodGroup: bloodGroup,
                    isEmergency: String(isEmergency),
                },
                isEmergency
            );
        }
    });


// ============================================================
// 2. DONATION APPROVED → Push to donor
// ============================================================
exports.onDonationStatusChange = functions.firestore
    .document("donation_offers/{offerId}")
    .onUpdate(async (change, context) => {
        const before = change.before.data();
        const after = change.after.data();

        // Only trigger if status changed
        if (before.status === after.status) return;

        const donorId = after.donorId;
        const bloodGroup = after.bloodGroup || "";
        const donorName = after.donorName || "";
        const offerId = context.params.offerId;

        // Get donor's FCM token
        const donorDoc = await db.collection("users").doc(donorId).get();
        if (!donorDoc.exists) return;

        const donorData = donorDoc.data();
        const token = donorData.fcmToken;
        if (!token) return;

        let title, body;

        if (after.status === "approved") {
            title = "✅ Donation Approved!";
            body = `Your ${bloodGroup} donation has been approved. Thank you, ${donorName}!`;
        } else if (after.status === "rejected") {
            title = "❌ Donation Not Approved";
            body = `Your ${bloodGroup} donation was not approved. Contact the blood bank for details.`;
        } else {
            return; // Don't notify for other status changes
        }

        try {
            await messaging.send({
                token: token,
                notification: { title, body },
                data: {
                    type: after.status === "approved" ? "donation_approved" : "donation_rejected",
                    offerId: offerId,
                },
                webpush: {
                    notification: {
                        icon: "/icons/Icon-192.png",
                    },
                },
            });
            console.log(`Push sent to donor ${donorId} (${after.status})`);
        } catch (error) {
            console.error(`Error sending to donor ${donorId}:`, error);
            if (
                error.code === "messaging/invalid-registration-token" ||
                error.code === "messaging/registration-token-not-registered"
            ) {
                _removeInvalidToken(token);
            }
        }
    });

// ============================================================
// 3. EMERGENCY REQUEST → High-priority push to ALL users
// ============================================================
exports.onEmergencyRequest = functions.firestore
    .document("blood_requests/{requestId}")
    .onCreate(async (snapshot, context) => {
        // This is redundant if onNewBloodRequest handles emergency. 
        // But maybe we want a dedicated trigger? 
        // Assuming onNewBloodRequest handles everything now.
        // Disabling to avoid double notification if isEmergency is true.
        // Or keep it if onNewBloodRequest ignores emergency? 
        // onNewBloodRequest handles emergency logic. 
        // So I will comment this out or merge logic.
        // Actually, let's just make it return.
        return;
    });

// Helper for Multicast
async function _sendMulticastNotification(title, body, excludeUserId, data, isEmergency) {
    try {
        const usersSnapshot = await db
            .collection("users")
            .where("fcmToken", "!=", null)
            .get();

        if (usersSnapshot.empty) {
            console.log("No users with FCM tokens found");
            return;
        }

        const tokens = [];
        // Ensure ID string consistency
        const cleanExcludeId = excludeUserId ? String(excludeUserId).trim() : "";

        usersSnapshot.forEach((doc) => {
            const userData = doc.data();
            const currentUserId = doc.id.trim();

            // Exclude the requester
            if (currentUserId !== cleanExcludeId && userData.fcmToken) {
                tokens.push(userData.fcmToken);
            }
        });

        if (tokens.length > 0) {
            const multicastMessage = {
                tokens: tokens,
                notification: { title, body },
                data: data,
                android: {
                    priority: isEmergency ? "high" : "normal",
                    notification: {
                        channelId: isEmergency ? "emergency_channel" : "blood_requests",
                        priority: isEmergency ? "max" : "default",
                        sound: isEmergency ? "emergency_alarm" : "default",
                    },
                },
                webpush: {
                    headers: { Urgency: isEmergency ? "high" : "normal" },
                    notification: {
                        icon: "/icons/Icon-192.png",
                        badge: "/icons/Icon-192.png",
                        requireInteraction: isEmergency,
                    },
                },
            };

            const response = await messaging.sendEachForMulticast(multicastMessage);
            console.log(
                `Multicast notification sent to ${response.successCount}/${tokens.length} users (Requester ${excludeUserId} excluded)`
            );
            // Clean up invalid tokens
            response.responses.forEach((resp, idx) => {
                if (resp.error) {
                    if (
                        resp.error.code === "messaging/invalid-registration-token" ||
                        resp.error.code === "messaging/registration-token-not-registered"
                    ) {
                        _removeInvalidToken(tokens[idx]);
                    }
                }
            });
        }
    } catch (error) {
        console.error("Error sending multicast notification:", error);
    }
}

// ============================================================
// Helper: Remove invalid FCM tokens from Firestore
// ============================================================
async function _removeInvalidToken(invalidToken) {
    try {
        const usersSnapshot = await db
            .collection("users")
            .where("fcmToken", "==", invalidToken)
            .get();

        const batch = db.batch();
        usersSnapshot.forEach((doc) => {
            batch.update(doc.ref, {
                fcmToken: admin.firestore.FieldValue.delete(),
            });
        });
        await batch.commit();
        console.log("Removed invalid FCM token");
    } catch (error) {
        console.error("Error removing invalid token:", error);
    }
}
