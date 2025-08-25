class JwtTokenInfo {

  final String role;
  final String subject;
  final DateTime? issuedAt;
  final DateTime? expiresAt;

  JwtTokenInfo({
    required this.role,
    required this.subject,
    this.issuedAt,
    this.expiresAt,
  });

  /// 🔍 GETTER DE CONVENIENCIA: ¿Está expirado?
  /// Alternativa rápida a llamar JwtService.isTokenExpired()
  bool get isExpired {
    if (expiresAt == null) return true;
    return DateTime.now().isAfter(expiresAt!);
  }

  /// ⏱️ GETTER DE CONVENIENCIA: Tiempo restante como Duration
  /// Alternativa a JwtService.getTokenRemainingTime() pero en Duration
  Duration? get remainingTime {
    if (expiresAt == null) return null;
    final now = DateTime.now();
    if (now.isAfter(expiresAt!)) return Duration.zero;
    return expiresAt!.difference(now);
  }

  /// 📝 REPRESENTACIÓN STRING: Para debugging y logs
  @override
  String toString() {
    return 'JwtTokenInfo(role: $role, subject: $subject, issuedAt: $issuedAt, expiresAt: $expiresAt)';
  }
}