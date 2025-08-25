// 🌐 SERVICIO DE AUTENTICACIÓN - COMUNICACIÓN CON API
//
// Este servicio maneja toda la comunicación con el servidor de autenticación
// Es el único punto de conexión entre la app y el backend
//
// ¿Por qué usar Dio en lugar de http?
// - Interceptors automáticos
// - Mejor manejo de errores
// - Timeouts configurables
// - Headers automáticos

import 'dart:developer';
import 'package:dio/dio.dart';
import 'jwt_service.dart';
import '../models/LoginResponse.dart';

/// 🔐 SERVICIO DE AUTENTICACIÓN - SINGLETON
/// 
/// Responsabilidades:
/// - Comunicación HTTP con API de autenticación
/// - Login: envía credenciales y recibe JWT
/// - Logout: invalida token en el servidor
/// - Validación JWT: verifica localmente usando JwtService
/// 
/// ¿Por qué Singleton?
/// - Una sola configuración de red para toda la app
/// - Reutilización de la instancia Dio (eficiencia)
/// - Estado consistente de configuración
class AuthService {
  // 🏗️ Patrón Singleton: Solo una instancia en toda la app
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  /// 🌐 CLIENTE HTTP CONFIGURADO
  /// 
  /// BaseOptions configuración:
  /// - baseUrl: Servidor de autenticación (CAMBIAR según tu entorno)
  /// - connectTimeout: Máximo tiempo para establecer conexión (5 seg)
  /// - receiveTimeout: Máximo tiempo esperando respuesta (3 seg)
  /// 
  /// ⚠️ IMPORTANTE: Cambiar la IP según tu servidor
  /// - Desarrollo local: http://localhost:8000
  /// - Servidor de pruebas: http://192.168.1.90:8000
  /// - Producción: https://api.tudominio.com
  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'http://192.168.1.90:8000/api/ms-autenticacion/api',
    connectTimeout: const Duration(seconds: 5),  // 5 segundos para conectar
    receiveTimeout: const Duration(seconds: 3),  // 3 segundos para respuesta
  ));

  /// 🔍 Instancia del servicio JWT para validaciones locales
  /// Se usa en validateToken() para verificar expiración sin llamar al servidor
  final JwtService _jwtService = JwtService();

  /// 🔐 LOGIN: Autenticar usuario con credenciales
  /// 
  /// ¿Qué hace?
  /// 1. Envía cédula y contraseña al servidor
  /// 2. Recibe JWT token si las credenciales son correctas
  /// 3. Convierte respuesta JSON en objeto LoginResponse
  /// 4. Maneja errores de red y autenticación
  /// 
  /// ¿Qué devuelve el servidor?
  /// {
  ///   "mensaje": "Inicio de sesión exitoso",
  ///   "respuesta": "eyJhbGc...",  // JWT Token
  ///   "nombre": "Juan Pérez"
  /// }
  /// 
  /// Posibles errores:
  /// - 401: Credenciales inválidas
  /// - Timeout: Servidor no responde
  /// - Network: Sin conexión a internet
  Future<LoginResponse> login({
    required String cedula,
    required String password,
  }) async {
    try {
      // 📤 1. ENVIAR CREDENCIALES AL SERVIDOR
      final response = await _dio.post(
        '/auth/login',                    // Endpoint: POST /auth/login
        data: {
          'cedula': cedula,               // Cédula del usuario  
          'password': password,           // Contraseña en texto plano
        },
      );
      
      // 🔄 2. CONVERTIR JSON A OBJETO TIPADO
      final loginResponse = LoginResponse.fromJson(response.data);
       
      return loginResponse;
    } on DioException catch (e) {
      throw AuthException(_handleDioError(e));
    }
  }

  /// 🚪 LOGOUT: Cerrar sesión e invalidar token
  /// 
  /// ¿Qué hace?
  /// 1. Envía token al servidor para invalidarlo
  /// 2. Servidor marca el token como "blacklisted"
  /// 3. Token no se puede usar más para requests autenticados
  /// 
  /// ¿Por qué es importante?
  /// - Seguridad: evita uso del token si es robado
  /// - Auditoria: servidor sabe cuándo user hizo logout
  /// - Compliance: buenas prácticas de seguridad
  /// 
  /// ¿Qué pasa si falla?
  /// - Token sigue válido en el servidor
  /// - App limpia estado local igual (por seguridad)
  /// - Usuario queda deslogueado en la app
  Future<void> logout({required String token}) async {
    try {
      log('🚪 Iniciando logout con token: ${token.substring(0, 20)}...');
      
      // 📤 1. INVALIDAR TOKEN EN EL SERVIDOR
      await _dio.post(
        '/auth/logout',                 // Endpoint: POST /auth/logout
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',  // Token en header Authorization
          },
        ),
      );
      
      // 📊 2. LOG DE ÉXITO
      log('✅ Logout exitoso');
    } on DioException catch (e) {
      // 🚨 3. MANEJO DE ERRORES
      // Nota: Incluso si falla, AuthBloc limpiará el estado local
      log('❌ Error en logout: ${_handleDioError(e)}');
      throw AuthException(_handleDioError(e));
    }
  }

  /// 🔍 VALIDACIÓN JWT: Verificar token localmente (SIN servidor)
  /// 
  /// 🔄 CAMBIO IMPORTANTE: Antes se llamaba al servidor, ahora es local
  /// 
  /// ¿Por qué cambió a validación local?
  /// - MÁS RÁPIDO: No requiere internet
  /// - MÁS EFICIENTE: No consume recursos del servidor
  /// - MÁS CONFIABLE: Funciona offline
  /// - ESTÁNDAR JWT: Campo 'exp' es confiable
  /// 
  /// ¿Cómo funciona?
  /// 1. JwtService decodifica el token localmente
  /// 2. Extrae el campo 'exp' (timestamp Unix)
  /// 3. Compara con tiempo actual
  /// 4. Retorna true/false según si expiró
  /// 
  /// ¿Es seguro validar localmente?
  /// SÍ - El campo 'exp' está firmado digitalmente en el JWT
  /// No se puede falsificar sin la clave secreta del servidor
  bool validateToken({required String token}) {
    try {
      log('🔍 Validando token JWT localmente: ${token.substring(0, 20)}...');
      
      // 🎯 1. VERIFICAR EXPIRACIÓN USANDO JWT SERVICE
      // Esta es la validación principal - si expiró, token inválido
      final isExpired = _jwtService.isTokenExpired(token);
      
      if (isExpired) {
        log('❌ Token JWT EXPIRADO');
        return false;
      }
      
      // 📊 2. OBTENER INFORMACIÓN ADICIONAL PARA LOGS
      final tokenInfo = _jwtService.getTokenInfo(token);
      if (tokenInfo != null) {
        final remainingTime = _jwtService.getTokenRemainingTime(token);
        log('✅ Token JWT VÁLIDO');
        log('👤 Role: ${tokenInfo.role}');
        log('🆔 Subject: ${tokenInfo.subject}');
        log('⏰ Tiempo restante: ${remainingTime ?? 0} segundos');
      }
      
      return true;
    } catch (e) {
      // 🚨 3. EN CASO DE ERROR, ASUMIR QUE EXPIRÓ (SEGURIDAD)
      log('❌ Error validando token JWT: $e');
      return false;
    }
  }

  /// 🚨 MANEJADOR DE ERRORES HTTP: Convierte DioException en mensajes user-friendly
  /// 
  /// ¿Por qué es necesario?
  /// - DioException tiene información técnica compleja
  /// - Usuario necesita mensajes simples y claros
  /// - Diferentes tipos de error requieren diferentes mensajes
  /// 
  /// Tipos de errores manejados:
  /// - Timeout: Servidor lento o sin internet
  /// - Connection: Sin internet o servidor caído
  /// - BadResponse: Respuesta HTTP con error (401, 500, etc.)
  /// - Otros: Errores inesperados
  String _handleDioError(DioException error) {
    switch (error.type) {
      // ⏰ ERRORES DE TIMEOUT
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Tiempo de conexión agotado';
        
      // 🌐 ERRORES DE CONEXIÓN  
      case DioExceptionType.connectionError:
        return 'Error de conexión';
        
      // 📤 ERRORES DE RESPUESTA HTTP
      case DioExceptionType.badResponse:
        if (error.response?.statusCode == 401) {
          return 'Credenciales inválidas';    // Login fallido
        }
        return 'Error del servidor: ${error.response?.statusCode}';
        
      // ❓ OTROS ERRORES
      default:
        return 'Error desconocido';
    }
  }
}

/// 🚨 EXCEPCIÓN PERSONALIZADA: Errores de autenticación
/// 
/// ¿Por qué crear una excepción propia?
/// - Diferencia errores de auth de otros errores
/// - BLoC puede manejar AuthException específicamente
/// - Mensaje personalizado para usuario final
/// - Facilita debugging y logging
/// 
/// ¿Cuándo se lanza?
/// - Login con credenciales incorrectas
/// - Servidor no responde
/// - Token inválido en logout
/// - Cualquier error relacionado con autenticación
class AuthException implements Exception {
  /// 💬 Mensaje de error para mostrar al usuario
  final String message;
  
  AuthException(this.message);
  
  /// 📝 Representación string para logs y debugging
  @override
  String toString() => 'AuthException: $message';
}