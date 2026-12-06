# With Time

Aplicación móvil desarrollada en **Flutter** y **Dart** orientada a la gestión personal del tiempo, que reúne alarmas programables con tonos personalizados, calendario con eventos recurrentes y festivos oficiales, y vista de ubicación/mapa.

---

## Qué es

**With Time** es una aplicación móvil construida con **Flutter**, **Dart**, **Android Alarm Manager**, **Flutter Local Notifications**, **Audioplayers** y **TableCalendar**.

La aplicación integra en una sola interfaz los módulos principales de organización diaria: gestión de alarmas con selección o importación de tonos y vista previa, calendario interactivo con eventos locales y repeticiones combinado con días festivos oficiales, y navegación hacia la pantalla de mapa/ubicación.

---

## Por qué

Al organizar rutinas, horarios y actividades cotidianas suele ocurrir que:

1. **Alarmas y recordatorios separados:** Se requiere configurar alarmas rápidas o recurrentes, elegir tonos propios o predeterminados y contar con avisos claros sin depender de configuraciones dispersas.
2. **Eventos sin recurrencia o sin contexto de fechas:** Al agendar actividades o eventos en el calendario, es útil poder definir rangos de fechas, repeticiones y consultar fechas festivas en una misma vista.
3. **Flujo sencillo y directo:** Se necesita una aplicación móvil ligera que almacene la información localmente de forma rápida y permita compilar o instalar un `.apk` en dispositivos Android sin complicaciones.

**With Time** reúne estas funciones en una aplicación estructurada por pestañas (`Alarma`, `Calendario` y `Mapa`) con persistencia local y soporte para compilación en Android.

---

## Módulos principales

### 1. Módulo de Alarma (`HomeScreen` y `_AlarmHomeTab`):
- Creación, edición, activación/desactivación y eliminación de alarmas con hora en formato de 12 horas (`a. m.` / `p. m.`), selección manual o por deslizamiento, etiqueta y días de repetición.
- Selección de tonos predeterminados (`Tono 1`, `Tono 2`) e importación de audios personalizados desde el dispositivo (`mp3`, `wav`, `ogg`, `m4a`, `aac`, `flac`) con vista previa y reproducción en bucle.
- Programación nativa mediante `AndroidAlarmManager` y canal de notificaciones de máxima prioridad para alarmas (`with_time_alarms_channel`), además de opciones para posponer o detener.

### 2. Módulo de Calendario (`CalendarScreen`):
- Calendario mensual interactivo en español (`es_ES`) con `TableCalendar` y marcadores visuales por día.
- Persistencia local de eventos (`EventoLocalModel`) en `SharedPreferences` (`eventos_calendario`) con soporte para crear, editar y eliminar eventos, rangos de fechas (`Desde` / `Hasta`), `Todo el dia`, repeticiones (`Nunca`, `Todos los dias`, `Cada semana`, `Cada mes`, `Cada ano`) y recordatorios.
- Consulta de días festivos oficiales de México 2026 desde la API pública (`[https://date.nager.at/api/v3/PublicHolidays/2026/MX](https://date.nager.at/api/v3/PublicHolidays/2026/MX)`) integrados al calendario.

### 3. Navegación y Ubicación (`UbicacionScreen` y `LoginScreen`):
- Pantalla inicial de acceso (`LoginScreen`) y navegación principal inferior con tres pestañas: **Alarma**, **Calendario** y **Mapa** (`UbicacionScreen`).

---

## Requisitos previos

### Para instalar y utilizar la aplicación
- **Android:** Dispositivo con Android 8.0 (API 26) o superior, espacio disponible y permiso habilitado para instalar aplicaciones desde orígenes desconocidos si se instala mediante `.apk`.
- **iOS:** *No aplica en esta entrega / entorno actual* (la distribución configurada está enfocada en Android; para compilar o ejecutar en iOS se requiere un equipo con macOS y Xcode configurados).

### Para desarrollar y compilar localmente
- **Flutter SDK** y **Dart** instalados y configurados en las variables de entorno (`PATH`).
- **Git** instalado y configurado.
- **Android Studio** y **Android SDK** (para emulador Android o compilación del archivo `.apk`).
- **Java JDK** configurado para compilaciones Android con Gradle.

---

## Pila tecnológica

| Capa | Tecnología / Librería | Versión / Detalle | Propósito |
| :--- | :--- | :--- | :--- |
| Framework móvil | Flutter + Dart | SDK estable de Flutter | Desarrollo de interfaz y lógica de aplicación |
| Alarmas en segundo plano | `android_alarm_manager_plus` | Programación exacta / `oneShotAt` | Disparo y reprogramación de alarmas nativas en Android |
| Notificaciones y zonas horarias | `flutter_local_notifications` + `timezone` | Canales de alarma y calendario | Notificaciones locales programadas y manejo de huso horario |
| Reproducción de audio | `audioplayers` | `AssetSource` y `DeviceFileSource` | Reproducción de tonos predeterminados, personalizados y vistas previas |
| Selección y archivos | `file_selector` + `path_provider` | Almacenamiento local de audios | Importación de archivos de audio y ruta de documentos de la app |
| Calendario y red | `table_calendar` + `http` + `intl` | Formato `es_ES` y API REST | Calendario interactivo, formato de fechas y consulta de festivos |
| Persistencia local | `shared_preferences` | Almacenamiento clave-valor / JSON | Guardado local de alarmas, tonos personalizados y eventos |
| Ícono de aplicación | `flutter_launcher_icons` | Generación de recursos nativos | Reemplazo del ícono por defecto con el logo de **With Time** |

---

## Cómo desarrollar

### 1. Clonar el repositorio e instalar dependencias
```bash
git clone https://github.com/Yzimesuici/app_proyectos
cd with_time_final
flutter pub get
```

### 2. Verificar recursos e íconos
Asegúrate de contar con los archivos de audio en `assets/sounds/` (por ejemplo `tono_1.mp3` y `tono_2.mp3`) y el ícono configurado en `pubspec.yaml` (`flutter_launcher_icons`).

Si modificas el ícono de la app, regenera los recursos nativos con:

```bash
dart run flutter_launcher_icons
```

### 3. Iniciar el entorno de desarrollo y compilar APK
```bash
flutter run
```

Conecta un dispositivo Android con depuración USB o inicia un emulador desde Android Studio para probar en tiempo real.

Para generar el archivo instalable de Android (`.apk`):

```bash
flutter build apk --release
```

---

## Estructura del proyecto

```text
with_time_final/
├── android/                        # Configuración y recursos nativos de Android
├── assets/                         # Recursos multimedia, sonidos e ícono de la app
├── ios/                            # Proyecto base de iOS (no aplica en esta entrega)
├── lib/
│   ├── main.dart                   # Punto de entrada, canales de notificación y callback de alarma
│   ├── models/
│   │   └── festivo_model.dart      # Modelo para días festivos obtenidos de la API
│   └── screens/
│       ├── login_screen.dart       # Pantalla inicial de acceso
│       ├── home_screen.dart        # Navegación principal y módulo de alarmas
│       ├── calendar_screen.dart    # Calendario, eventos locales y repeticiones
│       └── ubicacion_screen.dart   # Pantalla de mapa / ubicación
├── pubspec.yaml                    # Dependencias, assets y configuración de íconos
└── README.md                       # Documentación general del proyecto
```

---

## Cómo instalar

### Android (compilación local o APK)
Desde la raíz de `with_time_final`, genera el APK con:

```bash
flutter build apk --release
```

1. Ubica el archivo generado en `build/app/outputs/flutter-apk/app-release.apk` (o adjúntalo en la sección de **Lanzamientos / Releases** del repositorio).
2. Copia o descarga el archivo `.apk` en tu dispositivo Android y ábrelo desde el gestor de archivos o notificaciones.
3. Si el sistema lo solicita, habilita **Instalar aplicaciones desconocidas** y confirma la instalación.

### iOS
**No aplica en esta entrega:** El proyecto se desarrolló y probó en entorno Android/Windows, y actualmente no se distribuye archivo `.ipa` ni compilación firmada para iOS. Si se desea compilar en el futuro, se requiere un equipo con **macOS** y **Xcode** configurados (`cd ios && pod install` y `flutter build ios`).