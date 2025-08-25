# Flutter Authentication App

## 📋 Descripción General

Una aplicación Flutter completa con sistema de autenticación robusto que incluye login, logout, validación automática de tokens y gestión de estado global usando BLoC pattern.

## 🏗️ Arquitectura del Sistema

### Patrón de Arquitectura: **BLoC (Business Logic Component)**
- **Separación de responsabilidades**: UI, lógica de negocio y datos
- **Estado global**: Gestión centralizada de autenticación
- **Reactive programming**: Streams para cambios de estado
- **Testeable**: Lógica de negocio separada de la UI

## 📁 Estructura de Archivos

```
lib/
├── core/                           # Funcionalidades centrales
│   ├── auth/                       # Sistema de autenticación
│   │   ├── auth_bloc.dart          # Lógica de negocio de autenticación
│   │   ├── auth_event.dart         # Eventos de autenticación
│   │   ├── auth_state.dart         # Estados de autenticación
│   │   └── global_auth_wrapper.dart # Wrapper global para validación JWT automática
│   ├── presentation/               # Páginas principales
│   │   └── pages/
│   │       └── home_page.dart      # Página principal con validación automática
│   ├── router/                     # Navegación
│   │   └── app_router.dart         # Configuración de rutas
│   ├── services/                   # Servicios externos
│   │   ├── auth_service.dart       # Comunicación con API de autenticación
│   │   └── jwt_service.dart        # Servicio para decodificar y validar JWT
│   └── theme/                      # Temas y estilos
│       └── app_theme.dart          # Configuración de tema
├── features/                       # Características específicas
│   ├── auth/                       # Módulo de autenticación
│   │   └── presentation/
│   │       └── pages/
│   │           └── login_page.dart # Pantalla de inicio de sesión
│   └── counter/                    # Ejemplo de feature
└── main.dart                       # Punto de entrada de la aplicación
```

## 🔐 Sistema de Autenticación

### Componentes Principales

#### 1. **AuthService** (`lib/core/services/auth_service.dart`)
**Responsabilidad**: Comunicación con la API de autenticación

**Funciones principales**:
- `login()`: Autenticación de usuario
- `logout()`: Cierre de sesión  
- `validateToken()`: Validación JWT local usando JwtService

**Endpoints utilizados**:
```dart
- POST /api/ms-autenticacion/api/auth/login
- POST /api/ms-autenticacion/api/auth/logout  
# Ya NO se usa validate-token - ahora es validación JWT local
```

**Ejemplo de uso**:
```dart
final response = await AuthService().login(
  cedula: "0504110438",
  password: "123456789"
);
```

#### 2. **AuthBloc** (`lib/core/auth/auth_bloc.dart`)
**Responsabilidad**: Gestión del estado global de autenticación

**Estados manejados**:
- `AuthInitial`: Estado inicial
- `AuthLoading`: Procesando operación
- `AuthAuthenticated`: Usuario autenticado (contiene: cedula, token, nombre)
- `AuthUnauthenticated`: Usuario no autenticado
- `AuthTokenExpired`: Token expirado (logout automático)
- `AuthError`: Error en operación

**Eventos que procesa**:
- `AuthLoginRequested`: Solicitud de login
- `AuthLogoutRequested`: Solicitud de logout
- `AuthTokenValidationRequested`: Validación de token

#### 3. **AuthEvents** (`lib/core/auth/auth_event.dart`)
**Responsabilidad**: Definición de eventos del sistema

```dart
// Login con credenciales
AuthLoginRequested(cedula: "0504110438", password: "123456789")

// Logout manual
AuthLogoutRequested()

// Validación de token
AuthTokenValidationRequested()
```

#### 4. **AuthStates** (`lib/core/auth/auth_state.dart`)
**Responsabilidad**: Definición de estados del sistema

```dart
// Usuario autenticado con datos
AuthAuthenticated(
  cedula: "0504110438",
  token: "eyJhbGc...",
  nombre: "Juan Pérez"
)

// Token expirado - logout automático
AuthTokenExpired()
```

#### 5. **JwtService** (`lib/core/services/jwt_service.dart`) 🆕
**Responsabilidad**: Decodificación y validación local de JWT tokens

**Funciones principales**:
- `decodeToken()`: Decodifica JWT y extrae payload JSON
- `isTokenExpired()`: Verifica si token expiró basado en campo `exp`
- `getTokenInfo()`: Obtiene información detallada del token
- `getTokenRemainingTime()`: Calcula segundos restantes antes de expiración

**Ejemplo de uso**:
```dart
final jwtService = JwtService();
final remainingSeconds = jwtService.getTokenRemainingTime(token);
// remainingSeconds: 3600 (1 hora restante)

final isExpired = jwtService.isTokenExpired(token);
// isExpired: false (token aún válido)
```

#### 6. **GlobalAuthWrapper** (`lib/core/auth/global_auth_wrapper.dart`) 🆕
**Responsabilidad**: Validación automática de JWT basada en tiempo exacto de expiración

**Funcionalidades**:
- **Timer preciso**: Calcula tiempo exacto hasta expiración del JWT
- **Validación automática**: Se ejecuta justo cuando el token expira
- **Gestión de estado**: Escucha cambios de autenticación y resetea timers
- **Logout automático**: Redirige al login cuando detecta token expirado

**Flujo de timer inteligente**:
```dart
// 1. Usuario hace login con JWT
// 2. JWT contiene: {"exp": 1755804619} (timestamp de expiración)  
// 3. Sistema calcula: "Token expira en 3600 segundos"
// 4. Timer se configura para 3600 segundos exactos
// 5. Cuando expire → Automáticamente valida y redirige
```

## 🖥️ Componentes de UI

### 1. **LoginPage** (`lib/features/auth/presentation/pages/login_page.dart`)
**Responsabilidad**: Interfaz de inicio de sesión

**Funcionalidades**:
- Formulario de login con validación
- Campos: Cédula (10 dígitos) y Contraseña
- Estados de carga y error
- Redirección automática tras login exitoso

**Validaciones implementadas**:
- Cédula: Requerida, 10 dígitos exactos
- Contraseña: Requerida

**Flujo de navegación**:
```
LoginPage → (login exitoso) → HomePage
```

### 2. **HomePage** (`lib/core/presentation/pages/home_page.dart`)
**Responsabilidad**: Página principal con validación automática de token

**Funcionalidades principales**:
- **Información de usuario**: Muestra nombre y cédula del usuario autenticado  
- **Controles manuales**: Botones para logout manual y validación de token
- **Integración con GlobalAuthWrapper**: Se beneficia de validación automática JWT

**Botones disponibles**:
- 🛡️ **Validar Token**: Verifica manualmente si el token es válido
- ℹ️ **Info**: Muestra en consola el estado actual (nombre, cédula, token)
- 👤 **Perfil**: Navega a página de perfil
- ⚙️ **Configuraciones**: Navega a configuraciones
- 🚪 **Logout**: Cierre de sesión manual

**Integración con GlobalAuthWrapper**: 
La validación automática ahora está centralizada en `GlobalAuthWrapper` que maneja toda la app, no solo HomePage.

## 🔄 Flujos del Sistema

### 1. **Flujo de Login**
```
Usuario ingresa credenciales → LoginPage valida formulario → 
AuthBloc recibe AuthLoginRequested → AuthService.login() llama API →
¿Login exitoso? → SÍ: Estado AuthAuthenticated → Redirección a HomePage
               → NO: Estado AuthError → Mostrar mensaje de error
```

### 2. **Flujo de Validación Automática JWT** 🆕
```
1. Usuario hace login → JWT token recibido con campo 'exp'
2. GlobalAuthWrapper extrae 'exp' del JWT → Calcula tiempo exacto de expiración  
3. Timer se configura para ejecutarse justo cuando expire el token
4. Al expirar → AuthTokenValidationRequested → JwtService.isTokenExpired()
5. JwtService decodifica JWT localmente → Compara timestamp actual vs 'exp'
6. Si expiró → Estado AuthTokenExpired → Router detecta expiración →
   Limpieza de estado → Redirección automática a LoginPage
```

**Logs del nuevo flujo**:
```
🌐 Token expira exactamente a las: 2025-01-21 15:23:39.000
⏰ Configurando timer para validación en 3600 segundos
⚠️ Timer de expiración ejecutado - validando token
🔍 Decodificando JWT token: eyJhbGciOiJIUzI1NiJ9...
❌ Token EXPIRADO - Actual: 2025-01-21T15:23:40, Expira: 2025-01-21T15:23:39
⚠️ TOKEN JWT EXPIRADO - Cerrando sesión automáticamente
```

### 3. **Flujo de Logout Manual**
```
Usuario hace clic en Logout → AuthLogoutRequested →
AuthService.logout() con token → API invalida token →
Estado AuthUnauthenticated → HomePage detecta cambio →
Redirección a LoginPage
```

## 🔍 Debug y Logging

### Sistema de Logging Implementado
El sistema incluye logging comprensivo para facilitar el debugging:

#### Logs de Login:
```
🔐 Iniciando login para cédula: 0504110438
📥 Respuesta del servidor: {"mensaje": "Inicio de sesión exitoso", "respuesta": "eyJhbGc...", "nombre": "Juan Pérez"}
✅ Login exitoso
👤 Nombre: Juan Pérez
🔑 Token: eyJhbGciOiJIUzI1NiJ9...
🔄 Estado actualizado en AuthBloc:
👤 Nombre: Juan Pérez
🆔 Cédula: 0504110438
🔑 Token: eyJhbGciOiJIUzI1NiJ9...
```

#### Logs de Validación:
```
⏰ Ejecutando validación periódica de token
🔍 Validando token para usuario: Juan Pérez
✅ Token válido - Respuesta: {valid: true}
✅ Token válido para Juan Pérez
```

#### Logs de Token Expirado:
```
❌ Token inválido - Status: 401
⚠️ TOKEN EXPIRADO O INVÁLIDO - Cerrando sesión automáticamente
🧹 Limpiando estado global por token inválido...
❌ Cédula eliminada del estado: 0504110438
❌ Token eliminado del estado
❌ Nombre eliminado del estado: Juan Pérez
✅ Estado cambiado a AuthTokenExpired
⚠️ TOKEN EXPIRADO - Sesión automáticamente cerrada
🔄 Redirigiendo a login por token inválido...
```

## 📡 Configuración de API

### Base URL
```dart
baseUrl: 'http://192.168.1.90:8000/api/ms-autenticacion/api'
```

### Endpoints

#### 1. **Login**
- **URL**: `POST /auth/login`
- **Body**:
```json
{
  "cedula": "0504110438",
  "password": "123456789"
}
```
- **Respuesta exitosa**:
```json
{
  "mensaje": "Inicio de sesión exitoso",
  "respuesta": "eyJhbGciOiJIUzI1NiJ9...",
  "nombre": "Juan Pérez"
}
```

#### 2. **Logout**
- **URL**: `POST /auth/logout`
- **Headers**: `Authorization: Bearer {token}`
- **Respuesta**: Status 200 OK

#### 3. **Validar Token**
- **URL**: `POST /auth/validate-token`
- **Headers**: `Authorization: Bearer {token}`
- **Respuesta válida**: Status 200 OK
- **Respuesta inválida**: Status 401/403

## 🚀 Configuración e Instalación

### Dependencias principales:
```yaml
dependencies:
  flutter_bloc: ^8.1.3          # Gestión de estado
  equatable: ^2.0.5             # Comparación de objetos  
  go_router: ^14.2.0            # Navegación
  dio: ^5.3.2                   # Cliente HTTP
  dart_jsonwebtoken: ^2.12.2    # Decodificación JWT local 🆕
```

### Comandos de instalación:
```bash
flutter pub get
flutter run
```

## 🧪 Testing

### Cómo probar el sistema:

#### 1. **Test de Login**:
- Credenciales válidas: Cédula: `0504110438`, Password: `123456789`
- Verifica redirección a HomePage
- Observa logs en consola

#### 2. **Test de Validación Automática**:
- Espera 1 minuto después del login
- Observa logs de validación automática
- Usa botón 🛡️ para validación manual

#### 3. **Test de Token Expirado**:
- Simula token inválido en servidor
- Observa logout automático
- Verifica mensaje naranja de expiración

#### 4. **Test de Logout Manual**:
- Usa botón 🚪 para logout
- Verifica limpieza de estado
- Confirma redirección a login

### Botones de Debug:
- **ℹ️ Info**: Muestra estado actual en consola y snackbar
- **🛡️ Validar**: Ejecuta validación manual de token

## 📱 Estados de UI

### Indicadores visuales:
- **Loading**: Spinner durante operaciones
- **Error**: Snackbar rojo para errores
- **Éxito**: Snackbar verde para operaciones exitosas  
- **Token Expirado**: Snackbar naranja con mensaje específico

### Navegación:
- **Inicial**: `/login` (LoginPage)
- **Autenticado**: `/` (HomePage)
- **Auto-redirect**: Automático basado en estado de autenticación

## 🔒 Seguridad

### Medidas implementadas:
1. **Validación JWT precisa**: Basada en tiempo exacto de expiración (`exp`) 🆕
2. **Decodificación local**: Sin llamadas a servidor para validar tokens 🆕  
3. **Logout automático**: En caso de token expirado
4. **Headers de autorización**: Bearer token en requests protegidos
5. **Limpieza de estado**: Eliminación completa de datos sensibles
6. **Logs seguros**: Token truncado en logs (primeros 20 caracteres)
7. **Timer inteligente**: Se ejecuta solo cuando necesario, no cada minuto 🆕

### Manejo de errores:
- **Network errors**: Mantiene sesión actual
- **401/403 errors**: Logout automático
- **Timeout errors**: Mensaje descriptivo al usuario

## 🎯 Características Principales

✅ **Autenticación completa** con API backend  
✅ **Gestión de estado global** con BLoC  
✅ **Validación JWT automática** precisa por tiempo de expiración 🆕  
✅ **Decodificación JWT local** sin dependencias del servidor 🆕  
✅ **Timer inteligente** que se ejecuta solo cuando expira 🆕  
✅ **Logout automático** por expiración exacta  
✅ **Logging comprensivo** para debugging  
✅ **UI responsiva** con estados de carga  
✅ **Navegación automática** basada en estado  
✅ **Manejo robusto de errores**  
✅ **Seguridad implementada** en todas las capas  

## 📞 Soporte

Para debugging, revisa los logs en consola que muestran todo el flujo de autenticación con emojis descriptivos para fácil identificación de cada paso del proceso.
