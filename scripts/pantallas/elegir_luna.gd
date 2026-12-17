extends Control
## Elegir luna (RF-07, RF-12 y RF-13). La segunda luna se desbloquea al completar la primera
## y se selecciona por defecto la luna por la que continúa la partida.

const Niveles := preload("res://scripts/juego/niveles.gd")

var seleccion := 1
var botones := {}
var estados := {}
var boton_continuar: Button
var mensaje: Label


func _ready() -> void:
	theme = UIUtil.tema(14)
	UIUtil.poner_fondo(self)
	var v := UIUtil.centro(self)
	v.add_child(UIUtil.etiqueta("Elige una luna", 22))
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 24)
	v.add_child(fila)
	var grupo := ButtonGroup.new()
	for numero in [1, 2]:
		var columna := VBoxContainer.new()
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = grupo
		b.custom_minimum_size = Vector2(150, 100)
		b.icon = load("res://assets/sprites/luna%d.png" % numero)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.text = Niveles.LUNAS[numero].nombre
		b.pressed.connect(_seleccionar.bind(numero))
		columna.add_child(b)
		var estado := UIUtil.etiqueta("", 11)
		estado.custom_minimum_size = Vector2(150, 0)
		estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		columna.add_child(estado)
		fila.add_child(columna)
		botones[numero] = b
		estados[numero] = estado
	mensaje = UIUtil.etiqueta("", 12)
	v.add_child(mensaje)
	var acciones := HBoxContainer.new()
	acciones.alignment = BoxContainer.ALIGNMENT_CENTER
	acciones.add_theme_constant_override("separation", 12)
	acciones.add_child(UIUtil.boton("Volver al menú", func(): GestorPartida.ir_a("menu"), 140))
	boton_continuar = UIUtil.boton("Continuar", _continuar, 140)
	acciones.add_child(boton_continuar)
	v.add_child(acciones)
	_actualizar()
	if not GestorPartida.datos_cargados:
		mensaje.text = "Cargando tu progreso..."
		var r: Dictionary = await GestorPartida.cargar_datos()
		if not is_inside_tree():
			return
		mensaje.text = "" if r.ok else "No se ha podido cargar tu progreso: " + r.error
		_actualizar()
	_cargar_mejores_tiempos()


func _actualizar() -> void:
	for numero in botones:
		var desbloqueada := GestorPartida.luna_desbloqueada(numero)
		botones[numero].disabled = not desbloqueada
		if GestorPartida.luna_completada(numero):
			estados[numero].text = "Completada"
		elif desbloqueada:
			estados[numero].text = "Disponible"
		else:
			estados[numero].text = "Bloqueada: completa la primera luna"
	_seleccionar(GestorPartida.siguiente_luna())


func _seleccionar(numero: int) -> void:
	seleccion = numero
	botones[numero].button_pressed = true


## Muestra el mejor tiempo del jugador en cada luna (a partir de la clasificación pública).
func _cargar_mejores_tiempos() -> void:
	var r: Dictionary = await Supabase.obtener_clasificacion()
	if not is_inside_tree() or not r.ok or not (r.datos is Array):
		return
	for fila in r.datos:
		if str(fila.get("username", "")) != Supabase.nombre_usuario:
			continue
		for numero in estados:
			if str(fila.get("moon_name", "")) == Niveles.LUNAS[numero].nombre:
				estados[numero].text += "\nMejor tiempo: " + GestorPartida.formato_tiempo(int(fila.duration_ms))


func _continuar() -> void:
	if not GestorPartida.luna_desbloqueada(seleccion):
		return
	GestorPartida.luna_actual = seleccion
	GestorPartida.ir_a("historia")
