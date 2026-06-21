# DevLoop: Paseo por el Super Museo del Proyecto

## 0. Hall de Bienvenida

Bienvenidos al museo de DevLoop.
Este proyecto une una app Flutter, un backend en Node.js + Express + TypeScript y una base de datos PostgreSQL con Prisma para crear una comunidad tecnica donde desarrolladores publican errores, soluciones y recursos open source.

Objetivo de la visita:
- Entender que resuelve DevLoop.
- Ver como se conecta cada capa tecnica.
- Mostrar por que la arquitectura es escalable para evolucionar a producto real.

---

## 1. Mapa del Museo (Vista General)

Salas del recorrido:
1. Sala Vision del Producto.
2. Sala Experiencia de Usuario (Flutter).
3. Sala API y Logica de Negocio (Express + TypeScript).
4. Sala Datos y Relaciones (Prisma + PostgreSQL).
5. Sala Integraciones y Modo Offline.
6. Sala Seguridad y Control de Acceso.
7. Sala Operaciones y Flujo de Desarrollo.
8. Sala Futuro del Proyecto (Roadmap).

---

## 2. Sala Vision del Producto

### Problema que ataca
Los desarrolladores pasan mucho tiempo resolviendo los mismos bloqueos tecnicos en soledad.

### Propuesta de valor
DevLoop crea un foro especializado para:
- Compartir errores reales (postType: ERROR).
- Publicar soluciones verificadas (postType: SOLUTION).
- Difundir proyectos y recursos (postType: OPEN_SOURCE).

### Resultado esperado
Reducir el tiempo de resolucion de problemas y crear aprendizaje comunitario reutilizable.

---

## 3. Sala Experiencia de Usuario (Frontend Flutter)

### Lo que ve el visitante (usuario)
- Pantalla de login o registro.
- Home con feed mixto (posts internos + articulos externos).
- Tab de creacion de publicaciones.
- Tab de perfil con cierre de sesion.

### Componentes clave
- App entrypoint con inicializacion de sesion cacheada.
- Navegacion por tabs: Feed, Publicar, Perfil.
- Tema visual centralizado.

### Valor UX
- Sesion persistente (no obliga a relogin cada vez).
- Flujo simple para publicar, reaccionar y comentar.
- Continuidad de experiencia con soporte offline por cache.

---

## 4. Sala API y Logica de Negocio (Backend)

### Stack
- Express 5
- TypeScript
- Prisma Client
- JWT para autenticacion
- bcrypt para hash de contrasenas

### Rutas del museo tecnico
- /api/auth
  - POST /register
  - POST /login
- /api/posts
  - POST /
  - GET /
  - GET /:id
  - DELETE /:id
  - POST /:id/react
- /api/comments
  - POST /
  - DELETE /:id
- /api/external
  - GET /devto
- /health

### Comportamientos destacados
- Feed ordenado por fecha descendente.
- Etiquetas con connectOrCreate para evitar duplicados.
- Reacciones con toggle (crear/eliminar) y proteccion de unicidad.
- Reglas de borrado: solo autor del contenido o propietario del post (en comentarios).

---

## 5. Sala Datos y Relaciones (Prisma + PostgreSQL)

### Modelos nucleares
- User
- Post
- Comment
- Reaction
- Tag

### Relacionamiento principal
- Un User crea muchos Post y Comment.
- Un Post tiene muchos Comment y Reaction.
- Tag se asocia a Post en relacion muchos-a-muchos.
- Reaction asegura una sola reaccion por usuario y post con llave unica compuesta.

### Tipado de publicaciones
Enum PostType:
- ERROR
- SOLUTION
- OPEN_SOURCE

### Beneficio arquitectonico
Esquema limpio y extensible para analitica, ranking de soluciones y sistemas de reputacion.

---

## 6. Sala Integraciones y Modo Offline

### Integracion externa
- Consumo de API de Dev.to para enriquecer el feed con contenido tecnico externo.

### Resiliencia offline en cliente
- Cache local de posts internos y externos con SharedPreferences.
- Deteccion de caida de red con SocketException.
- Modo degradado: mostrar datos cacheados cuando no hay conexion.

### Impacto
La app mantiene utilidad incluso en conexiones inestables.

---

## 7. Sala Seguridad y Control de Acceso

### Medidas implementadas
- Passwords con hash bcrypt.
- JWT con expiracion para sesiones.
- Middleware authenticateToken para rutas protegidas.
- Validaciones de ownership para operaciones destructivas.

### Riesgos conocidos (normales en fase inicial)
- Secret por defecto en desarrollo: debe pasar a variable segura en produccion.
- Falta de rate limiting para login y acciones sensibles.
- Falta de observabilidad avanzada (auditoria y trazas estructuradas).

---

## 8. Sala Operaciones y Flujo de Desarrollo

### Flujo recomendado local
1. Levantar base de datos.
2. Ejecutar migraciones Prisma.
3. Iniciar backend en modo dev.
4. Ejecutar app Flutter en dispositivo objetivo.

### Comandos troncales
- Backend: npm run dev
- Frontend: flutter pub get y flutter run
- Prisma: npx prisma migrate dev, npx prisma generate

### Multi plataforma
Frontend listo para Android, iOS, Web, Windows, Linux y macOS desde estructura Flutter.

---

## 9. Sala de Arquitectura Visual

```mermaid
flowchart LR
    U[Usuario en Flutter] --> A[ApiService]
    A --> B[Express API]
    B --> C[Middleware JWT]
    B --> D[Rutas Auth Posts Comments External]
    D --> E[Prisma Client]
    E --> F[(PostgreSQL)]
    D --> G[Dev.to API]
    A --> H[(Cache local SharedPreferences)]
```

---

## 10. Sala Futuro (Roadmap Curatorial)

Prioridad alta:
1. Hardening de seguridad: secrets, rate limit, refresh tokens.
2. Paginacion del feed y optimizacion de consultas.
3. Busqueda y filtros avanzados por tag/lenguaje/postType.

Prioridad media:
1. Notificaciones y menciones.
2. Sistema de reputacion y votacion enriquecida.
3. Panel de moderacion y reportes.

Prioridad de producto:
1. Observabilidad (logs, metricas, alertas).
2. CI/CD y pruebas automatizadas de API y UI.
3. Analitica de uso para evolucion guiada por datos.

---

## 11. Cierre de la Visita (Mensaje Final)

DevLoop ya demuestra una base robusta para una red colaborativa de aprendizaje tecnico:
- Tiene modelo de datos coherente.
- Tiene API con reglas de negocio claras.
- Tiene app cliente usable, multi plataforma y con soporte offline.

Este museo no es una maqueta: es una primera version funcional con potencial real de crecimiento a producto.

---
