# Verificación de la adaptación iOS

**Estado:** proyecto fuente listo para generar en Xcode; **IPA no compilada**.

## Confirmado en este entorno

- Compilación y ejecución (`swiftc`) de `Models.swift` + `Tests/LogicTests.swift` en Swift para Linux: **PASS**.
- Pruebas incluidas: decodificación JSON de la API, caché con cambios pendientes, idempotencia visual, completar/desmarcar, comentar/borrar, eliminar y filtros de fecha.
- Análisis sintáctico de todos los archivos `.swift` (`swiftc -frontend -parse`): **PASS**.
- `project.yml` de XcodeGen: parseable y target iOS identificable: **PASS**.
- Integridad de icono iOS 1024x1024 RGB, estructura de recursos, identidad Kar fija, URL `/exec`, almacenamiento Keychain, recordatorios UNCalendarNotificationTrigger: **PASS de estructura**.
- Archivo de clave de usuario: **no se incluye**.

## Pendiente de probar en Mac y iPhone

- Generación de `.xcodeproj`, compilación con SDK iOS y firma.
- API en tiempo real con clave personal de Kar (no disponible en el proyecto).
- Notificaciones recurrentes, permisos, pantallas pequeñas y comportamiento real en segundo plano.
- Sincronización Juan Android ↔ Kar iOS.
- Revisión de accesibilidad y batería de la lluvia animada.

## Compilación inicial recomendada

1. Mac + Xcode, XcodeGen.
2. `xcodegen generate --spec project.yml`.
3. Abrir `ChecklistKar.xcodeproj`, configurar la cuenta Apple, conectar el iPhone, pulsar Run.
4. Revisar problemas concretos si Xcode informa advertencias o errores.
5. Introducir enlace personal de **Kar**, nunca la clave de Juan.

Nota: para dos dispositivos de distintos sistemas operativos **no se necesita modificar la API actual**, pero ambos deberán poder conectarse al mismo Google Apps Script mediante internet.
