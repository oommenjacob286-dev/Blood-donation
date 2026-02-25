import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/push_notification_service.dart';
import 'screens/login_page.dart';
import 'screens/home_page.dart';
import 'screens/admin_dashboard_page.dart';
import 'models/user_model.dart';
import 'services/firestore_service.dart';

import 'utils/app_theme.dart';

// Top-level background handler — must be outside any class
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Fix for "INTERNAL ASSERTION FAILED" on Web
  if (kIsWeb) {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: false,
      webExperimentalForceLongPolling: true,
    );
  }

  // Register background message handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Initialize push notifications
  final pushService = PushNotificationService();
  await pushService.initialize();

  // Create channel for Android
  // Local notification setup is handled inside initialize()

  // Listener for foreground messages logs but display is handled by local notifications
  pushService.onForegroundMessage = (RemoteMessage message) {};

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Blood Donation',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: AppTheme.lightTheme,
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  String? _lastUid; // track last logged-in UID to avoid repeated token saves

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _authService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          final user = snapshot.data!;

          // Only save token & unsubscribe once per login session, not every rebuild
          if (_lastUid != user.uid) {
            _lastUid = user.uid;
            PushNotificationService().saveTokenForCurrentUser();
            PushNotificationService().unsubscribeFromTopic('blood_requests');
          }

          return StreamBuilder<UserModel?>(
            stream: _firestoreService.streamUserModel(user.uid),
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              final userModel = userSnapshot.data;
              if (userModel?.role == 'admin' ||
                  user.email == 'admin123@gmail.com') {
                return const AdminDashboardPage();
              } else {
                return const HomePage();
              }
            },
          );
        } else {
          _lastUid = null; // reset on logout
          return const LoginPage();
        }
      },
    );
  }
}
