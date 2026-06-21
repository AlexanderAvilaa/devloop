# DEVLOOP - Especificación Funcional y Técnica

## 1. Descripción General y Objetivo del Sistema

**DevLoop** es una plataforma móvil interactiva en formato de comunidad/foro diseñada específicamente para estudiantes, desarrolladores junior y entusiastas del software.

Su objetivo principal es combatir el aislamiento operativo en las etapas tempranas del aprendizaje técnico, centralizando la publicación de errores de programación, documentación de soluciones y exposición de portafolios de código abierto (*Open Source*).

Frente al auge de soluciones automatizadas e impersonales impulsadas por Inteligencia Artificial, DevLoop prioriza de manera estricta el factor humano, la transferencia de experiencias reales, la opinión crítica y la resolución colectiva de bugs dentro de un ecosistema móvil optimizado.

---

# 2. Arquitectura de Datos (Prisma ORM & PostgreSQL)

El sistema abandona esquemas flexibles NoSQL para implementar una persistencia relacional rígida en PostgreSQL gestionada mediante Prisma ORM.

Esto garantiza:

* Integridad referencial total.
* Tipado seguro de punta a punta.
* Consultas optimizadas e indexadas para el Feed.
* Escalabilidad estructurada.

## Configuración Prisma

```prisma
datasource db {
  provider = "postgresql"
}

generator client {
  provider = "prisma-client-js"
}
```

## Entidades Principales

### User

Representa los usuarios registrados dentro de la plataforma.

```prisma
// 1. USUARIOS
model User {
  id        String   @id @default(uuid())
  email     String   @unique
  password  String
  username  String   @unique
  fullName  String
  bio       String?  
  avatarUrl String?
  createdAt DateTime @default(now())
  
  posts     Post[]
  comments  Comment[]
  reactions Reaction[]
}
```

### Post

Representa publicaciones dentro del foro.

```prisma
// 2. PUBLICACIONES (FORO)
model Post {
  id          String   @id @default(uuid())
  title       String
  content     String   @db.Text
  codeSnippet String?  @db.Text
  postType    PostType
  language    String?
  createdAt   DateTime @default(now())
  
  userId    String
  user      User       @relation(fields: [userId], references: [id], onDelete: Cascade)
  comments  Comment[]
  reactions Reaction[]
  tags      Tag[]      @relation("PostTags")
}
```

### Tipos de Publicación

```prisma
enum PostType {
  ERROR
  SOLUTION
  OPEN_SOURCE
}
```

### Comment

```prisma
// 3. COMENTARIOS
model Comment {
  id        String   @id @default(uuid())
  content   String   @db.Text
  createdAt DateTime @default(now())
  
  postId    String
  post      Post     @relation(fields: [postId], references: [id], onDelete: Cascade)
  userId    String
  user      User     @relation(fields: [userId], references: [id], onDelete: Cascade)
}
```

### Reaction

```prisma
// 4. REACCIONES
model Reaction {
  id        String   @id @default(uuid())
  createdAt DateTime @default(now())
  
  postId    String
  post      Post     @relation(fields: [postId], references: [id], onDelete: Cascade)
  userId    String
  user      User     @relation(fields: [userId], references: [id], onDelete: Cascade)

  @@unique([userId, postId])
}
```

### Tag

```prisma
// 5. ETIQUETAS
model Tag {
  id    String @id @default(uuid())
  name  String @unique
  posts Post[] @relation("PostTags")
}
```

---

# 3. Arquitectura Visual (UI/UX Specifications)

## Modo Oscuro Obligatorio

### Paleta de Colores

| Elemento      | Color   |
| ------------- | ------- |
| Primario      | #BD868C |
| Secundario    | #383630 |
| Terciario     | #161822 |
| Fondo Neutral | #1B1D26 |

## Tipografías

### Inter

Uso obligatorio para:

* Navegación.
* Botones.
* Formularios.
* Textos generales.
* Encabezados.

### JetBrains Mono

Uso obligatorio para:

* Fragmentos de código.
* Consolas simuladas.
* Bloques Markdown de programación.

## Componentes UI

* Smooth Rounded Corners.
* Bottom Navigation Bar fija.
* Home.
* Post.
* Profile.
* Renderizado optimizado mediante `ListView.builder`.
* Carga asíncrona de contenido.

---

# 4. Casos de Uso y Flujos Operativos

## Happy Path

### Flujo de Acceso

1. Usuario abre DevLoop.
2. Ingresa mediante Email/Contraseña o autenticación federada.
3. Accede al Feed principal.

### Consumo del Feed

Cada tarjeta muestra:

* Tipo de publicación.
* Usuario autor.
* Fecha.
* Reacciones.
* Comentarios.
* Etiquetas.

### Flujo de Publicación

1. Usuario presiona "Post".
2. Selecciona tipo de publicación.
3. Escribe título.
4. Escribe contenido.
5. Agrega fragmento de código.
6. Selecciona lenguaje.
7. Publica.

---

## Flujos Alternos

### Toggle de Reacciones

Si existe una reacción previa:

* Se detecta la restricción:

```prisma
@@unique([userId, postId])
```

* Se interpreta como eliminación.
* Se elimina la reacción.
* El contador disminuye.

### Modo Sin Conexión

Si el servidor está caído:

* La aplicación utiliza caché local.
* Se mantiene el último estado conocido.
* Se muestra banner:

```text
Modo sin conexión
```

* El usuario puede continuar leyendo contenido almacenado.

---

# 5. Reglas de Negocio e Integridad

## Soporte Markdown

Las publicaciones y comentarios deberán soportar:

* Markdown estándar.
* Encabezados.
* Listas.
* Bloques de código.
* Enlaces.

## Eliminación en Cascada

La eliminación de un usuario ejecutará:

```prisma
onDelete: Cascade
```

afectando:

* Posts.
* Comentarios.
* Reacciones.

## Validación de Publicaciones

No se permitirá:

* Título vacío.
* Contenido vacío.

## Protección API

Las reacciones duplicadas deberán devolver:

```http
400 Bad Request
```

sin afectar el procesamiento general del servidor.

---

# 6. Integración Técnica de APIs Externas

## GitHub API

### Objetivo

Mostrar repositorios reales del estudiante dentro de Profile.

### Endpoint

```http
GET https://api.github.com/users/{username}/repos?sort=updated&per_page=6
```

### Información Mostrada

* Nombre del repositorio.
* Descripción.
* Lenguaje principal.
* Estrellas.
* Forks.

### Restricción

Los repositorios NO serán almacenados en PostgreSQL.

---

## Dev.to API

### Objetivo

Enriquecer el Feed con contenido educativo externo.

### Endpoint

```http
GET https://dev.to/api/articles?tag=beginners&per_page=5
```

### Renderizado

Los artículos externos:

* Tendrán una tarjeta visual diferenciada.
* Abrirán una WebView interna.
* Mantendrán al usuario dentro de DevLoop.

---

# 7. Instrucciones de Programación para IA

## Modelado en Dart Defensivo

Todos los campos opcionales deberán respetar la nulabilidad segura.

Ejemplo:

```dart
String? codeSnippet;
String? language;
String? avatarUrl;
String? bio;
```

## Separación Estricta de Capas

Mantener desacoplamiento entre:

* UI Flutter.
* Estado.
* Servicios.
* Controladores.
* Persistencia.

## Manejo de Excepciones

Toda lógica deberá incorporar:

```dart
try {
  // operación
} catch (e) {
  // manejo controlado
}
```

## Objetivos Técnicos

* Evitar crashes.
* Mantener fluidez visual.
* Recuperación rápida ante fallos.
* Escalabilidad del código.
* Mantenibilidad a largo plazo.

---

# Fin del Documento

**Proyecto:** DevLoop
**Tipo:** Plataforma móvil colaborativa para desarrolladores junior
**Frontend:** Flutter
**Backend:** Node.js + Prisma ORM
**Base de Datos:** PostgreSQL
**Arquitectura:** Cliente-Servidor con persistencia relacional estricta
