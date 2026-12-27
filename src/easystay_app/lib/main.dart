import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_options_dev.dart';
import 'providers/auth_provider.dart';
import 'screens/guest_home_screen.dart';
import 'screens/host_dashboard_screen.dart';
import 'screens/login_screen.dart';

const String _envEmulatorHost = String.fromEnvironment(
  'FIREBASE_EMULATOR_HOST',
);
const bool _useAdbReverse = bool.fromEnvironment('USE_ADB_REVERSE');
const bool _useEmulators = bool.fromEnvironment(
  'USE_FIREBASE_EMULATORS',
  defaultValue: true,
);

String resolveEmulatorHost() {
  if (_envEmulatorHost.isNotEmpty) {
    return _envEmulatorHost;
  }
  if (_useAdbReverse || kIsWeb) {
    return '127.0.0.1';
  }
  if (defaultTargetPlatform == TargetPlatform.android) {
    return '10.0.2.2';
  }
  return '127.0.0.1';
}

Future<void> _initFirebase() async {
  if (Firebase.apps.isEmpty) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } on FirebaseException catch (e) {
      if (e.code != 'duplicate-app') {
        rethrow;
      }
    }
  }

  if (kDebugMode && _useEmulators) {
    final host = resolveEmulatorHost();
    debugPrint('EasyStay connecting to Firebase emulators at $host');
    try {
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
      FirebaseFunctions.instanceFor(region: 'us-central1')
          .useFunctionsEmulator(host, 5001);
    } catch (e) {
      debugPrint('Emulator setup skipped (likely hot restart): $e');
    }
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initFirebase();
  runApp(
    const ProviderScope(
      child: EasyStayApp(),
    ),
  );
}

class EasyStayApp extends StatelessWidget {
  const EasyStayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EasyStay · Spaoh',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1B5E20),
      ),
      home: const AuthGateRouter(),
    );
  }
}

class AuthGateRouter extends ConsumerWidget {
  const AuthGateRouter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        body: Center(child: Text('Auth error: $error')),
      ),
      data: (user) {
        if (user == null) {
          return LoginScreen();
        }

        final appUserState = ref.watch(currentAppUserProvider);
        return appUserState.when(
          loading: () => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Scaffold(
            body: Center(child: Text('Profile error: $error')),
          ),
          data: (profile) {
            if (profile.isHost) {
              return HostDashboardScreen();
            }
            return GuestHomeScreen();
          },
        );
      },
    );
  }
}