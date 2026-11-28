const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();

/**
 * Sends an FCM push notification to the partner whenever a courier note
 * is added under rooms/{roomCode}/notes/{noteId}.
 */
exports.sendCourierNotePush = onDocumentCreated(
  "rooms/{roomCode}/notes/{noteId}",
  async (event) => {
    const data = event.data?.data();
    if (!data) return;

    const tokens = Array.isArray(data.recipientTokens)
      ? data.recipientTokens.filter((t) => typeof t === "string" && t.length > 0)
      : [];
    if (tokens.length === 0) return;

    const senderName = data.senderName || "Партнёр";
    const text = data.text || "Погладь нашего телёнка!";
    const roomCode = String(data.roomCode || event.params.roomCode || "");
    const noteId = String(data.id || event.params.noteId || "");

    const response = await admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title: `💌 Записка от ${senderName}`,
        body: text,
      },
      data: {
        type: "courier_note",
        roomCode,
        noteId,
        senderName,
        text,
      },
      android: {
        priority: "high",
        notification: {
          channelId: "barashik_notes",
          sound: "default",
        },
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
          },
        },
      },
    });

    if (response.failureCount > 0) {
      console.warn(
        `FCM partial failures for room ${roomCode}:`,
        response.responses.filter((r) => !r.success).map((r) => r.error?.message)
      );
    }
  }
);
