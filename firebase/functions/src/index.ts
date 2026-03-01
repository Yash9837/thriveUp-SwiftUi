import * as admin from "firebase-admin";
import * as functions from "firebase-functions";

admin.initializeApp();

export const expireDisappearingMessages = functions.pubsub
  .schedule("every 60 minutes")
  .onRun(async () => {
    const db = admin.firestore();
    const now = admin.firestore.Timestamp.now();

    const chats = await db.collection("chats").get();
    for (const chat of chats.docs) {
      const messages = await chat.ref.collection("messages")
        .where("expiresAt", "<=", now)
        .limit(200)
        .get();

      if (messages.empty) continue;

      const batch = db.batch();
      messages.docs.forEach((message) => batch.delete(message.ref));
      await batch.commit();
    }

    return null;
  });
