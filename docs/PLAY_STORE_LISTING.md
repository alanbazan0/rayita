# Ficha de Rayita en Google Play

Todo lo que se pega en Play Console, en el orden en que lo pide. Los textos de cada campo van en bloques
de código para copiarlos tal cual; los límites de Play están entre paréntesis. Los gráficos están en
`docs/store/` (se regeneran con `python3 app/tool/make_store_graphics.py`).

> **Lo que sube a Play:** `app-release.aab`, versión `1.0.0` con código `4`, firmado con la llave de
> subida y con los anuncios reales de AdMob. Copia estable: `~/rayita-release/1.0.0+4/app-release.aab`.
> **No uses el de la versión `3`**: se cerraba al abrir (ver `docs/RELEASE_ANDROID.md`).

## 1. Datos de la app (*Crear app*)

| Campo | Valor |
| --- | --- |
| Nombre | Rayita: Hábitos día a día |
| Idioma predeterminado | Español (Latinoamérica) – es-419 |
| Tipo | App (no juego) |
| Gratis o de pago | **Gratis** (la compra "Quitar anuncios" es un producto dentro de la app) |
| Categoría | Productividad |
| Correo de contacto | support@alanbazan.com.mx |
| Sitio web | https://alanbazan.com.mx |
| Política de privacidad | https://rayita.alanbazan.com.mx/privacidad |

El sitio web debe ser el mismo dominio donde está `app-ads.txt` (`https://alanbazan.com.mx/app-ads.txt`), para
que AdMob verifique a tu publicador.

Elige la categoría **Productividad**, no *Salud y bienestar*: esta última activa declaraciones de salud que la
app no necesita. En las etiquetas escoge las que más se acerquen a *seguimiento de hábitos* y *productividad*.

## 2. Ficha principal — español (es-419)

**Nombre de la app** (máx. 30; son 25):

```
Rayita: Hábitos día a día
```

**Descripción breve** (máx. 80):

```
Registra hábitos y rachas con rayitas, un día a la vez.
```

**Descripción completa** (máx. 4000):

```
Rayita te ayuda a construir hábitos día a día, rayita por rayita.

Marca cada día que cumples y mira crecer tu conteo con las clásicas rayitas: cuatro verticales y una tachada por cada cinco días. Sin presión ni complicaciones: abres la app, marcas el día y sigues.

LO QUE PUEDES HACER
• Crea tus hábitos con nombre, color e ícono.
• Marca el día de hoy con un toque, y quita la marca si te equivocas.
• Elige los días de la semana en que aplica cada hábito (por ejemplo, solo de lunes a viernes) para que los fines de semana no rompan tu racha.
• Sigue tu racha actual y tu racha más larga.
• Ponte una meta: por número de días o por fechas, y decide qué pasa si fallas un día (reiniciar o seguir acumulando).
• Fija la fecha en que empezó tu reto, aunque ya llevaras días: tus rayitas y tu avance cuentan desde ahí, y en el calendario se distinguen los días anteriores.
• Revisa el mes en un calendario y corrige días anteriores cuando lo necesites.
• Mira tu cuaderno de rayitas: una línea por mes con todo tu historial.
• Elige cómo ver tus hábitos: tarjetas bajas, tarjetas anchas o lista.
• Entra con tu correo o con tu cuenta de Google. Tus hábitos se guardan en tu cuenta.
• Disponible en español e inglés.

TU PRIVACIDAD
Solo guardamos lo necesario: tu cuenta y tus hábitos. No pedimos acceso a tu ubicación, contactos, fotos, cámara ni micrófono. Puedes eliminar tu cuenta y todos tus datos desde la app, en Cuenta → Eliminar cuenta.

ANUNCIOS Y COMPRAS
Rayita es gratis y muestra un banner de publicidad de Google AdMob. Con un pago único ("Quitar anuncios") los desactivas para siempre, en todos tus dispositivos Android.

¿Dudas o ideas? Escríbenos a support@alanbazan.com.mx.
```

**Novedades de esta versión** (máx. 500):

```
Primera versión: hábitos con rayitas, rachas, metas con fecha de inicio editable, cuaderno mensual, inicio de sesión con Google y opción de quitar anuncios.
```

## 3. Ficha — inglés (en-US)

**App name** (max 30; 21):

```
Rayita: Habit Tracker
```

**Short description** (max 80):

```
Track habits and streaks with tally marks, one day at a time.
```

**Full description** (max 4000):

```
Rayita helps you build habits one day at a time, one tally mark at a time.

Mark every day you follow through and watch your count grow with classic tally marks: four vertical lines and a slash for every five days. No pressure, no clutter: open the app, mark the day and move on.

WHAT YOU CAN DO
• Create habits with a name, color and icon.
• Mark today with a tap, and clear it if you make a mistake.
• Choose which days of the week each habit applies to (for example, weekdays only) so weekends don't break your streak.
• Follow your current streak and your longest streak.
• Set a goal: by number of days or by dates, and decide what happens if you miss a day (restart or keep accumulating).
• Set the date your challenge started, even if you already have days behind you: your tally marks and progress count from there, and earlier days are shown differently on the calendar.
• Review the month on a calendar and fix earlier days whenever you need to.
• Read your tally notebook: one line per month with your whole history.
• Pick how to see your habits: short cards, wide cards or a list.
• Sign in with your email or your Google account. Your habits are saved to your account.
• Available in Spanish and English.

YOUR PRIVACY
We only keep what's needed: your account and your habits. We never ask for your location, contacts, photos, camera or microphone. You can delete your account and all your data from the app, under Account → Delete account.

ADS AND PURCHASES
Rayita is free and shows an advertising banner from Google AdMob. A one-time purchase ("Remove ads") turns them off for good, on all your Android devices.

Questions or ideas? Write to support@alanbazan.com.mx.
```

**What's new** (max 500):

```
First release: habits with tally marks, streaks, goals with an editable start date, a monthly notebook, Google sign-in and an option to remove ads.
```

## 4. Gráficos

| Qué | Archivo | Requisito de Play |
| --- | --- | --- |
| Ícono | `docs/store/icon-512.png` | 512 × 512, PNG, hasta 1 MB |
| Gráfico de funciones (es) | `docs/store/feature-graphic-es.png` | 1024 × 500, PNG o JPG |
| Gráfico de funciones (en) | `docs/store/feature-graphic-en.png` | 1024 × 500, PNG o JPG |
| **Capturas de teléfono** | `docs/store/screenshots/es-419/` y `docs/store/screenshots/en-US/` | de 2 a 8; 1080 × 1920 (9:16), PNG |

### Capturas (ya generadas)

Son capturas **reales de la app** (la misma versión que se publica) en un emulador Android de 1080 × 1920,
con datos de demostración y sin el banner de anuncios. Seis por idioma, en este orden:

| # | Español (`es-419`) | Inglés (`en-US`) | Qué muestra |
| --- | --- | --- | --- |
| 1 | `1-pantalla-principal.png` | `1-home.png` | Hábitos con rayitas, rachas y la meta ("6 en la meta") |
| 2 | `2-meta-y-cuaderno.png` | `2-goal-and-notebook.png` | Meta, cuaderno con los días anteriores en suave y leyenda |
| 3 | `3-calendario.png` | `3-calendar.png` | Calendario con días dentro y fuera de la meta |
| 4 | `4-editar-habito-con-meta.png` | `4-edit-habit-goal.png` | Meta con **fecha de inicio editable** |
| 5 | `5-vista-ancha.png` | `5-wide-view.png` | Vista ancha, una tarjeta por renglón |
| 6 | `6-bienvenida.png` | `6-welcome.png` | Pantalla de bienvenida |

Sube las seis de cada carpeta a su idioma en *Presencia en la tienda → Ficha de la tienda principal*
(en *Capturas de pantalla del teléfono*). Los datos son de ejemplo (usuario "Ana Pérez"); no hay datos reales.

> La app real muestra un banner de anuncio al pie. Las capturas no lo llevan para que se aprecie el contenido;
> si prefieres que reflejen exactamente lo que se ve, toma una o dos con la versión instalada desde Play.

Para regenerarlas: servidor local con una base de demostración y la app de depuración en un emulador a
1080 × 1920 (`adb shell wm size 1080x1920`), compilada con `--dart-define=ADS=false`.

## 5. Compra dentro de la app (*Monetizar con Play → Productos → Productos integrados*)

| Campo | Valor |
| --- | --- |
| ID del producto | `remove_ads` (exactamente así; la app lo busca con ese nombre) |
| Nombre | Quitar anuncios |
| Descripción | Pago único. Quita el banner de publicidad para siempre, en todos tus dispositivos Android. |
| Precio base | 49 MXN |
| Estado | **Activo** |

Para la ficha en inglés: *Remove ads* / *One-time payment. Removes the ad banner for good, on all your Android devices.*

Después de activarlo, falta la cuenta de servicio para que el servidor valide la compra (ver
`docs/DEPLOYMENT.md`, sección *Compra de "Quitar anuncios"*). Sin ella la compra responde "No se pudo validar".

## 6. Contenido de la app

### Política de privacidad
`https://rayita.alanbazan.com.mx/privacidad` (ya menciona anuncios, compra y foto de perfil).

### Acceso a la app
Marca **"Todas o algunas funciones están restringidas"** y da una cuenta de prueba:

- Crea una cuenta nueva con un correo alterno que controles, **verifica el correo con el código** y comprueba
  que entra. El revisor de Google no puede recibir el código, por eso la cuenta debe estar verificada.
- Pon ahí el correo y la contraseña. **No uses tu cuenta real** y no guardes esos datos en el repositorio.
- Instrucciones: *"Inicia sesión con el correo y la contraseña indicados (en la pantalla de bienvenida, botón «Entrar»; en inglés, «Sign in»). La
  cuenta ya tiene hábitos de ejemplo."*

### Anuncios
**Sí, la app contiene anuncios** (Google AdMob, un banner).

### ID de publicidad
**Sí.** Uso: *Publicidad o marketing*. El manifiesto de la versión de release ya declara
`com.google.android.gms.permission.AD_ID` (verificado en el build).

### Público objetivo y contenido
- Grupos de edad: **13–15, 16–17 y 18 o más**. No marques menores de 13: la política de privacidad dice que
  la app no está dirigida a menores de esa edad.
- ¿Atrae a niños? **No.**
- En AdMob, opcional: limita el contenido de anuncios a *G* o *PG* (*Configuración → Bloqueo de anuncios →
  Filtros de contenido*).

### Clasificación de contenido (cuestionario IARC)
Categoría: **Utilidad, productividad, comunicación u otra**. Responde **No** a violencia, sexo, lenguaje
vulgar, drogas, apuestas y contenido generado por usuarios que se comparta con otros (los hábitos son privados).
Compras de bienes digitales: **Sí**. Resultado esperado: apta para todo público (PEGI 3 / ESRB Everyone).

### Otras declaraciones
- App de gobierno: **No**. Funciones financieras: **No**. App de noticias: **No**. COVID-19: **No**.
- Declaración de apps de salud: **No** aplica (es un registro de hábitos, no ofrece funciones de salud).

## 7. Seguridad de los datos

**¿Recopila o comparte datos?** Sí. **¿Cifrado en tránsito?** Sí (HTTPS).
**¿Pueden pedir que se eliminen?** Sí: en la app (*Cuenta → Eliminar cuenta*) y en
`https://rayita.alanbazan.com.mx/eliminar-cuenta`.

| Tipo de dato | Recopilado | Compartido | Para qué | ¿Obligatorio? |
| --- | --- | --- | --- | --- |
| Nombre | Sí | No | Funciones de la app, cuenta | Sí |
| Correo electrónico | Sí | No | Funciones de la app, cuenta | Sí |
| ID de usuario (ID de cuenta, ID de Google) | Sí | No | Funciones de la app, cuenta | Sí |
| Fotos (la dirección de tu foto de Google; no se guarda la imagen) | Sí | No | Funciones de la app | No (solo con Google) |
| Otro contenido generado por el usuario (hábitos y marcas) | Sí | No | Funciones de la app | Sí |
| Historial de compras (token y pedido de "Quitar anuncios") | Sí | No | Funciones de la app (validar la compra) | No (solo si compras) |
| ID de dispositivo u otros (ID de publicidad) | Sí | **Sí, con Google AdMob** | Publicidad, prevención de fraude | Sí |

**Datos del SDK de anuncios.** AdMob recopila además datos propios (interacciones con la app, diagnósticos,
ubicación aproximada por IP). Declara exactamente lo que indica la tabla oficial de Google para ese SDK y
revísala antes de enviar: <https://developers.google.com/admob/android/privacy/play-data-disclosure>.
Si algo no coincide con esta tabla, manda lo de Google.

No se recopilan: ubicación precisa, contactos, mensajes, fotos o videos del dispositivo, audio, datos de salud
ni información de pago (la tarjeta la procesa Google Play).

## 8. Orden recomendado

1. Crear la app y llenar esta ficha (secciones 1 a 4).
2. Subir el `.aab` (`1.0.0+3`) a una **prueba interna** y publicarla.
3. Crear el producto `remove_ads` (sección 5) y agregarte como **probador de licencia**
   (*Configuración → Pruebas de licencia*).
4. Contenido de la app (secciones 6 y 7) y cuenta de servicio para validar la compra.
5. **Prueba cerrada**: si tu cuenta de desarrollador es personal y reciente, Google suele exigir unos
   12 testers durante 14 días antes de dejarte publicar. Confírmalo en tu consola. La prueba interna no cuenta.
6. Crear el cliente Android de Google Sign-In con la huella de *Firma de apps* (ver
   `docs/RELEASE_ANDROID.md`, sección 5). Sin él, el inicio de sesión con Google falla en la versión de la tienda.
7. Producción.

## 9. Lista de comprobación antes de enviar a revisión

- [ ] Ícono, gráfico de funciones y las 6 capturas subidos, en español y en inglés.
- [ ] Anuncios: **Sí**; ID de publicidad: **Sí**; seguridad de los datos completa y revisada contra la tabla de AdMob.
- [ ] Cuenta de prueba creada, verificada y puesta en *Acceso a la app*.
- [ ] Producto `remove_ads` activo y cuenta de servicio configurada en GitHub.
- [ ] `app-ads.txt` responde en `https://alanbazan.com.mx/app-ads.txt` (hecho) y el sitio web de la ficha es ese dominio.
- [ ] Mensaje de consentimiento de AdMob (UE y Reino Unido) publicado.
- [ ] Copia de `mapping.txt` y de `1.0.0_4` guardada fuera del Mac (hay una copia en `~/rayita-release-symbols/1.0.0_4/`).
