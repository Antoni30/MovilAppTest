// 🎯 EVENTOS DE AUTENTICACIÓN - ACCIONES QUE PUEDE REALIZAR EL USUARIO
//
// Los eventos representan las INTENCIONES del usuario o del sistema
// Son los "triggers" que inician procesos en el BLoC
//
// ¿Cómo funcionan?
// - UI dispara evento: context.read<AuthBloc>().add(AuthLoginRequested(...))
// - BLoC recibe evento y ejecuta lógica correspondiente
// - BLoC emite nuevo estado basado en resultado
// - UI reacciona al nuevo estado automáticamente

import 'package:equatable/equatable.dart';

/// 🎯 CLASE BASE DE EVENTOS DE AUTENTICACIÓN
/// 
/// ¿Qué es un Event en BLoC?
/// Representa una acción o intención del usuario/sistema
/// Triggers que causan cambios de estado
/// 
/// ¿Por qué Equatable?
/// Permite comparar eventos por contenido
/// BLoC puede optimizar y evitar procesar eventos duplicados
/// 
/// ¿Por qué abstracta?
/// Define estructura común de todos los eventos de auth
/// No se instancia directamente, solo sus subclases
abstract class AuthEvent extends Equatable {
  const AuthEvent();

  /// 📋 Lista de propiedades para comparación
  /// Se override en cada evento específico con datos
  @override
  List<Object> get props => [];
}

/// 🔐 EVENTO LOGIN: Usuario quiere iniciar sesión
/// 
/// ¿Cuándo se dispara?
/// - Usuario completa formulario de login
/// - Presiona botón "Iniciar Sesión"
/// - Validaciones de formulario pasan
/// 
/// ¿Qué datos lleva?
/// - cedula: Identificador único del usuario
/// - password: Contraseña en texto plano (se envía por HTTPS)
/// 
/// ¿Qué hace AuthBloc cuando lo recibe?
/// 1. Emite AuthLoading
/// 2. Llama AuthService.login()
/// 3. Emite AuthAuthenticated o AuthError según resultado
/// 
/// Ejemplo de uso:
/// ```dart
/// context.read<AuthBloc>().add(AuthLoginRequested(
///   cedula: '0504110438',
///   password: '123456789'
/// ));
/// ```
class AuthLoginRequested extends AuthEvent {
  /// 🆔 Cédula del usuario (10 dígitos)
  final String cedula;
  
  /// 🔑 Contraseña del usuario
  final String password;

  const AuthLoginRequested({
    required this.cedula,
    required this.password,
  });

  /// 📋 Incluir credenciales en props para comparación
  /// BLoC puede detectar si son las mismas credenciales
  @override
  List<Object> get props => [cedula, password];
}

/// 🚪 EVENTO LOGOUT: Usuario quiere cerrar sesión
/// 
/// ¿Cuándo se dispara?
/// - Usuario presiona botón "Cerrar Sesión"
/// - Usuario selecciona "Logout" en menú
/// - Acción manual del usuario
/// 
/// ¿Qué datos lleva?
/// Ninguno - no necesita datos adicionales
/// AuthBloc ya tiene acceso al token actual en su estado
/// 
/// ¿Qué hace AuthBloc cuando lo recibe?
/// 1. Emite AuthLoading
/// 2. Llama AuthService.logout() con token actual
/// 3. Emite AuthUnauthenticated (limpiar estado)
/// 
/// Ejemplo de uso:
/// ```dart
/// context.read<AuthBloc>().add(AuthLogoutRequested());
/// ```
class AuthLogoutRequested extends AuthEvent {}

/// 🔍 EVENTO VALIDACIÓN: Verificar si token sigue válido
/// 
/// ⭐ EVENTO CLAVE DEL SISTEMA AUTOMÁTICO
/// 
/// ¿Cuándo se dispara?
/// - GlobalAuthWrapper cuando timer de JWT se ejecuta
/// - Usuario presiona botón "Validar Token" manualmente
/// - Cualquier momento que se quiera verificar validez
/// 
/// ¿Qué datos lleva?
/// Ninguno - AuthBloc ya tiene el token en su estado
/// 
/// ¿Qué hace AuthBloc cuando lo recibe?
/// 1. Extrae token del estado actual
/// 2. Llama AuthService.validateToken() (validación JWT local)
/// 3. Si expiró → emite AuthTokenExpired
/// 4. Si válido → no hace nada (mantiene sesión)
/// 
/// ¿Por qué es importante?
/// Es el corazón del sistema de validación automática
/// Permite logout automático basado en tiempo real del JWT
/// 
/// Ejemplo de uso:
/// ```dart
/// // GlobalAuthWrapper lo usa automáticamente:
/// context.read<AuthBloc>().add(AuthTokenValidationRequested());
/// 
/// // HomePage puede usarlo manualmente:
/// context.read<AuthBloc>().add(AuthTokenValidationRequested());
/// ```
class AuthTokenValidationRequested extends AuthEvent {}