# Checklist para Kar — iPhone v1.2.3

**Proyecto fuente nativo para iOS (SwiftUI).** Es compatible en datos con las APK Android de Juan/Kar. **No es una IPA compilada**. Este entorno no dispone de Xcode ni de firma de Apple; las comprobaciones locales NO prueban la compilación en iPhone.

## Características incluidas

- Identidad FIJA «Kar» (la pantalla muestra el nombre Karla).
- Usa **la misma API Apps Script `/exec`** que el Android de Juan, sin modificar la planilla ni `ApiAPK.gs`.
- La clave personal de Kar **no está incluida**: al iniciar se ingresa manualmente; validada por la API y protegida con **Keychain** (`ThisDeviceOnly`). No ingreses la clave de Juan.
- Tareas compartidas: crear, completar/desmarcar, eliminar; comentarios por autor, borrado sólo de comentarios propios; historial de actividad del servidor.
- Copia local con **cola de cambios**. Se conservan operaciones offline; se envían en orden al reabrir/usar la app con internet. El ID de operación hace idempotente el reintento de cambios frente al servidor.
- Filtros locales: todas/no finalizadas/finalizadas, hoy, ayer, últimos 7 días, este mes, día y rango por fecha de creación, combinables.
- Estética azul oscuro (`#0E1D2D`, `#163A4D`), paneles 70% opacos, texto claro y neón cian mínimo; lluvia animada, desactivable y respetuosa con Reducir movimiento.
- Ícono de corazón, recuperado de los recursos originales del Android.
- Recordatorios locales **por tarea**, en este iPhone: una vez, cada hora, cada día, cada semana. Cada persona controla sus propios avisos. No hay notificaciones por comentarios.

## Antes de instalar: se necesita Mac

**No se puede convertir una APK a IPA en Windows.** La aplicación se compila y firma con **Xcode en macOS**.

1. Copiá el ZIP a una Mac y descomprimilo.
2. Instalá [Xcode](https://developer.apple.com/xcode/) y las herramientas de línea de comandos.
3. Instalá [XcodeGen](https://github.com/yonaskolb/XcodeGen) (por ejemplo `brew install xcodegen`, si Homebrew ya está instalado).
4. Abrí Terminal en esta carpeta, ejecutá `xcodegen generate --spec project.yml` (o hacé doble clic en `ABRIR_EN_MAC.command`).
5. Abrí `ChecklistKar.xcodeproj`, seleccioná **TARGETS → ChecklistKar → Signing & Capabilities → Automatically manage signing** y tu equipo de Apple.
6. Conectá el iPhone de Kar, habilitá **Developer Mode** si Xcode lo solicita y elegilo como destino. Pulsá **Run**.
7. Cuando abra, pegá **sólo el enlace personal de Kar** `/exec?k=...` o sus 64 caracteres. No lo incorpores al repositorio ni lo compartas.

**Instalación permanente:** con la cuenta gratuita Personal Team, Apple limita la validez del aprovisionamiento a **7 días** y hay que volver a instalar regularmente. Para distribuir una versión ad hoc a su iPhone sin ciclos semanales, se necesita inscripción en Apple Developer Program, registrar su dispositivo y firmar un `.ipa` con perfil ad hoc. Otra opción para pruebas es TestFlight, sujeto a sus requisitos. Una IPA sin firma válida no se instala en un iPhone normal.

## Comprobaciones en Windows o Mac

```bash
python3 COMPROBAR_CODIGO.py
# En una Mac, además: abrir proyecto en Xcode y compilar el destino iPhone.
```

Si tenés Swift instalado para pruebas de lógica (este comando corre en Linux o Mac con `swiftc`):

```bash
swiftc Sources/Models.swift Tests/LogicTests.swift -o checklist-logic-tests
./checklist-logic-tests
```

### Pruebas funcionales necesarias

1. Desde Android de Juan, crear una tarea y tocar Actualizar. En iPhone de Kar, tocar Actualizar y confirmar que aparece.
2. Comentar desde iPhone: en Android tiene que figurar como **Kar**. Juan no debe poder borrar ese comentario.
3. Sin internet en iPhone, crear una tarea y un comentario, cerrar/abrir, verificar caché. Al reconectar, verificar una única copia de cada operación.
4. Comprobar filtros por estado y por fecha con los datos reales.
5. Probar recordatorio único, horario, diario y semanal y autorización de notificaciones. Las notificaciones locales se administran por iOS aunque la app esté cerrada.
6. Completar una tarea desde Android; al sincronizar en iPhone, verificar que se elimina el recordatorio pendiente local.
7. Comprobar lluvia, contraste, textos largos, reducción de movimiento y el ícono.

## Limitaciones importantes

- **El historial del backend sólo contiene persona, acción, tarea y fecha**. Si aparece «Kar comentó en: [tarea]», no se puede visualizar ahí el texto del comentario sin modificar la API/historial; los comentarios completos sí aparecen en cada tarea.
- No hay sincronización garantizada en segundo plano con iOS cerrado. La app sincroniza al abrir, manualmente y aproximadamente cada 30 segundos mientras la vista permanezca activa. En modo avión, guarda una copia y cambios pendientes.
- iOS gestiona el momento y la presentación de notificaciones; banners/sonidos dependen de permisos, Enfoque y configuración del teléfono.
- Los disparadores repetitivos de iOS no ofrecen un inicio arbitrario separado de la recurrencia. Para garantizar la **primera fecha** elegida, el editor sólo admite la siguiente ocurrencia del patrón (próxima hora/día/semana). Después continúa con esa frecuencia.
- Los recordatorios se guardan sólo en el iPhone; si desinstalás, se pierden las preferencias locales y notificaciones.
- Las operaciones de distintas personas sobre una misma tarea pueden entrar en conflicto; la API actual usa la última operación recibida para el estado de completado. El estado local se actualiza tras sincronizar.
- Las tareas borradas en el servidor desaparecen también del iPhone al sincronizar. Si están en una cola local, una operación posterior sobre tarea ya eliminada puede requerir intervención.
- Es posible usar entretanto el link original de Kar en **Safari → Compartir → Añadir a pantalla de inicio**; esto crea un acceso al checklist web, **no** instala la app nativa ni otorga las mismas capacidades offline/notificaciones.

## Seguridad

No publiques los enlaces `?k=` ni el repositorio con credenciales; los 64 caracteres de Kar autorizan escritura en sus tareas. El proyecto no tiene las claves de Juan ni de Kar. La URL base `/exec` no es una credencial. Para cambiar el enlace, sincronizá todas las operaciones y usá la opción «Clave» dentro de la app.
