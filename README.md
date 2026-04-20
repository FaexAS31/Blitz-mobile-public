# Blitz Mobile

App móvil de Blitz (SquadUp): matching social por grupos con sesiones Blitz cronometradas.

## Stack

- **Flutter** (Dart, SDK ^3.10.8) para la app nativa iOS + Android.
- **Riverpod** para manejo de estado.
- **go_router** para navegación con shell de 5 tabs.
- **Dio** como cliente HTTP contra el backend Django.
- **Firebase**: Auth (login), Storage (fotos), Messaging (push), Crashlytics y Analytics.
- **web_socket_channel** para chat y coordinación en tiempo real.
- **Isar** como base local para cache offline.
- **flutter_map** + **geolocator** para el heat map y ubicación.
- **just_audio** + **record** para mensajes de voz.
- **local_auth** para Face ID / Touch ID.
- **google_fonts** + **lucide_icons** para tipografía e iconos.

## Correr en local

```bash
flutter pub get
flutter run
```

Necesita el backend corriendo (ver repo principal) y los archivos de Firebase (`google-services.json`, `GoogleService-Info.plist`) que no están incluidos aquí por ser credenciales.
