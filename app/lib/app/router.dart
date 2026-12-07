import 'package:bhakti/features/home/presentation/home_screen.dart';
import 'package:go_router/go_router.dart';

GoRouter buildRouter() => GoRouter(
  routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())],
);
