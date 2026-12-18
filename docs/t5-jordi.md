# T5 - Pruebas del videojuego

## 4.4. Pruebas realizadas

| ID | Prueba | Resultado esperado | Resultado obtenido |
|---|---|---|---|
| PT-01 | Controles con flechas y WASD | El personaje se mueve correctamente con ambos sistemas. | OK |
| PT-02 | Salto largo y salto corto | Manteniendo el botón se consigue un salto más alto; soltándolo antes, uno más corto. | OK |
| PT-03 | Saltar encima de un alien | El alien desaparece y el personaje sobrevive. | OK |
| PT-04 | Contacto con un alien | Se pierde un corazón por contacto y, al perder los tres, el nivel se reinicia. | OK |
| PT-05 | Cristales rojos | Al tocar un cristal rojo se pierde un corazón. | OK |
| PT-06 | Caer al vacío | El nivel se reinicia automáticamente. | OK |
| PT-07 | Diálogos de Rex y del alien | Los diálogos aparecen una sola vez y el cronómetro se detiene mientras se muestran. | OK |
| PT-08 | Cronómetro y nivel completado | El cronómetro funciona y aparece la pantalla de nivel completado mostrando el tiempo. | OK |
| PT-09 | Desbloqueo de la segunda luna | Al completar la primera luna, la segunda se desbloquea. | KO |
| PT-10 | Clasificación | El tiempo conseguido aparece en la clasificación. | KO |
| PT-11 | Volumen de música y efectos | Los controles permiten modificar ambos volúmenes. | OK |
| PT-12 | Rendimiento (FPS) | El juego mantiene aproximadamente 60 FPS. | OK (75 FPS) |

## Incidencias detectadas

- PT-09: La segunda luna permanece bloqueada después de completar la primera.
- PT-10: El tiempo conseguido por el jugador no aparece en la clasificación.

Se adjuntan las capturas de los errores:

- `fallo-pt09.png`
- `fallo-pt10.png`

## Conclusión

La mayoría de las funciones probadas funcionan correctamente. Se han detectado dos problemas: el desbloqueo de la segunda luna y la aparición del tiempo en la clasificación. En la prueba de rendimiento se han observado 75 FPS, por encima del objetivo aproximado de 60 FPS.
