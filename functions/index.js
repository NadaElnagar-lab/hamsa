/**
 * Hamsa - Cloud Functions (2nd gen).
 *  - onMessageCreated       : FCM push to every other chat member
 *  - onCallCreated          : FCM push "incoming call"
 *  - onFriendRequestCreated : FCM push to the receiver
 *  - onCommentCreated/Deleted: keeps posts.commentsCount in sync + notifies the post author
 *
 * Every push goes through sendToUsers(), which silently skips recipients
 * who blocked the sender (users/{recipient}/blocked/{sender}).
 *  - cleanupOldCalls        : scheduled daily clean-up of ended call documents
 */
const { onDocumentCreated, onDocumentDeleted } = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue, Timestamp } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();
const db = getFirestore();

const DEAD_TOKEN_CODES = [
  "messaging/registration-token-not-registered",
  "messaging/invalid-registration-token",
];

/** Sends a notification to all devices of [uids] and removes dead tokens. */
async function sendToUsers(uids, { title, body }, data = {}, fromUid = null) {
  if (fromUid) {
    const blockedChecks = await Promise.all(
      uids.map((u) => db.doc(`users/${u}/blocked/${fromUid}`).get())
    );
    uids = uids.filter((_, i) => !blockedChecks[i].exists); // recipient blocked sender
  }
  if (!uids.length) return;
  const snaps = await Promise.all(uids.map((u) => db.doc(`users/${u}`).get()));
  const owners = []; // { uid, token }
  snaps.forEach((s, i) => {
    (s.data()?.fcmTokens || []).forEach((token) => owners.push({ uid: uids[i], token }));
  });
  if (!owners.length) return;

  const res = await getMessaging().sendEachForMulticast({
    tokens: owners.map((o) => o.token),
    notification: { title, body },
    data: Object.fromEntries(Object.entries(data).map(([k, v]) => [k, String(v)])),
    android: { priority: "high" },
    apns: { payload: { aps: { sound: "default" } } },
  });

  const cleanups = [];
  res.responses.forEach((r, i) => {
    if (!r.success && DEAD_TOKEN_CODES.includes(r.error?.code)) {
      cleanups.push(
        db.doc(`users/${owners[i].uid}`).update({
          fcmTokens: FieldValue.arrayRemove(owners[i].token),
        })
      );
    }
  });
  await Promise.all(cleanups);
}

exports.onMessageCreated = onDocumentCreated(
  "chats/{chatId}/messages/{messageId}",
  async (event) => {
    const msg = event.data?.data();
    if (!msg) return;
    const chatSnap = await db.doc(`chats/${event.params.chatId}`).get();
    const chat = chatSnap.data();
    if (!chat) return;

    const recipients = (chat.members || []).filter((m) => m !== msg.senderId);
    const preview =
      msg.type === "image" ? "📷 Photo" : msg.type === "sticker" ? "🎭 Sticker" : msg.text;
    const title = chat.isGroup ? chat.name : msg.senderName;
    const body = chat.isGroup ? `${msg.senderName}: ${preview}` : preview;

    await sendToUsers(recipients, { title, body: body.slice(0, 140) }, {
      type: "message",
      chatId: event.params.chatId,
    }, msg.senderId);
  }
);

exports.onCallCreated = onDocumentCreated("calls/{callId}", async (event) => {
  const call = event.data?.data();
  if (!call) return;
  await sendToUsers(
    call.ringingFor || [],
    {
      title: call.callerName,
      body: call.isVideo ? "Incoming video call 📹" : "Incoming voice call 📞",
    },
    { type: "call", callId: event.params.callId, chatId: call.chatId },
    call.callerId
  );
});

exports.onFriendRequestCreated = onDocumentCreated(
  "friend_requests/{rid}",
  async (event) => {
    const r = event.data?.data();
    if (!r) return;
    await sendToUsers([r.to], { title: "New friend request", body: `${r.fromName} wants to connect` }, {
      type: "friend_request",
    }, r.from);
  }
);

exports.onCommentCreated = onDocumentCreated("posts/{postId}/comments/{commentId}", async (event) => {
  const c = event.data?.data();
  if (!c) return;
  const postRef = db.doc(`posts/${event.params.postId}`);
  const post = (await postRef.get()).data();
  if (!post) return;
  await postRef.update({ commentsCount: FieldValue.increment(1) });
  if (post.authorId !== c.authorId) {
    await sendToUsers(
      [post.authorId],
      { title: c.authorName, body: `commented: ${String(c.text).slice(0, 100)}` },
      { type: "comment", postId: event.params.postId },
      c.authorId
    );
  }
});

exports.onCommentDeleted = onDocumentDeleted("posts/{postId}/comments/{commentId}", async (event) => {
  const postRef = db.doc(`posts/${event.params.postId}`);
  if (!(await postRef.get()).exists) return; // whole post was deleted
  await postRef.update({ commentsCount: FieldValue.increment(-1) });
});

exports.cleanupOldCalls = onSchedule("every 24 hours", async () => {
  const cutoff = Timestamp.fromMillis(Date.now() - 24 * 60 * 60 * 1000);
  const old = await db.collection("calls").where("createdAt", "<", cutoff).limit(400).get();
  const batch = db.batch();
  old.docs.forEach((d) => batch.delete(d.ref));
  await batch.commit();
});
