importScripts(
  "https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js"
);
importScripts(
  "https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js"
);

firebase.initializeApp({
  apiKey: "AIzaSyDD3oobuEr7f3kIWdb1sSUXhsqIWqhRE6M",
  appId: "1:98683283665:web:3e119203c4d2e5d323bdf0",
  messagingSenderId: "98683283665",
  projectId: "barbershop-7b59b",
  authDomain: "barbershop-7b59b.firebaseapp.com",
  storageBucket: "barbershop-7b59b.firebasestorage.app",
  measurementId: "G-7XR3L71Z0P",
});

firebase.messaging();
