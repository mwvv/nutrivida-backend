# NutriVida (Backend)

API REST de la tienda NutriVida: productos, usuarios y ventas, con autenticación JWT y roles. La consume el frontend React ([nutrivida-react](https://github.com/mwvv/nutrivida-react)).

Proyecto académico de Duoc UC.

- **Repositorio:** https://github.com/mwvv/nutrivida-backend

## Tecnologías

- Java 21 y Spring Boot 4.1.2 (Web MVC, Data JPA, Validation, Security, HATEOAS)
- MySQL (XAMPP) con migraciones **Flyway**
- JWT con **jjwt** 0.12.6 y contraseñas con **BCrypt**
- Swagger / OpenAPI con **springdoc**
- Lombok
- JUnit 5, Mockito y **DataFaker** (pruebas)

## Requisitos

- Java 21 (JDK)
- XAMPP con MySQL encendido en el puerto **3306**, usuario `root` **sin contraseña**

## Cómo ejecutarlo

1. Abrir XAMPP y presionar **Start** en MySQL.
2. Abrir el proyecto en IntelliJ y ejecutar `NutrividaBackendApplication`, o desde la terminal:

   ```bash
   ./mvnw spring-boot:run        # Linux / macOS / Git Bash
   mvnw.cmd spring-boot:run      # Windows (cmd o PowerShell)
   ```

3. La API queda en **http://localhost:8080** y Swagger en **http://localhost:8080/swagger-ui/index.html**.

**No hace falta crear la base de datos a mano.** Al arrancar, la conexión crea `nutrivida_db` si no existe (`createDatabaseIfNotExist=true`) y Flyway ejecuta las migraciones V1 a V4: crea las tablas, carga los datos iniciales y hashea las contraseñas.

### Script SQL (opcional)

`database/nutrivida_db.sql` crea y puebla la base completa en un solo paso (es la unión de V1 a V4). Se puede importar en phpMyAdmin (pestaña **Importar**) o con:

```bash
mysql -u root < database/nutrivida_db.sql
```

**Cuidado:** el script borra `nutrivida_db` si ya existe. Si después se arranca el backend sobre esa base, Flyway la marca como versión 4 (`spring.flyway.baseline-version=4`) y no vuelve a cargar los datos.

## Usuarios de prueba

| Correo | Contraseña | Rol |
|---|---|---|
| `admin@duoc.cl` | `admin123` | ADMIN |
| `cliente@gmail.com` | `cliente123` | CLIENTE |

Todo usuario que se registra con `/auth/register` queda con rol **CLIENTE**, que es el rol de usuario normal (el USER de la pauta).

## Endpoints

Base: `http://localhost:8080/api/v1`

| Recurso | Métodos | Acceso |
|---|---|---|
| `/auth/login`, `/auth/register` | POST | Público |
| `/auth/me` | GET | Cualquier usuario autenticado |
| `/productos`, `/productos/{id}` | GET | Público (catálogo) |
| `/productos`, `/productos/{id}` | POST, PUT, DELETE | Solo ADMIN |
| `/usuarios`, `/usuarios/{id}` | GET, POST, PUT, DELETE | Solo ADMIN |
| `/ventas`, `/ventas/{id}` | GET, POST, PUT, DELETE | Solo ADMIN |

Respuestas de error: **401** si falta el token o es inválido, **403** si el rol no tiene permiso, **400** con el detalle por campo si falla una validación y **404** si el recurso no existe.

Los GET responden con **HATEOAS** (la lista viene dentro de `_embedded` y cada elemento trae sus `_links`).

## Autenticación (JWT)

1. `POST /api/v1/auth/login` con:

   ```json
   { "correo": "admin@duoc.cl", "contrasena": "admin123" }
   ```

2. La respuesta trae `token`, `rol` y `expiraEnMs` (el token dura 1 hora).
3. Las peticiones protegidas llevan la cabecera `Authorization: Bearer <token>`.

**En Swagger:** ejecutar el login, copiar el `token`, presionar **Authorize** (arriba a la derecha), pegar el token y aceptar. Desde ahí se pueden probar los endpoints protegidos.

La clave para firmar los tokens está en `application.properties` y se puede reemplazar con la variable de entorno `JWT_SECRET` (mínimo 32 caracteres).

## CORS

`config/CorsConfig.java` permite peticiones a `/api/**` desde `http://localhost:5173` (el frontend con Vite), con GET, POST, PUT y DELETE. En `SecurityConfig` se activa con `.cors(Customizer.withDefaults())` para que el preflight (OPTIONS) no lo rechace el filtro JWT.

## Estructura

```
src/main/java/com/nutrivida/backend/
├── config/       # CorsConfig, SwaggerConfig
├── controller/   # Auth, Producto, Usuario y Venta (REST + HATEOAS + anotaciones Swagger)
├── dto/          # Request y Response de cada recurso, con validaciones
├── exception/    # GlobalExceptionHandler y formato de error
├── model/        # entidades JPA
├── repository/   # interfaces JpaRepository
├── security/     # SecurityConfig, filtro JWT, JwtService, UsuarioDetailsService
└── service/      # lógica de negocio
src/main/resources/
├── application.properties
└── db/migration/ # migraciones Flyway V1 a V4
database/
└── nutrivida_db.sql   # script completo de la base (opcional)
```

## Pruebas

```bash
./mvnw test
```

Pruebas unitarias de servicios y controladores con JUnit 5, Mockito y DataFaker, además de las pruebas del preflight CORS. `contextLoads` levanta la aplicación completa, así que necesita MySQL encendido. El detalle está en [`Plan_de_Pruebas_NutriVida.md`](./Plan_de_Pruebas_NutriVida.md).
