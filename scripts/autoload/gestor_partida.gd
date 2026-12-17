extends Node
## Estado de la partida: progreso, configuración, luna actual, sonido y controles.
## Se registra como Autoload con el nombre "GestorPartida", después de "Supabase".

const ESCENAS := {
	"inicio_sesion": "res://scenes/ui/inicio_sesion.tscn",
	"menu": "res://scenes/ui/menu_principal.tscn",
	"elegir_luna": "res://scenes/ui/elegir_luna.tscn",
	"historia": "res://scenes/ui/historia.tscn",
	"nivel": "res://scenes/levels/nivel.tscn",
	"clasificacion": "res://scenes/ui/clasificacion.tscn",
	"perfil": "res://scenes/ui/perfil_configuracion.tscn",
}
const CONFIG_POR_DEFECTO := {
	"master_volume": 80, "music_volume": 60, "effects_volume": 80, "controls": {"esquema": "flechas"},
}
const SONIDOS := ["salto", "pisar", "golpe", "victoria"]

var luna_actual := 1
var lunas := {}      # número de luna (1, 2) -> id de la tabla moons
var niveles := {}    # número de luna (1, 2) -> id del nivel 1 de esa luna en la tabla levels
var progreso := {}   # id del nivel -> {"unlocked": bool, "completed": bool}
var configuracion: Dictionary = CONFIG_POR_DEFECTO.duplicate(true)
var datos_cargados := false
var dialogos_vistos := {}   # diálogos ya mostrados en esta partida ("luna-número")

var _sonidos := {}
var _musica: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_crear_buses()
	for nombre in SONIDOS:
		var ruta := "res://assets/audio/%s.wav" % nombre
		if ResourceLoader.exists(ruta):
			var reproductor := AudioStreamPlayer.new()
			reproductor.stream = load(ruta)
			reproductor.bus = "Efectos"
			add_child(reproductor)
			_sonidos[nombre] = reproductor
	if ResourceLoader.exists("res://assets/audio/musica.wav"):
		_musica = AudioStreamPlayer.new()
		_musica.stream = load("res://assets/audio/musica.wav")
		_musica.bus = "Musica"
		add_child(_musica)
		_musica.finished.connect(_musica.play)  # la música se repite en bucle
		_musica.play()
	aplicar_configuracion()


func ir_a(nombre: String) -> void:
	get_tree().change_scene_to_file(ESCENAS[nombre])


## Carga de Supabase las lunas, los niveles, el progreso y la configuración del jugador.
func cargar_datos() -> Dictionary:
	# Las tablas moons y levels son de consulta pública (no hay función propia en Supabase).
	var r_lunas: Dictionary = await Supabase._peticion("/rest/v1/moons?select=id,display_order&order=display_order.asc", HTTPClient.METHOD_GET)
	if not r_lunas.ok:
		return r_lunas
	var r_niveles: Dictionary = await Supabase._peticion("/rest/v1/levels?select=id,moon_id,level_number&level_number=eq.1", HTTPClient.METHOD_GET)
	if not r_niveles.ok:
		return r_niveles
	lunas.clear()
	niveles.clear()
	for fila in r_lunas.datos:
		lunas[int(fila.display_order)] = int(fila.id)
	for numero in lunas:
		for fila in r_niveles.datos:
			if int(fila.moon_id) == lunas[numero]:
				niveles[numero] = int(fila.id)

	var r_progreso: Dictionary = await Supabase.obtener_progreso()
	if not r_progreso.ok:
		return r_progreso
	progreso.clear()
	for fila in r_progreso.datos:
		progreso[int(fila.level_id)] = {"unlocked": bool(fila.unlocked), "completed": bool(fila.completed)}

	var r_config: Dictionary = await Supabase.obtener_configuracion()
	if r_config.ok and r_config.datos is Array and not r_config.datos.is_empty():
		var fila: Dictionary = r_config.datos[0]
		var controles = fila.get("controls", {})
		configuracion = {
			"master_volume": int(fila.get("master_volume", 80)),
			"music_volume": int(fila.get("music_volume", 60)),
			"effects_volume": int(fila.get("effects_volume", 80)),
			"controls": controles if controles is Dictionary and controles.has("esquema") else {"esquema": "flechas"},
		}
	aplicar_configuracion()
	datos_cargados = true
	return {"ok": true, "codigo": 200, "datos": null, "error": ""}


func luna_completada(numero: int) -> bool:
	return niveles.has(numero) and bool(progreso.get(niveles[numero], {}).get("completed", false))


## RF-13 · La primera luna siempre está disponible; la segunda, al completar la primera.
func luna_desbloqueada(numero: int) -> bool:
	if numero == 1:
		return true
	if luna_completada(numero - 1):
		return true
	return niveles.has(numero) and bool(progreso.get(niveles[numero], {}).get("unlocked", false))


## RF-12 · Luna por la que continúa la partida: la primera que no está completada.
func siguiente_luna() -> int:
	for numero in [1, 2]:
		if luna_desbloqueada(numero) and not luna_completada(numero):
			return numero
	return 1


## RF-11, RF-13 y RF-17 · Guarda el nivel completado, desbloquea la siguiente luna y envía el tiempo.
func completar_luna(numero: int, tiempo_ms: int) -> Dictionary:
	if not datos_cargados:
		var r_carga: Dictionary = await cargar_datos()
		if not r_carga.ok:
			return r_carga
	if not niveles.has(numero) or not lunas.has(numero):
		return {"ok": false, "codigo": 0, "datos": null, "error": "No se ha encontrado esta luna en la base de datos."}
	var r: Dictionary = await Supabase.completar_nivel(niveles[numero])
	if not r.ok:
		return r
	progreso[niveles[numero]] = {"unlocked": true, "completed": true}
	var siguiente := numero + 1
	if niveles.has(siguiente) and not luna_desbloqueada(siguiente):
		var r_sig: Dictionary = await Supabase.guardar_progreso(niveles[siguiente], true, false)
		if r_sig.ok:
			progreso[niveles[siguiente]] = {"unlocked": true, "completed": false}
	# La función submit_best_time solo conserva el tiempo si mejora la marca anterior.
	return await Supabase.registrar_mejor_tiempo(lunas[numero], tiempo_ms)


## RF-14 · Reinicia el progreso del jugador (no borra el perfil ni la clasificación).
func reiniciar_progreso() -> Dictionary:
	var r: Dictionary = await Supabase.reiniciar_progreso()
	if r.ok:
		progreso.clear()
	return r


## RF-16 · Guarda la configuración actual en la cuenta del jugador.
func guardar_configuracion() -> Dictionary:
	return await Supabase.guardar_configuracion(
		int(configuracion.master_volume), int(configuracion.music_volume),
		int(configuracion.effects_volume), configuracion.controls)


## Borra los datos de la partida al cerrar sesión o eliminar la cuenta.
func limpiar() -> void:
	lunas.clear()
	niveles.clear()
	progreso.clear()
	configuracion = CONFIG_POR_DEFECTO.duplicate(true)
	datos_cargados = false
	dialogos_vistos.clear()
	luna_actual = 1
	aplicar_configuracion()


## RF-15 · Aplica el volumen de cada bus de audio y el esquema de controles.
func aplicar_configuracion() -> void:
	_poner_volumen("Master", int(configuracion.master_volume))
	_poner_volumen("Musica", int(configuracion.music_volume))
	_poner_volumen("Efectos", int(configuracion.effects_volume))
	_configurar_controles(esquema_controles())


func esquema_controles() -> String:
	return str(configuracion.controls.get("esquema", "flechas"))


func descripcion_controles() -> Dictionary:
	if esquema_controles() == "wasd":
		return {"mover": "A y D", "saltar": "Espacio o W"}
	return {"mover": "las flechas", "saltar": "Espacio o la flecha arriba"}


func sonido(nombre: String) -> void:
	if _sonidos.has(nombre):
		_sonidos[nombre].play()


static func formato_tiempo(ms: int) -> String:
	var minutos := ms / 60000
	var segundos := (ms / 1000) % 60
	var centesimas := (ms / 10) % 100
	return "%02d:%02d.%02d" % [minutos, segundos, centesimas]


func _poner_volumen(bus: String, valor: int) -> void:
	var indice := AudioServer.get_bus_index(bus)
	if indice == -1:
		return
	AudioServer.set_bus_mute(indice, valor <= 0)
	AudioServer.set_bus_volume_db(indice, linear_to_db(clampf(valor / 100.0, 0.001, 1.0)))


func _crear_buses() -> void:
	for nombre in ["Musica", "Efectos"]:
		if AudioServer.get_bus_index(nombre) == -1:
			AudioServer.add_bus()
			var indice := AudioServer.bus_count - 1
			AudioServer.set_bus_name(indice, nombre)
			AudioServer.set_bus_send(indice, "Master")


func _configurar_controles(esquema: String) -> void:
	var teclas := {
		"mover_izquierda": [KEY_A] if esquema == "wasd" else [KEY_LEFT],
		"mover_derecha": [KEY_D] if esquema == "wasd" else [KEY_RIGHT],
		"saltar": [KEY_SPACE, KEY_W] if esquema == "wasd" else [KEY_SPACE, KEY_UP],
	}
	for accion in teclas:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)
		InputMap.action_erase_events(accion)
		for tecla in teclas[accion]:
			var evento := InputEventKey.new()
			evento.physical_keycode = tecla
			InputMap.action_add_event(accion, evento)
