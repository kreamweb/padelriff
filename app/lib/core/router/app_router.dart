import 'package:go_router/go_router.dart';
import 'package:padelriff/features/home/presentation/home_screen.dart';

/// Declarative app routes. Feature routes are added as steps land.
final appRouter = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
    ),
  ],
);
