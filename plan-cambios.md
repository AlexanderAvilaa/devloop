# Plan de Cambios - DevLoop

Este documento detalla el plan de cambios paso a paso para desarrollar la plataforma **DevLoop** de acuerdo con la especificación técnica de `base-test.md`.

---

## 🛠️ Fase 1: Configuración de Datos (Base de Datos y Prisma ORM)
Esta fase asegura que la persistencia relacional en PostgreSQL esté lista.

1. **Configurar el archivo `.env`:**
   * Agregar la URL de conexión a la base de datos PostgreSQL (`DATABASE_URL`).
2. **Validar y Sincronizar el Esquema de Prisma:**
   * Ejecutar `npx prisma db push` o `npx prisma migrate dev` para crear las tablas (`User`, `Post`, `Comment`, `Reaction`, `Tag`) en la base de datos PostgreSQL.
   * Generar el cliente de Prisma: `npx prisma generate`.

---

## 💻 Fase 2: Desarrollo del Backend (Node.js + Express + TypeScript)
Creación de un servidor robusto para exponer los servicios a la aplicación móvil.

1. **Inicialización del Servidor:**
   * Crear la estructura de carpetas para el backend (ej. `src/controllers`, `src/routes`, `src/middlewares`, `src/services`).
   * Configurar `src/index.ts` con Express y CORS.
2. **Servicio de Autenticación (`/api/auth`):**
   * Endpoint de Registro (`POST /api/auth/register`): encriptación de contraseña (bcrypt) y validación de correos/usuarios únicos.
   * Endpoint de Login (`POST /api/auth/login`): verificación de credenciales y generación de JWT.
3. **Servicio de Publicaciones (`/api/posts`):**
   * Creación de publicación (`POST /api/posts`): validación de título y contenido no vacíos. Soporte opcional de `codeSnippet` y `language`.
   * Obtener publicaciones (`GET /api/posts`): paginado y ordenado por fecha de creación para el Feed.
4. **Servicio de Comentarios (`/api/comments`):**
   * Agregar comentario (`POST /api/posts/:id/comments`).
   * Eliminación en cascada configurada en Prisma.
5. **Servicio de Reacciones (`/api/posts/:id/react`):**
   * Implementación de Toggle: si la reacción ya existe para el `userId` y `postId`, se elimina. Si no, se crea.
   * Si se intenta forzar una duplicidad, retornar error `400 Bad Request`.
6. **Integración Externa con Dev.to (`/api/external/devto`):**
   * Consumir `GET https://dev.to/api/articles?tag=beginners&per_page=5` y retornar el contenido estructurado para que el feed lo procese.

---

## 📱 Fase 3: Desarrollo del Frontend (Flutter)
Creación de la aplicación móvil con arquitectura limpia y diseño defensivo.

1. **Creación del Proyecto Flutter:**
   * Inicializar el proyecto Flutter en una subcarpeta (ej. `frontend/` o `devloop_app/`).
2. **Diseño Visual y Temas:**
   * Configurar el tema oscuro obligatorio y la paleta de colores:
     * Primario: `#BD868C`
     * Secundario: `#383630`
     * Terciario: `#161822`
     * Fondo: `#1B1D26`
   * Importar e integrar las fuentes **Inter** y **JetBrains Mono** en `pubspec.yaml`.
3. **Modelos de Datos Defensivos:**
   * Crear los modelos en Dart para `User`, `Post`, `Comment`, `Reaction`, `Tag` controlando de forma segura la nulabilidad (`String? codeSnippet`, etc.).
4. **Componentes y Vistas Principales:**
   * **Navegación:** `BottomNavigationBar` fija para alternar entre Home, Post y Profile.
   * **Feed (Home):**
     * Renderizado optimizado con `ListView.builder` y carga asíncrona.
     * Tarjetas diferenciadas para publicaciones locales vs. artículos externos de Dev.to.
     * Integración de WebView interna para ver los artículos externos sin salir de la app.
   * **Creador de Publicaciones (Post):**
     * Formulario interactivo con validaciones básicas de campos no vacíos.
     * Carga de fragmentos de código y selector de lenguaje.
   * **Perfil (Profile):**
     * Consumo directo de la API de GitHub: `GET https://api.github.com/users/{username}/repos?sort=updated&per_page=6`.
     * Renderizado de los repositorios sin almacenarlos en la base de datos local ni en PostgreSQL.
5. **Modo Sin Conexión:**
   * Implementar detección de conectividad a internet.
   * Configurar almacenamiento en caché local (ej. con Hive, SharedPreferences o SQLite).
   * Mostrar el banner **"Modo sin conexión"** en la parte superior cuando se pierda la red.

---

## 🧪 Fase 4: Pruebas y Validación

1. **Pruebas del Servidor:**
   * Validar que las reacciones repetidas retornen `400 Bad Request`.
   * Verificar la eliminación en cascada de publicaciones y comentarios al borrar un usuario.
2. **Pruebas de la Aplicación Móvil:**
   * Probar el flujo de Login y Registro de usuarios.
   * Probar la navegación fluida y la renderización de Markdown en publicaciones y comentarios.
   * Apagar la red para comprobar que la caché funciona y se despliega el banner offline.
