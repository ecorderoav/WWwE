extends Control
## Clasificación de cada luna (RF-18 y CU-04): podio con los tres mejores y lista con el resto.
## Solo muestra el nombre y el tiempo de cada jugador (RNF-03).

const Niveles := preload("res://scripts/juego/niveles.gd")
const ALTURA_PODIO := {1: 46, 2: 32, 3: 22}

var luna := 1
var contenido: VBoxContainer
var botones := {}


func _ready() -> void:
	theme = UIUtil.tema(13)
	UIUtil.poner_fondo(self)
	var v := UIUtil.centro(self)
	v.add_child(UIUtil.etiqueta("Clasificación", 22))
	var selector := HBoxContainer.new()
	selector.alignment = BoxContainer.ALIGNMENT_CENTER
	var grupo := ButtonGroup.new()
	for numero in [1, 2]:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = grupo
		b.text = Niveles.LUNAS[numero].nombre
		b.custom_minimum_size.x = 130
		b.pressed.connect(_cargar.bind(numero))
		selector.add_child(b)
		botones[numero] = b
	v.add_child(selector)
	var marco := UIUtil.panel(8)
	marco.custom_minimum_size = Vector2(440, 215)
	v.add_child(marco)
	contenido = VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 4)
	marco.add_child(contenido)
	var volver := UIUtil.boton("Volver al menú", func(): GestorPartida.ir_a("menu"), 150)
	volver.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(volver)
	botones[1].button_pressed = true
	_cargar(1)


func _cargar(numero: int) -> void:
	luna = numero
	_vaciar()
	contenido.add_child(UIUtil.etiqueta("Cargando...", 13))
	var moon_id: int = GestorPartida.lunas.get(numero, numero)
	var r: Dictionary = await Supabase.obtener_clasificacion(moon_id)
	if not is_inside_tree() or luna != numero:
		return
	_vaciar()
	if not r.ok:
		contenido.add_child(UIUtil.etiqueta("No se ha podido cargar la clasificación.\n" + r.error, 12))
		var reintentar := UIUtil.boton("Reintentar", _cargar.bind(numero), 120)
		reintentar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		contenido.add_child(reintentar)
		return
	var filas: Array = r.datos if r.datos is Array else []
	if filas.is_empty():
		contenido.add_child(UIUtil.etiqueta("Todavía no hay tiempos en esta luna.\n¡Sé el primero en completarla!", 13))
		return
	_crear_podio(filas.slice(0, 3))
	_crear_lista(filas.slice(3, 10))


func _vaciar() -> void:
	for hijo in contenido.get_children():
		hijo.queue_free()


## Podio: segundo, primero y tercero, como en el boceto.
func _crear_podio(filas: Array) -> void:
	var podio := HBoxContainer.new()
	podio.alignment = BoxContainer.ALIGNMENT_CENTER
	podio.add_theme_constant_override("separation", 6)
	podio.custom_minimum_size = Vector2(0, 100)
	for posicion in [2, 1, 3]:
		var columna := VBoxContainer.new()
		columna.alignment = BoxContainer.ALIGNMENT_END
		columna.custom_minimum_size = Vector2(120, 0)
		columna.add_theme_constant_override("separation", 0)
		if posicion <= filas.size():
			var fila: Dictionary = filas[posicion - 1]
			columna.add_child(_etiqueta_jugador(str(fila.username), 13))
			columna.add_child(UIUtil.etiqueta(GestorPartida.formato_tiempo(int(fila.duration_ms)), 12))
		var bloque := ColorRect.new()
		bloque.color = [Color(0.95, 0.78, 0.25), Color(0.75, 0.77, 0.85), Color(0.8, 0.5, 0.3)][posicion - 1]
		bloque.custom_minimum_size = Vector2(110, ALTURA_PODIO[posicion])
		bloque.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var numero := UIUtil.etiqueta(str(posicion), 16)
		numero.add_theme_color_override("font_color", Color(0.1, 0.1, 0.2))
		numero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bloque.add_child(numero)
		columna.add_child(bloque)
		podio.add_child(columna)
	contenido.add_child(podio)


## Lista de la posición 4 a la 10: posición, usuario y tiempo.
func _crear_lista(filas: Array) -> void:
	if filas.is_empty():
		return
	var tabla := GridContainer.new()
	tabla.columns = 3
	tabla.add_theme_constant_override("h_separation", 24)
	tabla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for fila in filas:
		tabla.add_child(UIUtil.etiqueta(str(int(fila.ranking_position)), 12))
		tabla.add_child(_etiqueta_jugador(str(fila.username), 12))
		tabla.add_child(UIUtil.etiqueta(GestorPartida.formato_tiempo(int(fila.duration_ms)), 12))
	contenido.add_child(tabla)


## El nombre del jugador que ha iniciado sesión se resalta en amarillo.
func _etiqueta_jugador(nombre: String, tamano: int) -> Label:
	var l := UIUtil.etiqueta(nombre, tamano)
	if nombre == Supabase.nombre_usuario:
		l.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	return l
