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

## Pruebas que deben ejecutarse en Supabase y Godot

| ID | Prueba | Resultado esperado |
|---|---|---|
| PD-01 | Iniciar sesión con dos usuarios y consultar sus perfiles. | Cada usuario solo recibe su propia fila. |
| PD-02 | Intentar actualizar el perfil del otro usuario mediante la API. | Supabase deniega o no modifica ninguna fila. |
| PD-03 | Guardar una configuración y volver a iniciar sesión. | Los valores se recuperan correctamente. |
| PD-04 | Completar un nivel y consultar el progreso. | La fila aparece como desbloqueada y completada. |
| PD-05 | Ejecutar el reinicio del progreso. | Se eliminan solo las filas del usuario autenticado. |
| PD-06 | Enviar dos tiempos distintos para una misma luna. | Se conserva únicamente el tiempo menor. |
| PD-07 | Consultar la clasificación sin iniciar sesión. | Solo aparecen luna, alias, tiempo y posición. |
| PD-08 | Eliminar una cuenta de prueba. | Desaparecen Auth, perfil, configuración, progreso y tiempos de esa cuenta. |
| PD-09 | Desconectar internet durante una petición. | El juego muestra un mensaje de falta de conexión. |

El desbloqueo de la segunda luna (RF-13) se comprobará en la lógica del juego a partir de los niveles completados de la primera luna. Esta parte no debe darse por terminada hasta que la pantalla de selección de luna utilice el progreso recuperado de Supabase.

## Estado de verificación

- Revisión estática del código: realizada.
- Ejecución de la migración en el proyecto compartido: realizada el 7 de diciembre de 2026. El editor SQL de Supabase devolvió `Success. No rows returned`.
- Consulta anónima de la clasificación: realizada. La API devolvió HTTP 200 y una lista vacía, sin mostrar datos privados.
- Intento anónimo de reiniciar el progreso: realizado. La API devolvió HTTP 400 con el mensaje `authentication required`, por lo que la operación queda protegida.
- Pruebas desde las pantallas de Godot: pendientes de que las pantallas de perfil, configuración y clasificación estén conectadas.
- Pruebas con dos usuarios: pendientes.

La estructura necesaria ya está instalada, pero la aportación no debe marcarse como completamente verificada hasta registrar los resultados de las pruebas PD-01 a PD-09.
