const admin = require('firebase-admin');
var serviceAccount = require('./serviceAccountKey.json');

if (admin.apps.length === 0) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount)
  });
}

const db = admin.firestore();

async function check() {
  const snapshot = await db.collection('notifications').get();
  console.log('Total notifications:', snapshot.size);
  snapshot.forEach(doc => {
    console.log(doc.id, doc.data());
  });
}

check();
