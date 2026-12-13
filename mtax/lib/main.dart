import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'data/provider.dart';
import 'theme/app_theme.dart';
import 'ui/HomePage.dart';
import 'ui/pages/login_page.dart';
import 'ui/pages/register_page.dart';
import 'ui/pages/return_detail_page.dart';
import 'ui/pages/return_wizard_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('Warning: Could not load .env file: $e');
  }

  runApp(
    const ProviderScope(
      child: EtaxfilerPayeApp(),
    ),
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authNotifierProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      if (!authState.isInitialized) return null;

      final isAuth = authState.isAuthenticated;
      final loc = state.matchedLocation;
      final isLoggingIn = loc == '/login' || loc == '/register';

      if (!isAuth && !isLoggingIn) {
        return '/login';
      }

      if (isAuth && isLoggingIn) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: '/new',
        builder: (context, state) => const ReturnWizardPage(),
      ),
      GoRoute(
        path: '/edit/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'];
          return ReturnWizardPage(returnId: id);
        },
      ),
      GoRoute(
        path: '/return/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return ReturnDetailPage(returnId: id);
        },
      ),
    ],
  );
});

class EtaxfilerPayeApp extends ConsumerWidget {
  const EtaxfilerPayeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Etaxfiler PAYE Return Helper',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
