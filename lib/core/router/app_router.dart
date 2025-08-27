import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../presentation/pages/home_page.dart';
import '../presentation/pages/profile_page.dart';
import '../presentation/pages/settings_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../auth/auth_bloc.dart';
import '../auth/auth_state.dart';

class AppRouter {
  static late GoRouter _router;
  static GoRouter get instance => _router;

  static void initialize(AuthBloc authBloc) {
    _router = GoRouter(
      initialLocation: '/login',
      refreshListenable: AuthChangeNotifier(authBloc),
      redirect: (context, state) {
        final authState = authBloc.state;
        final currentLocation = state.uri.toString();
        final isLoginPage = currentLocation == '/login';
        
        log('🔄 Router redirect - Current location: $currentLocation, Auth state: ${authState.runtimeType}');
        
        if (authState is AuthUnauthenticated || authState is AuthTokenExpired) {
          if (authState is AuthTokenExpired) {
            log('⚠️ Router detected AuthTokenExpired state');
            log('💬 AuthTokenExpired message: ${authState.message}');
          }
          if (!isLoginPage) {
            log('🔄 Redirecting to /login from $currentLocation');
            return '/login';
          }
          log('✅ Already on login page');
          return null;
        }
        
        if (authState is AuthAuthenticated && isLoginPage) {
          log('🔄 User authenticated, redirecting to home from login');
          return '/home';
        }
        
        log('✅ No redirect needed');
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          name: 'login',
          builder: (context, state) => const LoginPage(),
        ),
        GoRoute(
          path: '/home',
          name: 'home',
          builder: (context, state) => const HomePage(),
        ),
        GoRoute(
          path: '/profile',
          name: 'profile',
          builder: (context, state) => const ProfilePage(),
        ),
        GoRoute(
          path: '/settings',
          name: 'settings',
          builder: (context, state) => const SettingsPage(),
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Text('Page not found: ${state.uri}'),
        ),
      ),
    );
  }

  static void go(String location) {
    _router.go(location);
  }
}

class AuthChangeNotifier extends ChangeNotifier {
  final AuthBloc _authBloc;
  
  AuthChangeNotifier(this._authBloc) {
    _authBloc.stream.listen((_) {
      notifyListeners();
    });
  }
}


