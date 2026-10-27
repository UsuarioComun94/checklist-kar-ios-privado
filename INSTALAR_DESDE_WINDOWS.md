# Cómo instalar Checklist Kar en el iPhone sin Mac propia

## 1. Linux: compilar en una Mac de GitHub

1. Tener Git y GitHub CLI (`gh`) instalados (en Debian/Ubuntu: `sudo apt update && sudo apt install git gh python3`).
2. Extraer este ZIP y entrar en la carpeta `Checklist_Kar_iOS_v1.2.3_GitHub`.
3. Ejecutar `bash ./SUBIR_A_GITHUB_LINUX.sh`. Crea repositorio **privado** en GitHub.
4. Abrir el enlace `/actions` informado por el script, seleccionar **Compilar IPA para Karla** y pulsar **Run workflow**.
5. Cuando el trabajo termine correctamente, descargar el artifact **ChecklistKar-IPA-para-firmar**. Extraer el ZIP de GitHub y obtener `ChecklistKar-unsigned.ipa`.

El resultado de GitHub es una **IPA compilada sin firma**, no instalable directamente. No se necesitan credenciales de Kar en GitHub.

## 2. Windows: firmar e instalar la IPA en el iPhone

1. Instalar [Sideloadly](https://sideloadly.io/) desde su sitio oficial.
2. Conectar el iPhone de Karla por USB a Windows, desbloquearlo y aceptar *Confiar en este ordenador*.
3. Abrir Sideloadly, seleccionar `ChecklistKar-unsigned.ipa`, introducir la cuenta Apple usada para firmar y pulsar **Start**.
4. Si lo solicita iOS, habilitar **Modo desarrollador** en Ajustes > Privacidad y seguridad; confiar en el perfil del desarrollador en Ajustes > General > VPN y gestión de dispositivos.
5. Abrir la app e ingresar la **clave personal de Kar** (NO la de Juan). La app usa el mismo servidor compartido de Apps Script.

La instalación mediante una cuenta gratuita vence cada **7 días**. Sideloadly permite activar renovación automática, siempre que Windows pueda comunicarse con el iPhone por USB/Wi-Fi. Evitar desinstalar la app: los recordatorios/cambios locales pueden perderse. Sincronizar primero.

## 3. Para distribución más estable

Con Apple Developer Program se puede registrar el identificador UDID del iPhone de Kar, crear un certificado de distribución y un provisioning profile **Ad Hoc** y producir una IPA firmada en una Mac de CI. Los perfiles y certificados no deben subirse al repositorio; usar secretos cifrados o un servicio de firma confiable. Esta entrega automatiza únicamente la compilación de IPA sin firma para instalación mediante Sideloadly.

## Diagnóstico

- Si Actions falla en el paso de Xcode, abrir los registros de **Compilar para iPhone** y compartir el primer error real de Swift; la compilación iOS todavía no fue validada en este entorno.
- El archivo `ChecklistKar-unsigned.ipa` no es una APK ni un instalador autónomo: requiere firma para el dispositivo.
- Mantener privado el repositorio y no subir claves `?k=` ni datos personales.
