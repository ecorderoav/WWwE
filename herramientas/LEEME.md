# Herramientas

Scripts de Python que generan los recursos del juego. Godot ignora esta carpeta (`.gdignore`).

- `pixelart.py`: casillas de las dos lunas, astronauta, aliens (verde y saltarín), meta, corazones, lunas y fondos → `assets/sprites/`.
- `sonidos.py`: efectos de sonido (salto, pisar, golpe y victoria) y música en bucle → `assets/audio/`.
- `icono.py`: icono del juego (retrato de Rex con la Tierra reflejada en el visor) → `assets/icono.png` y `assets/icono.ico`.

Se ejecutan con Python 3 (necesitan `pillow` y `numpy`):

```bash
pip install pillow numpy
python herramientas/pixelart.py
python herramientas/sonidos.py
python herramientas/icono.py   # necesita además scipy
```

Los retratos de Rex (a partir de un dibujo de Erik Cordero), el retrato del alien, los cristales y los símbolos del idioma alien se generaron aparte y se incluyen ya hechos en `assets/sprites/`. El uso de IA para crear estos scripts se declara en el Anexo C de la memoria.
