# Publicar Rayita en Google Play

## 1. Llave de subida (upload key)

El `.aab` se firma con una llave propia, creada una sola vez:

| Qué | Dónde |
| --- | --- |
| Llave | `~/.android/rayita-upload/upload-keystore.jks` (alias `upload`) |
| Datos y contraseña | `app/android/key.properties` (en `.gitignore`, permisos 600) |

- **Nada de esto va al repositorio.** `android/.gitignore` ignora `key.properties`, `*.jks` y `*.keystore`.
- **Haz copia de seguridad hoy**: guarda el `.jks` y la contraseña (de `key.properties`) en un gestor de
  contraseñas o en una memoria cifrada. Si los pierdes hay que pedirle a Google que restablezca la llave
  de subida (trámite con soporte de Play).
- En otra computadora o en CI no existe `key.properties`: el build cae a la llave de depuración, que sirve
  para probar pero Google Play rechaza. `tool/build_release.sh appbundle` se niega a generar un `.aab` así.

## 2. Versión

En `app/pubspec.yaml`: `version: 1.0.0+1`. Lo que va tras el `+` es el *versionCode*: **cada subida a Play
necesita uno mayor** (`+2`, `+3`…). La parte `1.0.0` es la que ve la gente.

## 3. Compilar

**Anuncios reales de AdMob.** Los dos IDs son públicos (van dentro de la app) y salen de tu consola de AdMob:
el *App ID* (con `~`) y el *ID del bloque de banner* (con `/`). Sin ellos se usan los de PRUEBA de Google,
que no generan ingresos, y un `.aab` se niega a generarse (salvo `ALLOW_TEST_ADS=1`, para una prueba interna).

```bash
ADMOB_APP_ID=ca-app-pub-XXXX~YYYY ADMOB_BANNER_ID=ca-app-pub-XXXX/ZZZZ app/tool/build_release.sh appbundle
```

El script comprueba que los dos sean del mismo publicador y que no sean los de prueba.

```bash
app/tool/build_release.sh appbundle     # .aab para Google Play (ofuscado, con R8)
app/tool/build_release.sh apk           # APK para instalar directo en un teléfono
```

Salidas: `app/build/app/outputs/bundle/release/app-release.aab`, símbolos de Dart en
`app/build/symbols/<versión>/` y el mapa de R8 en `app/build/app/outputs/mapping/release/mapping.txt`.
Conserva símbolos y mapa de cada versión publicada.

## 4. Google Play Console

1. **Cuenta de desarrollador** (pago único de unos 25 USD, con verificación de identidad). Si es una cuenta
   personal nueva, Google suele pedir una **prueba cerrada con unos 12 testers durante 14 días** antes de
   poder publicar en producción. Confírmalo en tu consola, porque las cifras cambian.
2. **Crear la app**: nombre *Rayita*, idioma predeterminado, tipo *App*, gratuita.
3. **Play App Signing**: al subir el primer `.aab` acepta que Google administre la llave final. Tu llave de
   subida solo identifica tus subidas.
4. **Ficha de la tienda, política de privacidad, seguridad de los datos, clasificación, público objetivo y
   anuncios**: todo está escrito, con los textos para copiar, en `docs/PLAY_STORE_LISTING.md`. La app
   **contiene anuncios** (Google AdMob) y una compra dentro de la app ("Quitar anuncios"), y la ficha debe
   decirlo: declarar lo contrario hace que Play rechace la versión.
5. **Gráficos**: ícono y gráfico de funciones en `docs/store/` (se regeneran con
   `python3 app/tool/make_store_graphics.py`). Las capturas de teléfono se toman de la app real.
6. **Eliminación de cuenta** (ya implementada): dentro de la app, menú **Cuenta → Eliminar cuenta**
   (se confirma escribiendo el correo). URL pública que Play pide para solicitarla:
   `https://rayita.alanbazan.com.mx/eliminar-cuenta` (en inglés: `/delete-account`). Pégala en
   *Contenido de la app → Seguridad de los datos → Eliminación de datos*.
7. Probar primero en **prueba interna**, luego **cerrada** y al final **producción**.

## 5. Inicio de sesión con Google en la versión publicada

Cada llave de firma tiene su huella SHA-1 y necesita su propio cliente Android en Google Cloud
(proyecto `rayita-515805`, paquete `com.rayita.app`):

| Para | Huella |
| --- | --- |
| APK de depuración (pruebas en tu teléfono, ya creada) | `~/.android/debug.keystore` |
| APK firmado con la llave de subida (instalar sin Play) | la de `upload-keystore.jks` |
| **Versión de Google Play** | Play Console → *Integridad de la app* → *Firma de apps* → certificado de firma |

Sin el cliente de la huella de Play, Google funcionaría en tu teléfono y **fallaría en la tienda**.

## 6. Después de publicar

- Sube a Play Console el `mapping.txt` y los símbolos de la versión, para leer los fallos ofuscados.
- Cada actualización: sube el `+N` de `pubspec.yaml`, compila el `.aab` y súbelo.

## 7. Publicar automáticamente (GitHub Actions o desde tu Mac)

Dos formas, equivalentes. Las dos compilan el `.aab` firmado con la llave de subida y lo suben a Play
con la API de Google. **Google sigue revisando cada versión**: se automatiza la subida, no la revisión.

- **GitHub Actions**: *Actions → Publicar en Google Play → Run workflow* (`.github/workflows/deploy-play.yml`).
  Elige la pista (`internal` o `production`) y el estado: `draft` (borrador, lo envías tú a revisión),
  `completed` (a todos en cuanto se apruebe) o `inProgress` (solo una fracción, ej. `0.1` = 10 %).
- **Desde tu Mac**: `app/tool/deploy_play.sh [internal|production] [draft|completed]`
  (requiere `brew install fastlane`; guarda copia en `~/rayita-release/<versión>/`).

Antes de cada publicación **sube el `+N` de `app/pubspec.yaml`**: Play rechaza un código de versión repetido.
Se recomienda empezar con `internal` + `draft` hasta que el flujo te dé confianza.

### Cuenta de servicio que publica (distinta de la de compras)

1. Google Cloud (proyecto `rayita-515805`) → *IAM → Cuentas de servicio* → crea `rayita-play-publisher`
   → *Claves* → crea una clave JSON. Guárdala fuera del repo (ej. `~/.android/rayita-play-publisher.json`).
2. Play Console → *Usuarios y permisos* → *Invitar usuarios* → pega el correo de esa cuenta →
   permisos de la app Rayita: **Publicar versiones en pistas de prueba** y **Lanzar apps a producción**
   (no le des finanzas ni administración). Puede tardar unos minutos en aplicar.
3. Para la API, *APIs y servicios* debe tener habilitada **Google Play Android Developer API**
   (ya lo está si la verificación de compras funciona).

### Secretos de GitHub (Settings → Secrets and variables → Actions)

| Secreto | Valor |
| --- | --- |
| `PLAY_PUBLISH_SA_JSON` | contenido completo del JSON de `rayita-play-publisher` |
| `UPLOAD_KEYSTORE_B64` | `base64 -i ~/.android/rayita-upload/upload-keystore.jks \| pbcopy` |
| `UPLOAD_STORE_PASSWORD` | `storePassword` de `android/key.properties` |
| `UPLOAD_KEY_PASSWORD` | `keyPassword` de `android/key.properties` |
| `UPLOAD_KEY_ALIAS` | `upload` |
| `ADMOB_APP_ID` | `ca-app-pub-…~…` (el real) |
| `ADMOB_BANNER_ID` | `ca-app-pub-…/…` (el real) |

El workflow reconstruye la llave en el runner y la borra al terminar; nunca entra al repositorio.
Los símbolos de Dart y el `mapping.txt` quedan como artefacto de la ejecución (90 días); además se suben
a Play junto con el `.aab`. Para la copia permanente, descárgalos a `~/rayita-release/<versión>/`.
