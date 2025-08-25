// 🔍 SERVICIO DE DECODIFICACIÓN Y VALIDACIÓN JWT
// 
// ¿Qué es JWT (JSON Web Token)?
// Es un token seguro que contiene información del usuario codificada en 3 partes:
// Header.Payload.Signature = "eyJhbGc...".payload."signature"
//
// ¿Por qué decodificar localmente?
// - No necesita internet para verificar si expiró
// - Más rápido que llamar al servidor
// - Reduce carga del servidor
// - El campo 'exp' es estándar y confiable

import 'dart:convert';
import 'dart:developer';
import '../models/JwtTokenInfo.dart';

/// 🔐 SERVICIO JWT - SINGLETON
/// 
/// Responsabilidades:
/// - Decodificar tokens JWT localmente
/// - Extraer información del payload (exp, role, sub, etc.)
/// - Validar si un token ha expirado basado en timestamp
/// - Calcular tiempo restante antes de expiración
/// 
/// ¿Por qué Singleton?
/// - Un solo objeto para toda la app (eficiencia de memoria)
/// - Estado compartido si se necesita caché en el futuro
/// - Acceso consistente desde cualquier parte del código
class JwtService {
  // 🏗️ Patrón Singleton: Solo una instancia en toda la app
  static final JwtService _instance = JwtService._internal();
  factory JwtService() => _instance;
  JwtService._internal();

  /// 🔍 FUNCIÓN PRINCIPAL: Decodifica JWT y extrae payload
  /// 
  /// ¿Cómo funciona un JWT?
  /// JWT = Header.Payload.Signature (3 partes separadas por puntos)
  /// - Header: Algoritmo de codificación
  /// - Payload: Datos del usuario (exp, role, sub, iat, etc.)
  /// - Signature: Verificación de integridad
  /// 
  /// ¿Qué devuelve?
  /// Map con los datos del payload:
  /// {
  ///   "exp": 1755804619,        // Timestamp de expiración
  ///   "role": "user",           // Rol del usuario
  ///   "sub": "0504110438",      // Identificador del usuario
  ///   "iat": 1755800000         // Timestamp de creación
  /// }
  Map<String, dynamic>? decodeToken(String token) {
    try {
      // 📝 1. DIVIDIR TOKEN EN 3 PARTES
      // JWT formato: "header.payload.signature"
      final parts = token.split('.');
      if (parts.length != 3) {
        log('❌ Token JWT malformado - no tiene 3 partes');
        return null;
      }

      // 🎯 2. EXTRAER PAYLOAD (segunda parte)
      // El payload contiene toda la información del usuario
      final payload = parts[1];
      
      // 🔧 3. NORMALIZAR BASE64 (agregar padding si es necesario)
      // Base64 requiere longitud múltiplo de 4, completar con '='
      String normalizedPayload = payload;
      switch (payload.length % 4) {
        case 0:
          break; // Ya es múltiplo de 4
        case 2:
          normalizedPayload += '=='; // Agregar 2 caracteres
          break;
        case 3:
          normalizedPayload += '=';  // Agregar 1 carácter
          break;
        default:
          log('❌ Payload base64 inválido');
          return null;
      }

      // 🔓 4. DECODIFICAR DE BASE64 A BYTES
      final decodedBytes = base64Url.decode(normalizedPayload);
      
      // 📖 5. CONVERTIR BYTES A STRING UTF-8
      final decodedString = utf8.decode(decodedBytes);
      
      // 🔄 6. PARSEAR JSON STRING A MAP
      final Map<String, dynamic> decodedPayload = json.decode(decodedString);
       
      return decodedPayload;
    } catch (e) {
      log('❌ Error decodificando JWT: $e');
      return null;
    }
  }

  /// ⏰ VALIDACIÓN DE EXPIRACIÓN: ¿Ha expirado el token?
  /// 
  /// ¿Cómo funciona?
  /// 1. Decodifica el JWT para extraer payload
  /// 2. Lee el campo 'exp' (timestamp Unix de expiración)
  /// 3. Compara 'exp' con el tiempo actual
  /// 4. Retorna true si ya expiró, false si aún es válido
  /// 
  /// ¿Qué es el campo 'exp'?
  /// - Timestamp Unix: segundos desde 1 enero 1970
  /// - Ejemplo: 1755804619 = 21 enero 2025, 15:23:39
  /// - Estándar JWT: todos los servidores lo incluyen
  /// 
  /// ¿Por qué validar localmente?
  /// - No requiere internet ni llamadas al servidor
  /// - Instantáneo y confiable
  /// - Reduce carga en el backend
  bool isTokenExpired(String token) {
    try {
      // 🔍 1. DECODIFICAR TOKEN PARA OBTENER PAYLOAD
      final payload = decodeToken(token);
      if (payload == null) {
        log('❌ No se pudo decodificar el token para verificar expiración');
        return true; // ⚠️ Si no se puede decodificar, asumir que expiró
      }

      // 🎯 2. EXTRAER CAMPO 'EXP' (TIMESTAMP DE EXPIRACIÓN)
      final exp = payload['exp'];
      if (exp == null) {
        log('❌ Token no tiene campo exp');
        return true; // ⚠️ Sin 'exp', no se puede validar - asumir expirado
      }

      // 🕐 3. CONVERTIR TIMESTAMP A FECHA/HORA
      // 'exp' está en segundos, DateTime.fromMillisecondsSinceEpoch espera milisegundos
      final expirationTime = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      final currentTime = DateTime.now();
      
      // ⚖️ 4. COMPARAR TIEMPOS
      final isExpired = currentTime.isAfter(expirationTime);
      
      // 📊 5. LOGS INFORMATIVOS
      if (isExpired) {
        log('❌ Token EXPIRADO - Actual: ${currentTime.toIso8601String()}, Expira: ${expirationTime.toIso8601String()}');
      } else {
        final remainingTime = expirationTime.difference(currentTime);
        log('✅ Token VÁLIDO - Expira en: ${remainingTime.inMinutes} minutos, ${remainingTime.inSeconds % 60} segundos');
      }
      
      return isExpired;
    } catch (e) {
      log('❌ Error verificando expiración del token: $e');
      return true; // ⚠️ En caso de error, asumir que expiró (seguridad)
    }
  }

  /// 📋 EXTRACTOR DE INFORMACIÓN: Convierte JWT en objeto estructurado

  JwtTokenInfo? getTokenInfo(String token) {
    // 🔍 1. DECODIFICAR TOKEN
    final payload = decodeToken(token);
    if (payload == null) return null;

    try {
      // 🏗️ 2. CONSTRUIR OBJETO ESTRUCTURADO
      return JwtTokenInfo(
        role: payload['role'] ?? '',         // Rol del usuario
        subject: payload['sub'] ?? '',       // Identificador único
        issuedAt: payload['iat'] != null     // Fecha de creación
            ? DateTime.fromMillisecondsSinceEpoch(payload['iat'] * 1000)
            : null,
        expiresAt: payload['exp'] != null    // Fecha de expiración
            ? DateTime.fromMillisecondsSinceEpoch(payload['exp'] * 1000)
            : null,
      );
    } catch (e) {
      log('❌ Error creando TokenInfo: $e');
      return null;
    }
  }

  /// ⏱️ CALCULADORA DE TIEMPO: ¿Cuántos segundos quedan?

  int? getTokenRemainingTime(String token) {
    // 🔍 1. DECODIFICAR PARA OBTENER PAYLOAD
    final payload = decodeToken(token);
    if (payload == null) return null;

    // 🎯 2. EXTRAER TIMESTAMP DE EXPIRACIÓN
    final exp = payload['exp'];
    if (exp == null) return null;

    // 🕐 3. CONVERTIR A FECHA/HORA
    final expirationTime = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
    final currentTime = DateTime.now();
    
    // ⚠️ 4. VERIFICAR SI YA EXPIRÓ
    if (currentTime.isAfter(expirationTime)) {
      return 0; // Ya expiró - no quedan segundos
    }
    
    // ⏰ 5. CALCULAR DIFERENCIA EN SEGUNDOS
    // Esta es la magia: difference().inSeconds da el resultado exacto
    return expirationTime.difference(currentTime).inSeconds;
  }
}