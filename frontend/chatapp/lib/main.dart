import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'screens/welcome_screen.dart';
import 'screens/home_screen.dart';
import 'utils/theme.dart';
import 'widgets/splash_view.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final ThemeNotifier themeNotifier = ThemeNotifier();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await dotenv.load(fileName: ".env");

  // Initialize Google Sign-In
  await GoogleSignIn.instance.initialize(
    serverClientId: dotenv.env['GOOGLE_SERVER_CLIENT_ID'],
  );

  runApp(const MyApp());
} 

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final storage = const FlutterSecureStorage();

  late Future<String?> tokenFuture;

  @override
  void initState() {
    super.initState();

    // Checking saved login token for the navigation
    tokenFuture = storage.read(key: 'access_token');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeNotifier,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: themeNotifier.currentTheme,

          // App-wide safe area for side and bottom insets (gesture bar,
          // notches in landscape). Top is handled by each AppBar / screen.
          builder: (context, child) {
            return ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: SafeArea(
                top: false,
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },

          home: FutureBuilder<String?>(
            future: tokenFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SplashView();
                }

              if (snapshot.hasData &&
                  snapshot.data != null &&
                  snapshot.data!.isNotEmpty) {
                return HomeScreen(
                  userName: 'User',
                  mythemeNotifier: themeNotifier,
                );
              }

              return const WelcomeScreen();
            },
          ),
        );
      },
    );
  }
}
