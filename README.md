# Checklist KAR · iOS

Aplicación nativa para iPhone desarrollada en Swift y SwiftUI para gestionar tareas compartidas y recordatorios.

## Funcionalidades

- Creación, finalización y eliminación de tareas.
- Comentarios por autor e historial de actividad.
- Filtros por estado y fecha.
- Caché local y cola de operaciones para sincronizar cambios al recuperar conectividad.
- Recordatorios locales individuales.
- Almacenamiento de la clave personal en Keychain.

## Arquitectura

Cliente SwiftUI conectado a una API de Google Apps Script compatible con el cliente Android existente. El estado local se gestiona en `Sources/ChecklistStore.swift` y la comunicación con la API en `Sources/API.swift`.

## Compilación y pruebas

Requiere macOS, Xcode y XcodeGen. Desde la raíz del repositorio:

```bash
xcodegen generate --spec project.yml
```

Abrir el proyecto generado en Xcode, configurar la firma de Apple y seleccionar el dispositivo de destino.

Comprobaciones de código y lógica:

```bash
python3 COMPROBAR_CODIGO.py
swiftc Sources/Models.swift Tests/LogicTests.swift -o checklist-logic-tests
./checklist-logic-tests
```

## Estado y límites

El repositorio contiene código fuente, no una IPA firmada. La instalación y las pruebas en un dispositivo físico requieren validación específica. La sincronización en segundo plano no está garantizada. No publicar claves personales ni datos de tareas.

## Documentación

- [Guía completa y limitaciones](LEEME.md)
- [Informe de validación](INFORME_VALIDACION.md)
- [Guía de instalación desde Windows](INSTALAR_DESDE_WINDOWS.md)
