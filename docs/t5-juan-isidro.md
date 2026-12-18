# T5 - Integración de datos y pruebas de seguridad

**Autor:** Juan Isidro Caballero Díaz  
**Grupo:** G04  
**Proyecto:** What's Wrong with Earth?

## Trabajo realizado

En la T5 se ha ampliado el servicio `scripts/autoload/supabase.gd` para que el juego pueda utilizar el modelo de datos creado en la fase de diseño. Además del registro y el inicio de sesión, el servicio incluye ahora operaciones para consultar y actualizar el perfil, cambiar la contraseña, eliminar la cuenta, guardar la configuración, cargar y actualizar el progreso, registrar el mejor tiempo y consultar la clasificación.

Todas las operaciones privadas utilizan el token de la sesión iniciada. Las políticas RLS de Supabase siguen decidiendo qué filas puede consultar o modificar cada jugador. La clasificación se obtiene mediante una función específica que solo devuelve el alias, el tiempo, la posición y el nombre de la luna, sin exponer el correo ni la fecha de nacimiento.

Para el requisito de reiniciar el progreso se ha añadido la migración `supabase/migrations/202612070001_t5_reset_progress.sql`. La función identifica al usuario mediante `auth.uid()` y elimina únicamente sus filas de progreso. El perfil, la configuración y los mejores tiempos no se modifican.

## Funciones incorporadas al servicio

| Función | Requisitos relacionados | Resultado esperado |
|---|---|---|
| `obtener_perfil` | RF-03, RNF-02 | Devuelve solo el perfil del usuario autenticado. |
| `actualizar_nombre_usuario` | RF-03 | Cambia el alias si el formato y la unicidad son válidos. |
| `cambiar_contrasena` | RF-04, RNF-01 | Supabase Auth actualiza la contraseña. |
| `eliminar_cuenta` | RF-05 | Elimina la cuenta y activa el borrado en cascada. |
| `obtener_configuracion` | RF-15, RF-16 | Recupera los volúmenes y controles del jugador. |
| `guardar_configuracion` | RF-15, RF-16 | Guarda valores entre 0 y 100 y los controles. |
| `obtener_progreso` | RF-11, RF-12 | Devuelve los niveles desbloqueados y completados. |
| `guardar_progreso` | RF-11, RF-12 | Inserta o actualiza el progreso de un nivel. |
| `reiniciar_progreso` | RF-14 | Borra únicamente el progreso del usuario actual. |
| `registrar_mejor_tiempo` | RF-17 | Conserva la marca menor de cada luna. |
| `obtener_clasificacion` | RF-18, RNF-03 | Devuelve la clasificación pública sin datos personales. |

## Resultados de las pruebas finales

Las pruebas se realizaron los días 17 y 18 de diciembre de 2026 con dos cuentas temporales. Se comprobó el resultado desde las pantallas de Godot y, cuando era necesario confirmar los datos guardados, también mediante la API de Supabase con la sesión de cada usuario.

| ID | Prueba | Resultado | Observaciones |
|---|---|---|---|
| PR-01 | Registro y creación de datos iniciales | OK | Al registrarse se crearon automáticamente las filas de `players` y `player_settings`, y el juego abrió el menú con el nombre del jugador. |
| PR-02 | Edad mínima | OK | Una fecha correspondiente a 13 años mostró el mensaje «Debes tener al menos 14 años para registrarte» y no creó la cuenta. |
| PR-03 | Nombre repetido | OK | Tras corregir el trigger, el juego permaneció en el registro y avisó de que el nombre ya existía. Supabase devolvió `username already exists`, no creó una cuenta de Auth y el intento posterior de iniciar sesión con esas credenciales fue rechazado. |
| PR-04 | Configuración persistente | OK | Se guardaron los volúmenes 25/35/50. Tras cerrar sesión y volver a entrar, aparecieron los mismos valores. |
| PR-05 | Progreso y desbloqueo | OK de integración | Con la primera luna marcada como completada, la segunda apareció disponible tanto en Supabase como en la pantalla de selección. Falta conservar una captura obtenida al terminar manualmente el nivel completo. |
| PR-06 | Continuar partida | OK | Después de cargar el progreso, el botón «Continuar» abrió directamente la historia de la segunda luna. |
| PR-07 | Mejor tiempo | OK | Un tiempo de 120 segundos no sustituyó al de 90,5 segundos. Después, uno de 60 segundos sí lo mejoró. |
| PR-08 | Clasificación | OK | El podio quedó ordenado por tiempo y solo mostró nombre de usuario y tiempo. La función pública devuelve además la luna y la posición, sin correo ni fecha de nacimiento. |
| PR-09 | Aislamiento entre cuentas | OK | La cuenta B intentó consultar el progreso de la cuenta A y recibió una lista vacía por las políticas RLS. Su propio progreso también estaba vacío. |
| PR-10 | Reiniciar progreso | OK | Se vació `player_progress`, la segunda luna volvió a quedar bloqueada y el tiempo de 60 segundos se mantuvo. El primer intento con una sesión caducada mostró `JWT expired`; al iniciar sesión de nuevo funcionó. |
| PR-11 | Cambiar nombre y contraseña | OK | El cambio de nombre funcionó. Después de cambiar la contraseña, la anterior fue rechazada y la nueva permitió iniciar sesión correctamente. |
| PR-12 | Eliminar cuenta | OK | La cuenta temporal B se eliminó desde el juego. La aplicación volvió al inicio de sesión y las mismas credenciales dejaron de ser válidas. Las claves foráneas con `ON DELETE CASCADE` eliminan sus filas relacionadas. |
| PR-13 | Pérdida de conexión y reintento | Pendiente | Falta realizar la prueba desconectando la red durante el guardado y usando «Reintentar» al recuperarla. |

## Despliegue de Supabase

Para preparar la base de datos se crea un proyecto en Supabase y se ejecutan, en orden, los archivos de `supabase/migrations/` desde el editor SQL. Estas migraciones crean las tablas, las funciones, los triggers y las políticas RLS. El juego se conecta mediante la URL del proyecto y la clave pública o publicable. La clave administrativa no se incluye en el repositorio ni en el ejecutable, porque daría permisos que el jugador no debe tener.

Una vez aplicadas las migraciones, se comprueba que el registro cree el perfil y la configuración inicial, y que las operaciones privadas utilicen el token de la sesión. La clasificación se consulta mediante una función pública limitada a los datos que pueden mostrarse. Antes de entregar conviene probar el proyecto en una instalación limpia y confirmar que las migraciones disponibles reproducen la misma estructura usada durante el desarrollo.

## Incidencias detectadas

- El registro con un nombre repetido creaba inicialmente un alias alternativo. Se corrigió `handle_new_user` para rechazar los nombres duplicados y se añadió la migración `202612180001_enforce_username_rules.sql`, que también unifica el límite máximo de 16 caracteres.
- Las sesiones caducadas devuelven `JWT expired`. Sería recomendable renovar el token con `refresh_token` o enviar al usuario a la pantalla de inicio de sesión con un mensaje claro.
