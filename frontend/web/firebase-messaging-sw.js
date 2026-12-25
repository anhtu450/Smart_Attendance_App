importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: "AIzaSyBhVpfjM1d0C-vzLAW5sTXiZCpbSMSPra0",
  authDomain: "diemdanh-faceid.firebaseapp.com",
  projectId: "diemdanh-faceid",
  storageBucket: "diemdanh-faceid.firebasestorage.app",
  messagingSenderId: "230260881423",
  appId: "1:230260881423:web:d9f3c46730d488f5c90b7a"
});

const messaging = firebase.messaging();
