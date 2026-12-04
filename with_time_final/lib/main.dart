import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'screens/login_screen.dart';

const String kUiPortName = 'with_time_ui_port';
const String kBgPortName = 'with_time_bg_port';

final FlutterLocalNotificationsPlugin localNotificationsPlugin =
FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel _alarmChannel = AndroidNotificationChannel(
  'with_time_alarms_channel',
  'Alarmas de With Time',
  description: 'Canal de máxima prioridad para alarmas programadas',
  importance: Importance.max,
  playSound: true,
);

const AndroidNotificationChannel _calendarChannel = AndroidNotificationChannel(
  'with_time_calendar_channel',
  'Recordatorios de Calendario',
  description: 'Notificaciones programadas de eventos y calendarios',
  importance: Importance.high,
  playSound: true,
);

Future<void> initNotificationsAndTimezone() async {
  tz.initializeTimeZones();
  try {
    final String timeZoneName = DateTime.now().timeZoneName;
    if (timeZoneName == 'CST' || timeZoneName == 'CDT') {
      tz.setLocalLocation(tz.getLocation('America/Matamoros'));
    } else {
      tz.setLocalLocation(tz.local);
    }
  } catch (_) {
    tz.setLocalLocation(tz.getLocation('America/Mexico_City'));
  }

  const AndroidInitializationSettings androidSettings =
  AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings = InitializationSettings(
    android: androidSettings,
  );

  await localNotificationsPlugin.initialize(initSettings);

  final androidPlugin = localNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  if (androidPlugin != null) {
    await androidPlugin.requestNotificationsPermission();
    await androidPlugin.requestExactAlarmsPermission();
    await androidPlugin.createNotificationChannel(_alarmChannel);
    await androidPlugin.createNotificationChannel(_calendarChannel);
  }
}

Future<void> scheduleCalendarNotification({
  required int id,
  required String title,
  required String body,
  required DateTime scheduledDate,
}) async {
  if (!scheduledDate.isAfter(DateTime.now())) return;

  final tz.TZDateTime tzDate = tz.TZDateTime.from(scheduledDate, tz.local);

  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'with_time_calendar_channel',
    'Recordatorios de Calendario',
    channelDescription: 'Notificaciones programadas de eventos y calendarios',
    importance: Importance.high,
    priority: Priority.high,
  );

  Future<void> programar(AndroidScheduleMode modo) {
    return localNotificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      tzDate,
      const NotificationDetails(android: androidDetails),
      androidScheduleMode: modo,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  try {
    await programar(AndroidScheduleMode.exactAllowWhileIdle);
  } on PlatformException catch (_) {
    // Sin permiso de alarmas exactas: se programa de forma aproximada
    await programar(AndroidScheduleMode.inexactAllowWhileIdle);
  }
}

Future<void> cancelCalendarNotification(int id) async {
  await localNotificationsPlugin.cancel(id);
}

@pragma('vm:entry-point')
Future<void> withTimeAlarmCallback(int alarmIntId) async {
  WidgetsFlutterBinding.ensureInitialized();

  const AndroidInitializationSettings androidSettings =
  AndroidInitializationSettings('@mipmap/ic_launcher');
  await localNotificationsPlugin.initialize(
    const InitializationSettings(android: androidSettings),
  );

  final prefs = await SharedPreferences.getInstance();
  final String? alarmsRaw = prefs.getString('with_time_alarms_v1');

  String etiqueta = 'Alarma';
  String horaTexto = '';
  String tonoRuta = 'sounds/tono_1.mp3';
  bool esPersonalizado = false;
  bool vibrar = true;
  bool concentracion = false;
  String alarmStringId = alarmIntId.toString();

  if (alarmsRaw != null && alarmsRaw.isNotEmpty) {
    try {
      final List<dynamic> decoded = jsonDecode(alarmsRaw) as List<dynamic>;
      for (final raw in decoded) {
        final Map<String, dynamic> map = Map<String, dynamic>.from(raw as Map);
        final String idStr = (map['id'] ?? '').toString();
        final int computedIntId = idStr.hashCode.abs() % 2147483647;
        if (computedIntId == alarmIntId || idStr == alarmStringId) {
          alarmStringId = idStr;
          etiqueta = (map['etiqueta'] ?? 'Alarma').toString();
          vibrar = map['vibrar'] != false;
          concentracion = map['concentracion'] == true;
          final int h12 = (map['hora12'] as num?)?.toInt() ?? 7;
          final int min = (map['minuto'] as num?)?.toInt() ?? 0;
          final bool pm = map['esPm'] == true;
          horaTexto =
          '${h12.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')} ${pm ? 'p. m.' : 'a. m.'}';

          final String tonoId = (map['tonoId'] ?? 'tono_1').toString();
          if (tonoId == 'tono_2') {
            tonoRuta = 'sounds/tono_2.mp3';
            esPersonalizado = false;
          } else if (tonoId.startsWith('custom_')) {
            final String? customRaw = prefs.getString('with_time_custom_sounds_v1');
            if (customRaw != null && customRaw.isNotEmpty) {
              final List<dynamic> customList = jsonDecode(customRaw) as List<dynamic>;
              for (final c in customList) {
                final cMap = Map<String, dynamic>.from(c as Map);
                if ((cMap['id'] ?? '').toString() == tonoId) {
                  final String ruta = (cMap['ruta'] ?? '').toString();
                  if (ruta.isNotEmpty && await File(ruta).exists()) {
                    tonoRuta = ruta;
                    esPersonalizado = true;
                  }
                  break;
                }
              }
            }
          }

          if (map['unaSolaVez'] == true) {
            map['activa'] = false;
            await prefs.setString('with_time_alarms_v1', jsonEncode(decoded));
          }
          break;
        }
      }
    } catch (e) {
      debugPrint('Callback alarma: error leyendo datos: $e');
    }
  }

  // App en primer plano: la UI se encarga del sonido y de la notificación.
  final SendPort? uiPort = IsolateNameServer.lookupPortByName(kUiPortName);
  if (uiPort != null) {
    uiPort.send(alarmStringId);
    return;
  }

  await prefs.setString('with_time_triggered_alarm_id', alarmStringId);

  const AndroidNotificationDetails alarmAndroidDetails = AndroidNotificationDetails(
    'with_time_alarms_channel',
    'Alarmas de With Time',
    channelDescription: 'Canal de máxima prioridad para alarmas programadas',
    importance: Importance.max,
    priority: Priority.max,
    category: AndroidNotificationCategory.alarm,
    fullScreenIntent: true,
    visibility: NotificationVisibility.public,
    playSound: true,
  );

  await localNotificationsPlugin.show(
    alarmIntId,
    horaTexto.isEmpty ? etiqueta : '$etiqueta • $horaTexto',
    'Toca para abrir With Time y detener o posponer',
    const NotificationDetails(android: alarmAndroidDetails),
  );

  final ReceivePort stopPort = ReceivePort();
  final Completer<void> stopped = Completer<void>();
  IsolateNameServer.removePortNameMapping(kBgPortName);
  IsolateNameServer.registerPortWithName(stopPort.sendPort, kBgPortName);
  stopPort.listen((_) {
    if (!stopped.isCompleted) stopped.complete();
  });

  final AudioPlayer bgPlayer = AudioPlayer();
  try {
    await bgPlayer.setReleaseMode(ReleaseMode.loop);
    await bgPlayer.setVolume(concentracion ? 0.55 : 1.0);
    if (esPersonalizado) {
      await bgPlayer.play(DeviceFileSource(tonoRuta));
    } else {
      await bgPlayer.play(AssetSource(tonoRuta));
    }
    if (vibrar) {
      HapticFeedback.heavyImpact();
    }
    await Future.any<void>([
      Future<void>.delayed(const Duration(seconds: 45)),
      stopped.future,
    ]);
  } catch (_) {
    SystemSound.play(SystemSoundType.alert);
  } finally {
    try {
      await bgPlayer.stop();
      await bgPlayer.dispose();
    } catch (_) {}
    IsolateNameServer.removePortNameMapping(kBgPortName);
    stopPort.close();
  }
}

void enableEdgeToEdgeSystemUI({required Color backgroundColor}) {
  final double luminance = backgroundColor.computeLuminance();
  final bool isDarkBg = luminance < 0.35;

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness:
      isDarkBg ? Brightness.light : Brightness.dark,
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDarkBg ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDarkBg ? Brightness.dark : Brightness.light,
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  enableEdgeToEdgeSystemUI(backgroundColor: const Color(0xFFFAF3EA));
  await AndroidAlarmManager.initialize();
  await initNotificationsAndTimezone();
  runApp(const WithTimeApp());
}

class WithTimeApp extends StatelessWidget {
  const WithTimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'With Time',
      debugShowCheckedModeBanner: false,
      locale: const Locale('es', 'ES'),
      supportedLocales: const [
        Locale('es', 'ES'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}
