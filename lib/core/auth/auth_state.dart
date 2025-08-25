// 📊 ESTADOS DE AUTENTICACIÓN - TODOS LOS POSIBLES ESTADOS DEL USUARIO
//
// Estos estados representan TODA la información que la app necesita
// saber sobre la autenticación del usuario en cualquier momento
//
// ¿Por qué usar Estados?
// - UI sabe exactamente qué mostrar en cada momento
// - Cambios de estado disparan reconstrucción de widgets automáticamente
// - Flujo de datos predecible y trazable
// - Testing: fácil simular diferentes estados

import 'package:equatable/equatable.dart';

/// 📊 CLASE BASE DE ESTADOS DE AUTENTICACIÓN
/// 
/// ¿Qué es Equatable?
/// Permite comparar objetos por contenido en lugar de referencia
/// Necesario para que BLoC detecte cambios de estado correctamente
/// 
/// ¿Por qué abstracta?
/// Define la estructura común de todos los estados de auth
/// No se puede instanciar directamente, solo sus subclases
/// 
/// Todos los estados de auth extienden de esta clase base
abstract class AuthState extends Equatable {
  const AuthState();

  /// 📋 Lista de propiedades para comparación
  /// Se override en cada estado específico
  @override
  List<Object?> get props => [];
}

/// 🚀 ESTADO INICIAL: App recién iniciada
/// 
/// ¿Cuándo se usa?
/// - Al abrir la app por primera vez
/// - Estado por defecto del AuthBloc
/// - Antes de verificar si hay sesión guardada
/// 
/// ¿Qué muestra la UI?
/// - Splash screen
/// - Pantalla de carga inicial
/// - Verificando sesión...
class AuthInitial extends AuthState {}

/// 🔄 ESTADO DE CARGA: Procesando operación
/// 
/// ¿Cuándo se usa?
/// - Durante proceso de login
/// - Durante proceso de logout  
/// - Cualquier operación que toma tiempo
/// 
/// ¿Qué muestra la UI?
/// - Spinner de carga
/// - Botones deshabilitados
/// - "Iniciando sesión..."
/// - Overlay transparente
class AuthLoading extends AuthState {}

/// ✅ ESTADO AUTENTICADO: Usuario logueado con datos
/// 
/// ⭐ ESTADO MÁS IMPORTANTE: Contiene toda la info del usuario
/// 
/// ¿Qué datos incluye?
/// - cedula: Identificador único del usuario
/// - token: JWT para requests autenticados  
/// - nombre: Nombre completo para mostrar en UI
/// 
/// ¿Cuándo se usa?
/// - Después de login exitoso
/// - Durante toda la sesión activa
/// - Hasta logout o expiración
/// 
/// ¿Qué muestra la UI?
/// - HomePage con datos del usuario
/// - Menu con nombre del usuario
/// - Todas las funcionalidades de la app
class AuthAuthenticated extends AuthState {
  /// 🆔 Cédula del usuario (identificador único)
  final String cedula;
  
  /// 🔑 JWT Token para autenticación de requests
  final String token;
  
  /// 👤 Nombre completo del usuario
  final String nombre;

  const AuthAuthenticated({
    required this.cedula,
    required this.token,
    required this.nombre,
  });

  /// 📋 Propiedades para comparación Equatable
  /// BLoC usa esto para detectar si cambió el estado
  @override
  List<Object> get props => [cedula, token, nombre];
}

/// 🚫 ESTADO NO AUTENTICADO: Usuario sin sesión
/// 
/// ¿Cuándo se usa?
/// - Usuario nunca hizo login
/// - Después de logout manual
/// - Después de limpiar datos por error
/// 
/// ¿Qué muestra la UI?
/// - LoginPage
/// - Formulario de credenciales
/// - "Por favor inicia sesión"
class AuthUnauthenticated extends AuthState {}

/// ❌ ESTADO DE ERROR: Algo salió mal
/// 
/// ¿Cuándo se usa?
/// - Login falló (credenciales incorrectas)
/// - Error de red durante operación
/// - Servidor no responde
/// - Cualquier error recuperable
/// 
/// ¿Qué muestra la UI?
/// - Snackbar rojo con mensaje de error
/// - Toast con error específico
/// - Mantiene formulario para que usuario reintente
class AuthError extends AuthState {
  /// 💬 Mensaje de error específico para mostrar al usuario
  final String message;

  const AuthError(this.message);

  /// 📋 Incluir mensaje en props para comparación
  @override
  List<Object> get props => [message];
}

/// ⚠️ ESTADO TOKEN EXPIRADO: Sesión automáticamente cerrada
/// 
/// 🎯 ESTADO CLAVE DEL SISTEMA JWT AUTOMÁTICO
/// 
/// ¿Cuándo se usa?
/// - GlobalAuthWrapper detecta token expirado
/// - AuthBloc valida JWT y encuentra que expiró
/// - Sistema automático determina fin de sesión
/// 
/// ¿Cómo es diferente de AuthUnauthenticated?
/// - AuthTokenExpired: Sesión expiró automáticamente (mostrar mensaje)
/// - AuthUnauthenticated: Usuario hizo logout manual (sin mensaje)
/// 
/// ¿Qué muestra la UI?
/// - LoginPage con mensaje naranja de sesión expirada
/// - "Tu sesión ha expirado, por favor inicia sesión nuevamente"
/// - Snackbar informativo (no de error)
class AuthTokenExpired extends AuthState {
  /// 💬 Mensaje explicativo de expiración para el usuario
  final String message;
  
  const AuthTokenExpired({
    this.message = 'Tu sesión ha expirado. Por favor, inicia sesión nuevamente.',
  });
  
  /// 📋 Incluir mensaje en props para comparación
  @override
  List<Object> get props => [message];
}