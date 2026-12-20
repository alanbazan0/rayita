# Despliegue de Rayita en HostGator (sin SSH)

Sigue el mismo esquema que Noxa: GitHub Actions sube un `api.zip` por FTP y un archivo
`deploy.php` (ver `deploy/extract.php`) lo descomprime y corre artisan por HTTPS, protegido por
un token. No se ejecuta ningún comando de shell en el servidor.

## Estructura en el servidor

Rutas relativas al inicio del FTP, que es `/public_html/projects/`:

| Carpeta | Subdominio | Contenido |
| --- | --- | --- |
| `rayita_app/` | `rayita.alanbazan.com.mx` | Web de pruebas de Flutter + `deploy.php` |
| `rayita_api/` | `api.rayita.alanbazan.com.mx` | API Laravel. Document Root: `rayita_api/public` |
| `rayita_deploy/` | — | `api.zip` de paso; se borra al extraer |

La web se publica solo para pruebas: lleva `noindex` (meta, `robots.txt` y cabecera
`X-Robots-Tag`), pero **no es privada**, así que el registro se protege con un código de invitación.

## Secretos de GitHub

Solo son secretos las credenciales. Las URL, las carpetas (`rayita_app/`, `rayita_deploy/`) y el
puerto FTP (21) no lo son y están escritos en los workflows (`env:` al inicio de cada archivo).

| Secreto | Valor |
| --- | --- |
| `FTP_SERVER` | Hostname real del servidor FTP (no el dominio), tipo `gator1234.hostgator.com` |
| `FTP_USER` / `FTP_PASS` | Cuenta FTP con acceso a `/public_html/projects` |
| `DEPLOY_TOKEN` | Cadena aleatoria larga (`openssl rand -hex 32`); protege `deploy.php` |
| `APP_KEY` | `cd backend && php artisan key:generate --show` |
| `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD` | Base MySQL creada en cPanel (HostGator antepone el usuario de cPanel) |
| `MAIL_HOST`, `MAIL_PORT`, `MAIL_USERNAME`, `MAIL_PASSWORD` | **Opcionales.** Solo si usas SMTP. Sin `MAIL_HOST`, el correo sale por el `sendmail` del servidor |
| `INVITE_CODE` | **Ya no es un secreto**: está en el `env:` de `deploy-api.yml` y hoy va vacío (registro abierto) |
| `GOOGLE_PLAY_SERVICE_ACCOUNT_B64` | **Opcional hasta vender "Quitar anuncios".** El JSON de la cuenta de servicio de Google Cloud, en base64 de una sola línea: `base64 -i cuenta.json \| tr -d '\n'`. Ver abajo |

Se pueden crear a mano en *Settings → Secrets and variables → Actions*, o cargar todos de una
vez desde `.env.deploy` con `deploy/set-github-secrets.sh`.

## Compra de "Quitar anuncios" (validación en el servidor)

La app manda el token de la compra a `POST /api/purchases/verify` y el servidor lo valida con la API
de Google Play Developer. Solo entonces la cuenta queda con `ads_removed: true`. Hace falta una
cuenta de servicio, creada una sola vez:

1. **Google Cloud** (proyecto `rayita-515805`): habilita la *Google Play Android Developer API*,
   crea una cuenta de servicio (sin roles de proyecto) y descarga su llave en JSON.
2. **Play Console → Usuarios y permisos → Invitar usuarios**: invita el correo de esa cuenta de
   servicio con el permiso *Ver información financiera, pedidos y respuestas de encuestas de
   cancelación* y *Administrar pedidos y suscripciones*, para la app Rayita. Puede tardar un rato
   en aplicarse (hasta unas horas).
3. Codifica el JSON y guárdalo como secreto `GOOGLE_PLAY_SERVICE_ACCOUNT_B64` (sin pegarlo en ningún chat):
   `base64 -i cuenta.json | tr -d '\n' | pbcopy`
4. Vuelve a desplegar la API (el workflow escribe el valor en el `.env` del servidor).
5. Crea el producto **`remove_ads`** (no consumible, 49 MXN) en Play Console → *Monetizar con Play*
   → *Productos* → *Productos integrados*. Necesita que la app esté subida a una pista.

Sin el secreto, el endpoint responde 503 ("No se pudo validar la compra ahora") y nadie queda sin
anuncios: es el comportamiento seguro. Para probar compras reales sin cobrarte, agrega tu correo en
Play Console → *Configuración → Pruebas de licencia*.

## Versión web solo para quienes quitaron los anuncios

La web (`rayita.alanbazan.com.mx`) es un extra de la compra "Quitar anuncios":

- La app web manda la cabecera `X-Client: web`. Si la cuenta no tiene la compra, la API de hábitos, marcas y
  estadísticas responde **403** con `code: web_requires_purchase` (`App\Http\Middleware\EnsureWebAccess`).
  `/api/me`, el cierre de sesión y la verificación de correo siguen abiertos para poder mostrar el aviso.
- En la app, esa cuenta ve `WebLockedScreen`: abrir Google Play, "Ya lo compré, actualizar" y "Usar otra cuenta".
- Android no manda la cabecera y no se ve afectado.
- Para abrir la web a todos otra vez: `WEB_REQUIRES_PURCHASE=false` en el `.env` de producción (por defecto es `true`),
  más un nuevo `config:cache`.
- Es un control de producto, no de seguridad: la cabecera la manda el cliente, así que quien llame a la API a mano
  sin ella no se ve frenado.

## Correo de los códigos de verificación

En producción se envía por **SMTP** autenticado con el buzón `support@alanbazan.com.mx`
(el mismo que usa Servixia), que es lo que hace que Outlook/Hotmail acepten los mensajes: el
`sendmail` sin autenticar del hosting compartido no llegaba. Secretos de GitHub:
`MAIL_HOST` (`mail.alanbazan.com.mx`), `MAIL_PORT` (`465`), `MAIL_USERNAME`
(`support@alanbazan.com.mx`) y `MAIL_PASSWORD` (la contraseña del buzón; evita apóstrofos).
Si cambias la contraseña en cPanel, actualízala también en Servixia y en este secreto, y vuelve a
desplegar la API. Sin `MAIL_HOST` el despliegue cae a `sendmail`.

Para comprobar el envío sin tocar cuentas: *Actions → Operación del servidor → `mail-test`*
(correo de prueba con el mailer de producción) y `logs` (errores de envío del servidor). En cPanel →
**Email Deliverability** deja el dominio con SPF y DKIM válidos.

## Cuentas regresivas: push y cron

- **Push (Firebase).** Proyecto `rayita-db484`, app `com.rayita.app`. Crea una cuenta de servicio
  (Configuración del proyecto → Cuentas de servicio → Generar nueva clave privada), conviértela con
  `base64 -i clave.json | tr -d '\n'` y guárdala en el secreto `FCM_SERVICE_ACCOUNT_B64`; luego
  vuelve a desplegar la API. Sin ese secreto el servidor no envía push y la app usa avisos locales.
- **Cron.** Los avisos salen del scheduler de Laravel (`reminders:send`, cada minuto). En cPanel →
  Cron Jobs, una vez por minuto: `/usr/local/bin/php /home/USUARIO/RUTA/artisan schedule:run >> /dev/null 2>&1`.
  Sin cron no sale ningún aviso del servidor (ni push ni correo).

## Primer despliegue

1. En cPanel: crea la base MySQL, su usuario (con todos los privilegios) y la cuenta de correo
   `no-reply@…`. Confirma que `api.rayita…` tenga SSL (AutoSSL).
2. `cp .env.deploy.example .env.deploy` y llénalo (ese archivo nunca se sube al repo).
3. Cargar los secretos (a mano en GitHub o con `deploy/set-github-secrets.sh`).
4. Ejecuta primero **Deploy Web** (sube `deploy.php`) y luego **Deploy API**, desde la pestaña
   Actions (*Run workflow*). Después, cada push a `main` despliega lo que cambió.
5. Comprueba `https://api.rayita.alanbazan.com.mx/api/config`: debe responder 200.

## Qué hace cada flujo

- **Deploy API**: pruebas del backend → `composer install --no-dev` → `api.zip` (código + vendor,
  un solo archivo) → FTP a `rayita_deploy/` → `deploy.php` extrae → sube el `.env` de producción
  **por HTTPS** (no por FTP) → `migrate` → cachés de config/rutas/vistas **en el servidor** → `diag`.
- **Deploy Web**: `flutter analyze` y `flutter test` → `flutter build web --pwa-strategy=none` con la
  URL de la API → agrega `deploy.php` con el token → FTP a `rayita_app/`.
- **Operación del servidor** (Actions → *Run workflow*): `diag`, `migrate-status`, `migrate`,
  `optimize`, `logs` y `set-invite-code` (cambiar el código sin redesplegar).

## Despliegue manual

`./deploy.sh [all|api|web]` hace lo mismo desde tu máquina (requiere php 8.3, composer, zip,
lftp, curl y flutter) usando `.env.deploy`.

## Reglas que salieron de Noxa

- Un solo paso de FTP por destino: dos pasos sobre la misma carpeta se borran entre sí.
- FTP plano (`ftp`); `ftps` falla por TLS con HostGator.
- El `.htaccess` de la web no lleva reglas de `/api` (causó un 500). Sí lleva cabeceras *no-store*.
- No generar cachés de config en el CI: guardan rutas absolutas del runner. Se hacen en el servidor.
- Contraseñas con comilla simple (`'`) no son compatibles con el `.env` generado.

## Panel de estadísticas y página /descargar

- `https://rayita.alanbazan.com.mx/descargar` es la página de los anuncios. Cuenta visitas y clics en
  "Disponible en Google Play" (`POST /api/track`, tabla `landing_events`; sin cookies ni IP, solo un hash diario).
  En el anuncio usa la URL con la campaña: `.../descargar?utm_source=facebook&utm_medium=paid&utm_campaign=reel`.
- `https://rayita.alanbazan.com.mx/admin` es el panel (usuarios, actividad, compras, visitas y clics). Pide la llave
  `ADMIN_KEY`, que se envía en la cabecera `X-Admin-Key` a `GET /api/admin/stats`.
- Para activarlo crea el secreto `ADMIN_KEY` en GitHub (`openssl rand -hex 24`) y vuelve a lanzar **Deploy API**
  (con `deploy.sh`, ponlo en `.env.deploy`). Sin `ADMIN_KEY` el panel responde 404.
- Los bots de Meta y similares se guardan con `is_bot` y no cuentan en las cifras.

## Si algo falla

Actions → **Operación del servidor** → `logs` muestra el final de `storage/logs`, y `diag`
prueba que la API responde. Si ves `forbidden`, el token del secreto no coincide con el que
subió el último despliegue web.
