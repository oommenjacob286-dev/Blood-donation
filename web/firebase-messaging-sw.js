// Give the service worker access to Firebase Messaging.
importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js');

// Initialize the Firebase app in the service worker.
firebase.initializeApp({
    apiKey: "AIzaSyDelZR1_m0dF0X95hsqNAf-c-JXq2rFxB4",
    authDomain: "blood-donation-dc604.firebaseapp.com",
    projectId: "blood-donation-dc604",
    storageBucket: "blood-donation-dc604.firebasestorage.app",
    messagingSenderId: "804992146114",
    appId: "1:804992146114:web:00487f6d81a221b0e0795b",
});

const messaging = firebase.messaging();

// Handle background messages
messaging.onBackgroundMessage(function (payload) {
    console.log('[firebase-messaging-sw.js] Background message:', payload);

    const notificationTitle = payload.notification?.title || 'Blood Donation Alert';
    const notificationOptions = {
        body: payload.notification?.body || '',
        icon: '/icons/Icon-192.png',
        badge: '/icons/Icon-192.png',
    };

    return self.registration.showNotification(notificationTitle, notificationOptions);
});
