import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../router/app_router.dart';
import '../../../features/counter/presentation/bloc/counter_bloc.dart';
import '../../../features/counter/presentation/widgets/counter_display.dart';
import '../../../features/counter/presentation/widgets/counter_controls.dart';
import '../../auth/auth_bloc.dart';
import '../../auth/auth_event.dart';
import '../../auth/auth_state.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => CounterBloc(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Home'),
          actions: [
            BlocBuilder<AuthBloc, AuthState>(
              builder: (context, state) {
                return IconButton(
                  icon: const Icon(Icons.info),
                  onPressed: () {
                    if (state is AuthAuthenticated) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Info mostrada en consola\nNombre: ${state.nombre}\nCédula: ${state.cedula}'),
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    } else if (state is AuthUnauthenticated) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Estado verificado: USUARIO NO AUTENTICADO\nTodos los datos fueron eliminados'),
                          backgroundColor: Colors.orange,
                          duration: Duration(seconds: 3),
                        ),
                      );
                    } else if (state is AuthLoading) {
                      log('⏳ Estado: AuthLoading - PROCESANDO...');
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Procesando...'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    } else {
                      log('❓ Estado desconocido: ${state.runtimeType}');
                    }
                  },
                );
              },
            ),
            BlocBuilder<AuthBloc, AuthState>(
              builder: (context, state) {
                return IconButton(
                  icon: const Icon(Icons.verified_user),
                  onPressed: () {
                    log('🔍 Validación manual de token solicitada (GLOBAL)');
                    context.read<AuthBloc>().add(AuthTokenValidationRequested());
                  },
                  tooltip: 'Validar Token Global',
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.person),
              onPressed: () => AppRouter.go('/profile'),
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () => AppRouter.go('/settings'),
            ),
            BlocBuilder<AuthBloc, AuthState>(
              builder: (context, state) {
                return IconButton(
                  icon: const Icon(Icons.logout),
                  onPressed: state is AuthLoading
                      ? null
                      : () {
                          context.read<AuthBloc>().add(AuthLogoutRequested());
                        },
                );
              },
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  if (state is AuthAuthenticated) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            Text(
                              'Bienvenido',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Nombre: ${state.nombre}',
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Cédula: ${state.cedula}',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              const SizedBox(height: 16),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: CounterDisplay(),
                ),
              ),
              const SizedBox(height: 32),
              const CounterControls(),
            ],
          ),
        ),
      ),
    );
  }
}