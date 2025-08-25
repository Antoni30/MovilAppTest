import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'auth_bloc.dart';
import 'auth_event.dart';
import 'auth_state.dart';
import '../services/jwt_service.dart';

class GlobalAuthWrapper extends StatefulWidget {
  final Widget child;
  const GlobalAuthWrapper({super.key, required this.child});

  @override
  State<GlobalAuthWrapper> createState() => _GlobalAuthWrapperState();
}

class _GlobalAuthWrapperState extends State<GlobalAuthWrapper> {
  Timer? _tokenValidationTimer;
  final JwtService _jwtService = JwtService();

  @override
  void initState() {
    super.initState();
    _startGlobalTokenValidation();
  }

  @override
  void dispose() {
    _tokenValidationTimer?.cancel();
    super.dispose();
  }

  void _startGlobalTokenValidation() {
    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) return;
    final token = authState.token;
    final remainingSeconds = _jwtService.getTokenRemainingTime(token);

    // ⚠️ 4. Manejar casos especiales
    if (remainingSeconds == null || remainingSeconds <= 0) {
      context.read<AuthBloc>().add(AuthTokenValidationRequested());
      return;
    }

    _tokenValidationTimer?.cancel();

    _tokenValidationTimer = Timer(Duration(seconds: remainingSeconds + 1), () {
      if (mounted) {
        // 🎯 Disparar evento de validación que será manejado por AuthBloc
        context.read<AuthBloc>().add(AuthTokenValidationRequested());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        // 🔍 Manejar diferentes estados de autenticación
        if (state is AuthTokenExpired) {
          // ⚠️ Token expirado - cerrar sesión automáticamente
          _handleTokenExpired(context);
        } else if (state is AuthAuthenticated) {
          // ✅ Usuario se autenticó - programar nueva validación
          _handleAuthenticated();
        } else if (state is AuthUnauthenticated) {
          // 🚫 Usuario se desautenticó - limpiar timers
          _handleUnauthenticated();
        }
      },
      child: widget.child,
    );
  }

  void _handleTokenExpired(BuildContext context) {
    _tokenValidationTimer?.cancel();
  }

  void _handleAuthenticated() {
    if (_tokenValidationTimer?.isActive != true) {
      log('🔄 Usuario autenticado, reiniciando validación global');
      _startGlobalTokenValidation();
    }
  }

  void _handleUnauthenticated() {
    _tokenValidationTimer?.cancel();
  }
}
