class LoginResponse {

  final String mensaje;
  final String token;
  final String nombre;

  LoginResponse({
    required this.mensaje,
    required this.token,
    required this.nombre,
  });

  /// 🏗️ FACTORY CONSTRUCTOR: Convierte JSON del servidor a objeto
  /// 
  /// ⚠️ IMPORTANTE: El token viene en campo "respuesta", no "token"
  /// Este es el formato específico de tu API backend
  /// 
  /// Valores por defecto:
  /// - mensaje: '' si no existe
  /// - token: '' si "respuesta" no existe  
  /// - nombre: 'Usuario' si no existe
  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      mensaje: json['mensaje'] ?? '',
      token: json['respuesta'] ?? '',        // ⚠️ API usa "respuesta" para token
      nombre: json['nombre'] ?? 'Usuario',
    );
  }
}
