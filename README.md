# 🛢MyClientDB

![Status](https://img.shields.io/badge/status-development-yellow)
![Flutter](https://img.shields.io/badge/Flutter-3.x-blue)
![Dart](https://img.shields.io/badge/Dart-3.13.3-blue)

> 🇪🇸 **Español**: Lee este documento en español [aquí](./README.es.md).

Mobile database client developed with Flutter for connecting to remote MySQL databases. The application provides a mobile interface for managing and querying database records while keeping database credentials protected on the device.

⚠️ Security Notice: This application connects directly to a remote MySQL server. Direct database connections from mobile applications should only be used in controlled environments and with appropriate network restrictions, database permissions, TLS encryption, and credential management. For public-facing applications, an API/backend layer is generally recommended.

# 📋 Table of Contents
- [Key_Features](#-key-features)
- [Tech Stack](#-tech-stack)
- [Local Installation](#-local-installation)

# ✨ Key Features
- **Remote MySQL connectivity:** Connect directly to a remote MySQL database.
- **Secure credential storage:** Database credentials are stored using flutter_secure_storage.
- **Flutter-based UI:** Cross-platform mobile interface built with Flutter.
- **SQL query execution:** Execute queries against the configured MySQL database.
- **Connection management:** Establish and close database connections as required by the application.
- **Cross-platform:** Designed to run on supported Flutter platforms.

# 🛠 Tech Stack
- **Framework:** Flutter 3.x
- **Language:** Dart 3.x
- **MySQL Client:** [`mysql_client`](https://pub.dev/packages/mysql_client)
- **Secure Storage:** [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage)

# 💻 Local Installation
**Requirements**

Before running the project, make sure you have installed:

- Flutter SDK
- Dart SDK compatible with the project's Flutter version
- Android Studio and/or Xcode, depending on the target platform
- Git

**1. Clone the repository**
```bash
   git clone https://github.com/rodrigocarreonc/MyClientDB.git
   cd MyClientDB
```
**2. Install dependencies**
```bash
   flutter pub get
```
# 🤝 Contributing

Contributions, bug reports, and improvements are welcome.

**Before submitting a pull request:**

- Ensure the project builds successfully.
- Run flutter analyze.
- Run the available tests.
- Do not include database credentials or other sensitive information.
- Keep changes focused and documented when appropriate.
# 📄 License
Proprietary software owned by José Rodrigo Carreón Cardona. All rights reserved.