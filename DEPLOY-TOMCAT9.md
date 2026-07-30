# SGD HSJL — Levantar WAR en Tomcat 9 (lab / UAT)

Documento corto para el server.  
Repo fuente: https://github.com/gggaaarl/esejede-luriwaaa

---

## 1. Qué ya está preparado en el server

```text
C:\Apps\
  jdk\          → Eclipse Temurin JDK 8
  maven\        → Apache Maven
  drivers\      → drivers JDBC (referencia)
  sgd\          → código fuente (clone / copia del repo)
  tomcat9\      → Apache Tomcat 9
    conf\context.xml              → 3 datasources JNDI (SQL Server)
    lib\mssql-jdbc-*.jar          → driver JDBC
    sgdproperties\
      application.properties      → config externa (valores cifrados)
    webapps\                      → aquí va el WAR
    temp\                         → ruta temporal de la app
```

También ya hecho:
- SQL Server con TCP/IP habilitado (puerto 1433)
- BD `IDOSGD` accesible
- Login validado previamente con esta misma config

---

## 2. Qué es código vs qué es config del server

| Pieza | ¿Va en Git? | Notas |
|---|---|---|
| Fuentes (`C:\Apps\sgd\...`) | Sí (repo) | Tal como entrega Drive + cambios puntuales |
| `sgd\logic\pom.xml` | Sí | **Único cambio de código** para Tomcat |
| `tomcat9\conf\context.xml` | No (o solo `.example`) | JNDI / pool BD |
| `tomcat9\sgdproperties\application.properties` | No | Secrets / valores cifrados |
| `tomcat9\lib\mssql-jdbc-*.jar` | No | Runtime Tomcat |
| WAR en `webapps` | No | Artefacto generado |

Jackson **no** se instala a mano en `tomcat9\lib`.  
Se corrige en el `pom.xml` y viaja **dentro del WAR**.

---

## 3. Único cambio de código: `pom.xml`

Archivo:

```text
C:\Apps\sgd\sgd\logic\pom.xml
```

### Original (Drive / GitHub)

- `jackson-core` / `jackson-databind` en **2.8.9**
- `jersey-media-json-jackson` **sin** exclusiones

### Ajuste para Tomcat 9

- Alinear Jackson a **2.9.10** (`jackson-annotations`, `jackson-core`, `jackson-databind`)
- En `jersey-media-json-jackson`, **excluir** las dependencias Jackson que trae Jersey

Motivo: evita `NoClassDefFoundError: JsonInclude$Value` al arrancar el WAR.

Copia de respaldo del `pom.xml` ya corregido (para contrastar en Cursor):

```text
(conservar aparte, ej.) C:\Apps\sgd\sgd\logic\pom.xml.tomcat-ok
```

o la ruta donde lo hayas guardado antes de regenerar el WAR.

---

## 4. Compilar el WAR en el server

Abrir PowerShell:

```powershell
$env:JAVA_HOME = "C:\Apps\jdk"
$env:Path = "C:\Apps\jdk\bin;C:\Apps\maven\bin;" + $env:Path

java -version
mvn -version

cd C:\Apps\sgd\sgd
mvn clean package -DskipTests
```

WAR generado:

```text
C:\Apps\sgd\sgd\web\target\tramitedoc-web-1.0.war
```

---

## 5. Desplegar en Tomcat

```powershell
cd C:\Apps\tomcat9\bin
.\shutdown.bat
Start-Sleep -Seconds 5

# Limpiar deploy anterior (si existe)
Remove-Item C:\Apps\tomcat9\webapps\tramitedoc-web-1.0.war -Force -ErrorAction SilentlyContinue
Remove-Item C:\Apps\tomcat9\webapps\tramitedoc-web-1.0 -Recurse -Force -ErrorAction SilentlyContinue

# Copiar WAR nuevo
Copy-Item C:\Apps\sgd\sgd\web\target\tramitedoc-web-1.0.war C:\Apps\tomcat9\webapps\

.\startup.bat
```

Tomcat crea solo la carpeta `webapps\tramitedoc-web-1.0\` al explotar el WAR.  
No hace falta editar esa carpeta a mano.

URL:

```text
http://localhost:8080/tramitedoc-web-1.0/login.do
```

---

## 6. `application.properties` (ya existente)

Ruta:

```text
C:\Apps\tomcat9\sgdproperties\application.properties
```

La app lee `${catalina.base}/sgdproperties/application.properties`.

Varias claves se **descifran** en runtime. Deben ir cifradas (no texto plano), por ejemplo:

| Clave | Valor en claro (referencia lab) |
|---|---|
| `co_aplicativo` | `9` |
| `dias_antes_expira` | `15` |
| `topRegistros_consultas` | `100` |
| `nro_ruc` | RUC institución |
| `ruta_temporal` | `C:\Apps\tomcat9\temp` |
| `co_mot_segui` | `1` |

También (texto plano OK):

```properties
FILE_SIZE_MAX_MP=52428800
FILE_SIZE_MAX_CARGO=52428800
resources.version=1.0.0
application.version=1.0.0
localCacheObjects.version=1.0.0
AD_VALIDACION_ACTIVA=0
NRO_INTENTO_LOGIN_MAXIMO=5
NRO_INTENTO_LOGIN_CAPTCHA_MAXIMO=3
```

Si `co_aplicativo` va en plano → *"Usuario no tiene accesos al aplicativo"*.  
Si falta `dias_antes_expira` cifrado → `NumberFormatException` tras login.

---

## 7. JNDI (ya en `context.xml`)

Deben existir estos 3 resources (misma BD lab):

- `jdbc/idotradoc_webSqlDS`
- `jdbc/tdSecurity_SqlDS`
- `jdbc/sgdconsulta_webSqlDS`

No hace falta tocarlos si el login/bandeja ya funcionaron antes.

---

## 8. Logs útiles

```powershell
Get-Content C:\Apps\tomcat9\logs\catalina.*.log -Tail 80
Get-Content C:\Apps\tomcat9\logs\localhost.*.log -Tail 80
```

El mensaje de negocio del login a veces **no** aparece en catalina; revisar también la pantalla y el `application.properties`.

---

## 9. Checklist rápido “WAR nuevo”

1. [ ] Fuente actualizado en `C:\Apps\sgd` (repo `esejede-luriwaaa`)
2. [ ] Aplicado el ajuste Jackson en `sgd\logic\pom.xml`
3. [ ] `mvn clean package -DskipTests` OK
4. [ ] Conservados `context.xml` + `sgdproperties` + driver JDBC
5. [ ] WAR copiado a `webapps` (carpeta vieja eliminada)
6. [ ] Tomcat reiniciado
7. [ ] Login OK en `/tramitedoc-web-1.0/login.do`

---

## 10. Flujo resumido

```text
GitHub (esejede-luriwaaa)
   → C:\Apps\sgd   (fuente)
   → editar logic/pom.xml (Jackson 2.9.10)
   → mvn package
   → copiar WAR a tomcat9\webapps
   → Tomcat usa context.xml + sgdproperties + BD
   → http://localhost:8080/tramitedoc-web-1.0/login.do
```
