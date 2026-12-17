# What's Wrong with Earth?

Videojuego de plataformas 2D en pixel art con historia y clasificación en línea.
Proyecto final del módulo de Proyecto del CFGS Desarrollo de Aplicaciones Multiplataforma (CEAC FP, curso 2026-2027).

## Descripción
Año 2034. Un rayo rojo que sale de la cara oculta de la Luna corta las comunicaciones con la Tierra.
Rex, el único superviviente de la misión, llega a la estación lunar en una nave de emergencia y tiene
que cruzar dos lunas para descubrir de dónde viene el rayo. El jugador supera aliens y cristales rojos
saltando, y compite por el mejor tiempo en una clasificación en línea de cada luna.

## Equipo · Grupo 04
- Erik Cordero Avilés: coordinación, diseño de niveles y documentación
- Juan Isidro Caballero Díaz: base de datos
- Jordi Muñoz Sánchez: pruebas

## Tecnologías
- Godot 4.8 y GDScript (renderizador Compatibility, OpenGL 3.3)
- Supabase: PostgreSQL, autenticación y API REST con políticas RLS
- Git, GitHub y GitHub Projects

## Jugar (ejecutables)
Los ejecutables para Windows y Linux están en la sección
[Releases](https://github.com/ecorderoav/WWwE/releases) del repositorio.

**Requisitos:** Windows 10/11 o Linux de 64 bits, tarjeta gráfica compatible con OpenGL 3.3 y conexión a internet.

- **Windows:** descarga `WhatsWrongWithEarth_Windows.zip`, descomprímelo y abre `WhatsWrongWithEarth.exe`.
  Si aparece el aviso de Windows SmartScreen, pulsa *Más información* → *Ejecutar de todas formas*.
- **Linux:** descarga `WhatsWrongWithEarth_Linux.zip`, descomprímelo y ejecuta:
  ```bash
  chmod +x WhatsWrongWithEarth.x86_64
  ./WhatsWrongWithEarth.x86_64
  ```

No hace falta instalar nada más. El manual de usuario completo está en el Anexo A de la memoria.

## Instalación y ejecución desde el código fuente

### Requisitos
- [Godot Engine 4.8](https://godotengine.org/download) o posterior (versión estándar, no la .NET)
- Git o GitHub Desktop para clonar el repositorio

### Pasos
1. Clona el repositorio:
   ```bash
   git clone https://github.com/ecorderoav/WWwE.git
   ```
   O con GitHub Desktop: *File → Clone repository*. Si tienes el código en .zip, descomprímelo.
2. Abre Godot y, en el gestor de proyectos, pulsa **Importar**.
3. Selecciona el archivo `project.godot` y pulsa **Importar y editar**. La primera vez Godot tarda unos segundos en importar los recursos.
4. Pulsa **F5** (o el botón ▶) para ejecutar el juego.

El proyecto ya está conectado a la base de datos del grupo: la URL y la clave pública de Supabase están en
`scripts/autoload/supabase.gd`. Solo se incluye la clave pública; las claves de administración no están en el repositorio.

### Usar otra base de datos de Supabase (opcional)
1. Crea un proyecto en [Supabase](https://supabase.com).
2. En *SQL Editor*, ejecuta en orden los archivos de `supabase/migrations/`.
3. Cambia `URL` y `CLAVE_PUBLICA` en `scripts/autoload/supabase.gd` por los de tu proyecto (*Project Settings → API*).

### Exportar los ejecutables
1. En Godot: *Editor → Gestionar plantillas de exportación → Descargar e instalar*.
2. *Proyecto → Exportar*: el proyecto ya incluye los ajustes **Windows Desktop** y **Linux** (`export_presets.cfg`).
3. Pulsa **Exportar todo** → **Release**. Los ejecutables se guardan en `build/windows/` y `build/linux/` (la carpeta `build/` no se sube al repositorio).

## Controles
| Acción | Flechas (por defecto) | WASD |
|---|---|---|
| Moverse | ← → | A D |
| Saltar (más alto si se mantiene) | Espacio o ↑ | Espacio o W |
| Pasar los diálogos | Espacio o Intro | Espacio o Intro |
| Salir del nivel | Esc | Esc |

Los controles y el volumen se cambian en *Perfil y configuración* y se guardan en la cuenta.

## Estado (T5 · entrega final)
| Funcionalidad | Requisitos | Estado |
|---|---|---|
| Registro con edad mínima de 14 años e inicio de sesión | RF-01, RF-02, RNF-04 | ✅ |
| Perfil: cambiar nombre y contraseña, eliminar la cuenta | RF-03 a RF-05 | ✅ |
| Menú principal | RF-06 | ✅ |
| Dos lunas con un nivel cada una, dos tipos de aliens y cristales | RF-07, RF-08 | ✅ |
| Historia al empezar cada luna y diálogos durante el nivel | RF-09 | ✅ |
| Cronómetro (se pausa en los diálogos) | RF-10 | ✅ |
| Progreso guardado, continuar, desbloquear la luna 2 y reiniciar | RF-11 a RF-14 | ✅ |
| Sonido y controles guardados en la cuenta | RF-15, RF-16 | ✅ |
| Mejor tiempo y clasificación por luna | RF-17, RF-18 | ✅ |
| Tres toques o caída al vacío: se reinicia el nivel | RF-21 | ✅ |
| Segundo nivel por luna y jefe final (opcionales) | RF-19, RF-20 | ❌ No implementado |

## Estructura del repositorio
- `assets/`: gráficos en pixel art (`sprites/`) y sonidos y música (`audio/`).
- `scenes/`: escenas de Godot; `levels/` tiene el nivel y `ui/`, las pantallas.
- `scripts/autoload/`: `supabase.gd` (conexión con la base de datos) y `gestor_partida.gd` (progreso, configuración y navegación).
- `scripts/juego/`: nivel, jugador, enemigos, cronómetro, HUD y datos de las lunas (`niveles.gd`).
- `scripts/pantallas/`: un script por pantalla y `ui_util.gd` con funciones comunes de la interfaz.
- `supabase/migrations/`: SQL con las tablas, las políticas RLS y las funciones de la base de datos.
- `herramientas/`: scripts de Python que generan los gráficos y los sonidos.
- `docs/`: aportaciones de cada integrante a la memoria.
- `export_presets.cfg`: ajustes de exportación para Windows y Linux.
