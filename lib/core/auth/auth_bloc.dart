// 🧠 BLOC DE AUTENTICACIÓN - CEREBRO DEL SISTEMA
//
// Este es el componente MÁS IMPORTANTE del sistema de autenticación
// Maneja TODA la lógica de negocio y el estado global de la app
//
// ¿Qué hace?
// - Procesa eventos de login, logout y validación
// - Mantiene el estado actual (logueado, deslogueado, loading, error)
// - Comunica cambios a toda la aplicación
// - Coordina entre UI, servicios y almacenamiento

import 'dart:developer';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/auth_service.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// 🧠 BLOC DE AUTENTICACIÓN - GESTOR DE ESTADO GLOBAL
/// 
/// ¿Qué es BLoC?
/// Business Logic Component - Patrón que separa lógica de negocio de la UI
/// 
/// Responsabilidades:
/// - Procesar eventos (AuthEvent) y emitir estados (AuthState)
/// - Mantener estado global de autenticación
/// - Coordinar llamadas a AuthService
/// - Manejar errores y estados de carga
/// - Notificar cambios a toda la aplicación
/// 
/// ¿Por qué usar BLoC?
/// - Estado centralizado y consistente
/// - Testeable: lógica separada de UI
/// - Reactivo: UI se actualiza automáticamente
/// - Predecible: flujo de datos unidireccional
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  /// 🔧 Servicio de autenticación para comunicarse con API
  final AuthService _authService;

  /// 🏗️ CONSTRUCTOR: Configura el BLoC y registra event handlers
  /// 
  /// Parámetros:
  /// - authService: Inyección de dependencia (útil para testing)
  /// 
  /// Estado inicial: AuthInitial (app recién iniciada)
  /// 
  /// Event handlers registrados:
  /// - AuthLoginRequested → _onLoginRequested
  /// - AuthLogoutRequested → _onLogoutRequested  
  /// - AuthTokenValidationRequested → _onTokenValidationRequested
  AuthBloc({AuthService? authService})
      : _authService = authService ?? AuthService(),
        super(AuthInitial()) {
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthTokenValidationRequested>(_onTokenValidationRequested);
  }

  /// 🔐 MANEJADOR DE LOGIN: Procesa solicitudes de autenticación
  /// 
  /// ¿Qué hace?
  /// 1. Emite AuthLoading (mostrar spinner en UI)
  /// 2. Llama AuthService.login() con credenciales
  /// 3. Si exitoso → crea AuthAuthenticated con datos del usuario
  /// 4. Si falla → emite AuthError con mensaje específico
  /// 
  /// Estados emitidos:
  /// - AuthLoading: Durante proceso de login
  /// - AuthAuthenticated: Login exitoso con datos de usuario
  /// - AuthError: Login fallido con mensaje de error
  /// 
  /// ¿Cómo reacciona la UI?
  /// - LoginPage escucha estos estados
  /// - AuthLoading → muestra spinner
  /// - AuthAuthenticated → router redirige a HomePage  
  /// - AuthError → muestra mensaje de error
  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    // 🔄 1. MOSTRAR ESTADO DE CARGA
    emit(AuthLoading());

    try {
      // 🌐 2. LLAMAR SERVICIO DE AUTENTICACIÓN
      final response = await _authService.login(
        cedula: event.cedula,
        password: event.password,
      );

      // 🏗️ 3. CREAR ESTADO AUTENTICADO CON DATOS COMPLETOS
      final authenticatedState = AuthAuthenticated(
        cedula: event.cedula,        // Cédula ingresada por usuario
        token: response.token,       // JWT recibido del servidor
        nombre: response.nombre,     // Nombre obtenido del servidor
      );
      
      // ✅ 5. EMITIR ESTADO DE ÉXITO
      emit(authenticatedState);
    } on AuthException catch (e) {
      // 🚨 6A. MANEJO DE ERRORES DE AUTENTICACIÓN
      emit(AuthError(e.message));
    } catch (e) {
      // 🚨 6B. MANEJO DE ERRORES INESPERADOS
      emit(const AuthError('Error inesperado'));
    }
  }

  /// 🚪 MANEJADOR DE LOGOUT: Procesa cierre de sesión
  /// 
  /// ¿Qué hace?
  /// 1. Verifica que hay usuario logueado
  /// 2. Emite AuthLoading (mostrar spinner)
  /// 3. Llama AuthService.logout() para invalidar token en servidor
  /// 4. Emite AuthUnauthenticated (limpiar estado)
  /// 5. Si falla logout en servidor, limpia estado local igual (seguridad)
  /// 
  /// Estados emitidos:
  /// - AuthLoading: Durante proceso de logout
  /// - AuthUnauthenticated: Logout completado, usuario deslogueado
  /// - AuthError: Error en logout (pero se limpia estado igual)
  /// 
  /// ¿Por qué limpiar estado aunque falle?
  /// - Seguridad: usuario no debe seguir logueado si pidió logout
  /// - UX: evita confusión al usuario
  /// - Robust: app funciona aunque servidor tenga problemas
  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    // 🔍 1. VERIFICAR QUE HAY USUARIO AUTENTICADO
    if (state is AuthAuthenticated) {
      final currentState = state as AuthAuthenticated;
      
      emit(AuthLoading());

      try {
        // 🌐 4. INVALIDAR TOKEN EN SERVIDOR
        await _authService.logout(token: currentState.token);
        // ✅ 6. LIMPIAR ESTADO - LOGOUT EXITOSO
        emit(AuthUnauthenticated());
      } on AuthException catch (e) {
        // 🚨 7A. ERROR EN LOGOUT PERO LIMPIAR ESTADO IGUAL
        log('❌ Error durante logout, pero limpiando estado igual');
        emit(AuthError(e.message));
      } catch (e) {
        // 🚨 7B. ERROR INESPERADO PERO LIMPIAR ESTADO IGUAL
        log('❌ Error inesperado durante logout, limpiando estado');
        emit(AuthUnauthenticated());
      }
    } else {
      // ⚠️ 8. LOGOUT SOLICITADO PERO USUARIO YA NO AUTENTICADO
      log('⚠️ Logout solicitado pero usuario ya no autenticado');
      emit(AuthUnauthenticated());
    }
  }

  /// 🔍 MANEJADOR DE VALIDACIÓN: Verifica si JWT sigue válido
  /// 
  /// ⭐ FUNCIÓN CLAVE DEL SISTEMA AUTOMÁTICO
  /// Esta función es llamada por GlobalAuthWrapper cuando el timer se ejecuta
  /// 
  /// ¿Qué hace?
  /// 1. Verifica que hay usuario autenticado
  /// 2. Llama AuthService.validateToken() (validación JWT local)
  /// 3. Si token expiró → emite AuthTokenExpired (logout automático)
  /// 4. Si token válido → no hace nada (usuario sigue logueado)
  /// 5. Si hay error → mantiene sesión (seguridad vs usabilidad)
  /// 
  /// Estados emitidos:
  /// - AuthTokenExpired: Token expiró, cerrar sesión automáticamente
  /// - (Ninguno): Token válido, mantener sesión
  /// 
  /// ¿Cuándo se ejecuta?
  /// - Timer de GlobalAuthWrapper (tiempo exacto de expiración JWT)
  /// - Botón "Validar Token" en HomePage (manual)
  /// - Cualquier momento que se quiera verificar validez del token
  Future<void> _onTokenValidationRequested(
    AuthTokenValidationRequested event,
    Emitter<AuthState> emit,
  ) async {
    // 🔍 1. VERIFICAR QUE HAY USUARIO AUTENTICADO
    if (state is AuthAuthenticated) {
      final currentState = state as AuthAuthenticated;
      
      try {
        log('🔍 Validando token JWT para usuario: ${currentState.nombre}');
        
        // 🔐 2. VALIDAR TOKEN USANDO JWT SERVICE (LOCAL)
        // Esta validación es local, no llama al servidor
        // Lee el campo 'exp' del JWT y compara con tiempo actual
        final isValid = _authService.validateToken(token: currentState.token);
        
        if (!isValid) {
          // 💀 3A. TOKEN EXPIRADO - LOGOUT AUTOMÁTICO
          log('⚠️ TOKEN JWT EXPIRADO - Cerrando sesión automáticamente');
          log('🧹 Limpiando estado global por token JWT expirado...');
          log('❌ Cédula eliminada del estado: ${currentState.cedula}');
          log('❌ Token eliminado del estado');
          log('❌ Nombre eliminado del estado: ${currentState.nombre}');
          log('❌ Usuario ${currentState.nombre} desconectado automáticamente');
          log('✅ Estado cambiado a AuthTokenExpired con mensaje');
          
          // 🚨 EMITIR ESTADO DE TOKEN EXPIRADO
          // GlobalAuthWrapper y router reaccionarán a este estado
          emit(const AuthTokenExpired(
            message: 'Tu sesión ha expirado. Por favor, inicia sesión nuevamente.',
          ));
        } else {
          // ✅ 3B. TOKEN VÁLIDO - NO HACER NADA
          log('✅ Token JWT válido para ${currentState.nombre}');
          // No emitir nuevo estado - mantener AuthAuthenticated actual
        }
      } catch (e) {
        // 🚨 4. ERROR EN VALIDACIÓN - MANTENER SESIÓN
        // Decisión de diseño: en caso de error, no cerrar sesión
        // Prioriza UX sobre seguridad extrema
        log('❌ Error validando token JWT: $e');
        log('🔄 Manteniendo sesión actual por error de validación local');
      }
    } else {
      // ⚠️ 5. VALIDACIÓN SOLICITADA PERO NO HAY USUARIO LOGUEADO
      log('⚠️ Validación de token solicitada pero usuario no autenticado');
    }
  }
}