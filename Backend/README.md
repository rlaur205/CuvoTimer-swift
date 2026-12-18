# Salas locales

Requiere Node.js 22 o posterior. Ejecuta `npm ci` y después `npm test` para verificar el servidor local. Para iniciarlo manualmente usa `npm run dev`.

`POST /v1/rooms` crea una sala y devuelve `version`, `code` y `hostToken`. Los códigos tienen seis caracteres del alfabeto `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`. `GET /v1/rooms/{codigo}` permite verificar que una sala exista y devuelve su código normalizado. Conecta a `GET /v1/rooms/{codigo}/connect?name={nombre}` mediante WebSocket. El anfitrión añade el encabezado `X-Cuvo-Host-Token` con su credencial; sin encabezado se conecta como invitado. Cada cliente recibe eventos JSON `room_state` con versión y participantes conectados, cuyos roles son `host` o `guest`. El nombre admite hasta 30 caracteres. Una sala desconocida devuelve `room_not_found` con HTTP 404. Los códigos se aceptan indistintamente en mayúsculas y minúsculas y se siguen reconociendo los UUID de salas existentes.

Las salas persisten en el almacenamiento local de Wrangler. Los participantes representan conexiones activas y cambian al desconectarse.

Después de publicar el Worker de salas de pruebas, ejecuta `npm run verify:rooms -- <URL_DEL_WORKER_DE_PRUEBAS>`. La prueba crea una sala 4×4 con tres participantes, verifica la categoría desde el primer mensaje y la vuelve a comprobar al avanzar y reconectar.

El anfitrión inicia una ronda 3×3 enviando `POST /v1/rooms/{codigo}/round` con `X-Cuvo-Host-Token` y el cuerpo `{ "scramble": "R U R'" }`. La respuesta contiene `version` y `round` con `id` y `scramble`. Las actualizaciones `room_state` incluyen `round`, con valor `null` antes de empezar. La primera ronda queda guardada en la sala; los reintentos devuelven la misma ronda y los jugadores que se reconectan reciben el mismo scramble.

Cada jugador guarda un UUID v4 al iniciar el intento y lo envía como `attemptId` junto con `roundId` en `POST /v1/rooms/{codigo}/round/status` y `POST /v1/rooms/{codigo}/round/result`. El servidor reserva el primer identificador recibido para ese jugador y ronda. Reenviar el mismo identificador permite continuar la inspección, confirmar un tiempo o recuperar el intento como DNF. Un identificador diferente recibe HTTP 409 `attempt_conflict`. Las rondas nuevas requieren una versión de la app que envíe este campo. Las rondas guardadas antes del cambio conservan sus resultados y pueden completarse con el formato anterior si el intento aún carece de identificador.

## Cuentas con Apple y Google

El Worker `wrangler.accounts.jsonc` usa Apple y Google para iniciar sesión. Aplica las migraciones `0001` a `0004`, configura `AUTH_PEPPER` como secreto estable de al menos 32 caracteres y establece `GOOGLE_CLIENT_IDS` y `APPLE_CLIENT_IDS` como listas separadas por comas de los identificadores de cliente autorizados. Cada proveedor valida la firma del token con sus claves públicas, además de issuer, audiencia, vencimiento y nonce. La base D1 de cuentas debe ser la misma que utiliza la app para consultar sus sesiones.

`POST /v1/auth/challenge` recibe `{ "provider": "google", "purpose": "signin" }` y devuelve `challengeId` y `nonce`. El cliente pasa el nonce al proveedor y envía el token de identidad a `POST /v1/auth/provider` con `provider`, `challengeId` e `idToken`. La respuesta contiene `token` y `user`, con `email` y `username` opcionales. Las sesiones de 30 días usan el mismo encabezado Bearer que el Worker anterior.

Para vincular otra identidad, el cliente autenticado pide un challenge con `purpose: "link"` y el encabezado Bearer, y después envía los mismos campos a `POST /v1/auth/link` con la misma sesión. La identidad de un proveedor ya asociada a otra cuenta devuelve `identity_in_use`. Las cuentas no se fusionan por correo.

El inicio con Apple en Android requiere configurar un Services ID y un dominio HTTPS con URL de retorno para el flujo web de Apple. Ese flujo de redirección todavía necesita implementarse en el cliente Android y el servidor. Las pruebas de tokens usan claves RSA locales y no verifican la configuración real de Apple o Google.

## Inicio de sesión local heredado

Las instrucciones siguientes se refieren al Worker de salas y al entorno de pruebas heredado. El Worker público de cuentas ya no expone el inicio por correo.

Ejecuta `npm run migrate:local` una vez y después `npm run dev`. El modo local devuelve el código de verificación como `debugCode` en la respuesta, sin enviar correos. No uses `AUTH_MODE=local` ni la clave de desarrollo para un despliegue.

CuvoTimer usa el servidor remoto de cuentas en Debug. Para probar el servidor local en el simulador, configura `CUVO_AUTH_BASE_URL=http://localhost:8787` como variable de entorno en el esquema de Xcode. La interfaz actual usa los proveedores Apple y Google. Las rutas de correo que se describen abajo pertenecen al flujo heredado.

El cliente envía JSON a estos endpoints:

- `POST /v1/auth/code` con `{ "email": "persona@ejemplo.com" }` devuelve `challengeId` y, en local, `debugCode`. Los códigos caducan a los diez minutos.
- `POST /v1/auth/verify` con `challengeId` y `code` devuelve `token` y `user` con `id`, `email` y `username`. Un usuario nuevo tiene `username: null`.
- `GET /v1/auth/me` devuelve `user` y `PATCH /v1/auth/profile` con `{ "username": "Rico" }` actualiza el nombre visible. Ambos reciben `Authorization: Bearer <token>`.
- `POST /v1/auth/logout` con el mismo encabezado revoca la sesión. Las sesiones caducan después de 30 días.
- `POST /v1/auth/email/code` con sesión y `{ "email": "nuevo@ejemplo.com" }` envía un código al correo nuevo. `POST /v1/auth/email/verify` con la misma sesión y `{ "challengeId": "...", "code": "..." }` confirma el cambio y devuelve `user`. El ID y las sesiones de la cuenta se conservan. Si el correo pertenece a otra cuenta, la confirmación devuelve `email_in_use`.

Los errores JSON incluyen `error`. Los valores son `invalid_email`, `invalid_code`, `invalid_username`, `unauthorized`, `rate_limited`, `delivery_failed`, `auth_unavailable` y `not_found`. El servidor acepta cinco intentos por código y limita solicitudes por correo y dirección IP.

El inicio por correo anterior requería `RESEND_API_KEY` y un remitente verificado. Las rutas y migraciones anteriores se conservan para las pruebas heredadas. Las compras y el límite de dispositivos están pendientes.

## Entorno de prueba para iPhone físico

`wrangler.staging.jsonc` configura el Worker `cuvotimer-auth-staging` y una base D1 independiente con el mismo nombre. El identificador de la base es de ejemplo y debe reemplazarse por el de la base creada para pruebas. Este Worker solo expone autenticación y acepta solicitudes de código para el correo configurado en el secreto `AUTH_TEST_EMAIL`. Resend limita el remitente de prueba `onboarding@resend.dev` al correo de la cuenta de Resend.

El entorno requiere configurar también los secretos `RESEND_API_KEY` y `AUTH_PEPPER`. Usa un secreto estable y distinto al de otros entornos. Una vez creados los recursos de prueba, aplica `migrations/0001_auth.sql` a la base de pruebas y publica usando `--config wrangler.staging.jsonc`. La URL HTTPS resultante se configura en la app para probar desde el teléfono. La configuración no crea recursos ni publica cambios por sí sola.

La migración `0002_email_change.sql` prepara el cambio de correo. Las rutas de cambio están desactivadas en este entorno de prueba, que solo admite un destinatario de Resend. Para probar el flujo completo localmente usa `npm run migrate:local` y `npm run dev`.

## Recuperación de cuenta

Requiere aplicar la migración `0003_recovery.sql`. Una sesión autenticada solicita `POST /v1/auth/recovery/generate` y recibe un código de 128 bits una sola vez. Generar otro invalida el anterior. El servidor guarda únicamente su HMAC.

Sin sesión, `POST /v1/auth/recovery/code` recibe `{ "recoveryCode": "...", "email": "nuevo@ejemplo.com" }` y envía un código de verificación al correo nuevo. `POST /v1/auth/recovery/verify` recibe `challengeId` y `code`, conserva la cuenta, actualiza el correo, invalida el código de recuperación y las sesiones anteriores, y devuelve `token` y `user`. Un código erróneo o un correo ocupado no consumen el código de recuperación. Las rutas de recuperación están bloqueadas en staging.
