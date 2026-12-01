import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/constants/supabase_keys.dart';
import 'core/theme/app_theme.dart';
import 'auth/auth_provider.dart';
import 'auth/login/login_screen.dart';
import 'auth/register/register_screen.dart';
import 'home/home_screen.dart';
import 'profile/profile_screen.dart';
import 'map/map_screen.dart';
import 'destination/details_screen.dart';
import 'home/home_provider.dart';
import 'search/search_provider.dart';
import 'favorites/favorites_provider.dart';
import 'profile/visits_provider.dart';
import 'splash/splash_screen.dart';
import 'reviews/reviews_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Local cache for offline mode (favorites and destination listings).
  await Hive.initFlutter();

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabasePublishableKey,
  );

  runApp(const TravelMexApp());
}

class TravelMexApp extends StatelessWidget {
  const TravelMexApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => HomeProvider()),
        ChangeNotifierProvider(create: (_) => SearchProvider()),
        ChangeNotifierProvider(create: (_) => ReviewsProvider()),
        // FavoritesProvider automatically syncs with whichever user
        // is currently active in AuthProvider (login/logout).
        ChangeNotifierProxyProvider<AuthProvider, FavoritesProvider>(
          create: (_) => FavoritesProvider(),
          update: (_, auth, favorites) {
            favorites ??= FavoritesProvider();
            if (!auth.isLoading) {
              // setUser is a no-op if the userId hasn't changed.
              favorites.setUser(auth.userId);
            }
            return favorites;
          },
        ),
        // VisitsProvider: same sync pattern as FavoritesProvider. Powers
        // the real "Visitas" stat/tab in the profile.
        ChangeNotifierProxyProvider<AuthProvider, VisitsProvider>(
          create: (_) => VisitsProvider(),
          update: (_, auth, visits) {
            visits ??= VisitsProvider();
            if (!auth.isLoading) {
              visits.setUser(auth.userId);
            }
            return visits;
          },
        ),
      ],
      child: MaterialApp(
        title: 'TravelMex',
        debugShowCheckedModeBanner: false,
        theme: TmTheme.light,
        home: const SplashScreen(),
        routes: {
          '/login':       (_) => const LoginScreen(),
          '/register': (_) => const RegisterScreen(),
          '/home':        (_) => const HomeScreen(),
          '/profile':     (_) => const ProfileScreen(),
          '/map':         (_) => const MapScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/details') {
            // ✅ DetailsScreen espera un String (id), no un objeto Destination
            final destinationId = settings.arguments as String?;
            if (destinationId != null) {
              return MaterialPageRoute(
                settings: settings, // ✅ sin esto, el destinationId se perdía
                builder: (_) => const DetailsScreen(),
              );
            }
          }
          return null;
        },
      ),
    );
  }
}
