# Guía para Ejecutar la App en el Emulador Android desde PowerShell

Esta guía detalla los pasos y comandos necesarios para iniciar el emulador Android, verificar el backend y ejecutar la aplicación Flutter de **DevLoop**.

---

## Prerrequisitos
1. **Flutter SDK** instalado y configurado en las variables de entorno (`PATH`).
2. **Android Studio** instalado con al menos un **Dispositivo Virtual (AVD)** configurado en el Device Manager.
3. El backend del servidor debe estar activo (normalmente en `http://localhost:3000`).

---

## Paso 1: Iniciar el Emulador Android

Abre una consola de **PowerShell** en tu computadora y sigue estos comandos:

### Opción A: A través de Flutter (Recomendado)
1. Listar los emuladores instalados en tu sistema:
   ```powershell
   flutter emulators
   ```
   *Esto te mostrará una salida con la lista de emuladores, por ejemplo:*
   ```text
   1 disponible emulator:
   • Nexus_5X_API_29 • Nexus 5X • Google • android
   ```

2. Iniciar el emulador usando su identificador:
   ```powershell
   flutter emulators --launch <EMULATOR_ID>
   ```
   *Ejemplo:*
   ```powershell
   flutter emulators --launch Nexus_5X_API_29
   ```

### Opción B: A través del comando `emulator` (Android SDK)
Si tienes el Android SDK configurado en el PATH, puedes usar:
1. Listar emuladores:
   ```powershell
   emulator -list-avds
   ```
2. Ejecutar el emulador:
   ```powershell
   emulator -avd <NOMBRE_EMULADOR>
   ```

---

## Paso 2: Asegurar que el Servidor Backend está Activo

Asegúrate de que tu backend de Node.js/Prisma esté corriendo. Si no lo está, abre otra pestaña de **PowerShell** en la raíz del proyecto (`Lab-fluter`) y ejecuta:

```powershell
# Si necesitas agregar Node.js temporalmente al path de la terminal:
$env:PATH += ";C:\Program Files\nodejs"

# Iniciar servidor en modo desarrollo
npm run dev
```

> [!NOTE]
> La aplicación Flutter está configurada en `api_service.dart` para conectarse a `http://10.0.2.2:3000` cuando detecta que se ejecuta en Android. `10.0.2.2` es la dirección especial que Android utiliza para referirse al `localhost` del sistema operativo host (tu PC).

---

## Paso 3: Ejecutar la Aplicación Flutter

Una vez que el emulador Android esté encendido y cargado por completo, regresa a tu terminal de PowerShell principal y ejecuta:

1. Entra al directorio del frontend:
   ```powershell
   cd frontend
   ```

2. Obtén las dependencias necesarias:
   ```powershell
   flutter pub get
   ```

3. Verifica que Flutter reconozca el emulador encendido:
   ```powershell
   flutter devices
   ```

4. Compila y ejecuta la aplicación:
   ```powershell
   flutter run
   ```

---

## Resolución de Problemas Comunes

### 1. Mensaje de "Sin conexión" al registrarse o iniciar sesión
* **Verifica el backend:** Asegúrate de que el servidor backend esté encendido en tu PC y respondiendo. Abre un navegador en tu PC y entra a `http://localhost:3000/health`. Debería retornar `{"status":"ok"}`.
* **IP de red:** Si estás usando un **dispositivo Android físico** en lugar del emulador, `10.0.2.2` no funcionará. Debes cambiar `baseUrl` en [api_service.dart](file:///c:/Users/USER/Lab-fluter/frontend/lib/services/api_service.dart) con la dirección IP local de tu PC (por ejemplo, `http://192.168.1.15:3000`) y asegurarte de que tanto el teléfono como tu PC estén conectados a la misma red Wi-Fi.

### 2. Error de PowerShell indicando que `flutter` no se reconoce como comando
Asegúrate de añadir la ruta de la carpeta `bin` de tu instalación de Flutter (ej. `C:\src\flutter\bin`) a la variable de entorno `PATH` del sistema, o añádela temporalmente a tu terminal actual:
```powershell
$env:PATH += ";C:\Ruta\A\Tu\Flutter\bin"
```
