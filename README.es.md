# 🛢MyClientDB

![Status](https://img.shields.io/badge/status-development-yellow)
![Flutter](https://img.shields.io/badge/Flutter-3.x-blue)
![Dart](https://img.shields.io/badge/Dart-3.13.3-blue)

> 🇺🇸 **English**: Read this document in English [here](./README.md).

Cliente de bases de datos móvil desarrollado con Flutter para conectarse a bases de datos MySQL remotas. La aplicación ofrece una interfaz móvil para gestionar y consultar registros de la base de datos, manteniendo protegidas las credenciales de acceso en el dispositivo.

⚠️ Aviso de seguridad: Esta aplicación se conecta directamente a un servidor MySQL remoto. Las conexiones directas a la base de datos desde aplicaciones móviles solo deben utilizarse en entornos controlados y contando con las restricciones de red, los permisos de base de datos, el cifrado TLS y la gestión de credenciales adecuados. Para aplicaciones orientadas al público, por lo general se recomienda implementar una capa de API o *backend*.

# 📋 Tabla de Contenido
- [Características Principales](#-características-principales)
- [Tecnologías](#-tecnologías)
- [Instalación Local](#-instalación-local)

# ✨ Características Principales
- **Conexión remota a MySQL:** Conexión directa a una base de datos MySQL remota.
- **Almacenamiento seguro:** Las credenciales de la base de datos se almacenan utilizando `flutter_secure_storage`.
- **Interfaz de usuario basada en Flutter:** Interfaz móvil multiplataforma desarrollada con Flutter.
- **Ejecución de consultas SQL:** Ejecución de consultas en la base de datos MySQL configurada.
- **Gestión de conexiones:** Establecimiento y cierre de conexiones a la base de datos según lo requiera la aplicación.
- **Multiplataforma:** Diseñada para ejecutarse en las plataformas compatibles con Flutter.

# 🛠 Tecnologías
- **Framework:** Flutter 3.x
- **Language:** Dart 3.x
- **MySQL Client:** [`mysql_client`](https://pub.dev/packages/mysql_client)
- **Secure Storage:** [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage)

# 💻 Instalación Local
**Requisitos**

Antes de ejecutar el proyecto, asegúrese de tener instalado lo siguiente:

- SDK de Flutter
- SDK de Dart compatible con la versión de Flutter del proyecto
- Android Studio y/o Xcode, según la plataforma de desarrollo
- Git

**1. Clonar el repositorio**
```bash
   git clone https://github.com/rodrigocarreonc/MyClientDB.git
   cd MyClientDB
```
**2. Instalar dependencias**
```bash
   flutter pub get
```
# 🤝 Contribución

Las contribuciones, los informes de errores y las mejoras son bienvenidos.

**Antes de enviar una *pull request*:**

- Asegúrate de que el proyecto se compile correctamente.
- Ejecuta `flutter analyze`.
- Ejecuta las pruebas disponibles.
- No incluyas credenciales de base de datos ni otra información confidencial.
- Mantén los cambios enfocados y documentados cuando corresponda.

# 📄 Licencia
Propiedad de José Rodrigo Carreón Cardona. Todos los derechos reservados.