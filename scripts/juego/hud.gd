extends CanvasLayer
## Interfaz durante el juego: corazones (toques), cronómetro, textos de la historia
## en la parte inferior (RF-09) y pantalla de nivel completado.

signal continuar_pulsado
signal reintentar_pulsado
signal conversacion_terminada

const OSCURO := Color("232524")
const CLARO := Color("eef3ee")

var corazones: Array[TextureRect] = []
var tiempo: Label
var dialogo: PanelContainer
var dialogo_texto: Label
var aviso: Label
var completado: CenterContainer
var completado_tiempo: Label
var completado_toques: Label
var estado: Label
var boton_continuar: Button
var boton_reintentar: Button
var _lleno: AtlasTexture
var _vacio: AtlasTexture
var _animacion_dialogo: Tween

# Diálogos con retrato (Rex y los aliens)
var conversacion: PanelContainer
var retrato: TextureRect
var nombre: Label
var texto_conversacion: Label
var simbolos: HBoxContainer
var _lineas: Array = []
var _indice := 0
var _escribiendo := false
var _animacion_texto: Tween
var _tiempo_boca := 0.0
var _retratos := {}
var _glifos: Array[AtlasTexture] = []


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS   # los diálogos funcionan con el juego en pausa
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = UIUtil.tema(12)
	add_child(raiz)

	# Corazones: uno por cada toque que le queda al jugador.
	var textura: Texture2D = load("res://assets/sprites/corazon.png")
	_lleno = AtlasTexture.new()
	_lleno.atlas = textura
	_lleno.region = Rect2(0, 0, 16, 16)
	_vacio = AtlasTexture.new()
	_vacio.atlas = textura
	_vacio.region = Rect2(16, 0, 16, 16)
	var fila := HBoxContainer.new()
	fila.position = Vector2(8, 6)
	raiz.add_child(fila)
	for i in 3:
		var corazon := TextureRect.new()
		corazon.texture = _lleno
		fila.add_child(corazon)
		corazones.append(corazon)

	# Cronómetro arriba en el centro.
	var panel_tiempo := UIUtil.panel(4)
	panel_tiempo.position = Vector2(275, 4)
	panel_tiempo.custom_minimum_size = Vector2(90, 0)
	tiempo = UIUtil.etiqueta("00:00.00", 14)
	panel_tiempo.add_child(tiempo)
	raiz.add_child(panel_tiempo)

	var ayuda := UIUtil.etiqueta("Esc: salir", 10, false)
	ayuda.position = Vector2(582, 8)
	ayuda.modulate.a = 0.7
	raiz.add_child(ayuda)

	# Textos de la historia en la parte inferior.
	# Va por debajo de la superficie del suelo para no tapar al astronauta.
	dialogo = UIUtil.panel(4)
	dialogo.position = Vector2(30, 314)
	dialogo.custom_minimum_size = Vector2(580, 0)
	dialogo_texto = UIUtil.etiqueta("", 11)
	dialogo_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogo_texto.custom_minimum_size = Vector2(570, 0)
	dialogo.add_child(dialogo_texto)
	dialogo.visible = false
	raiz.add_child(dialogo)

	# Avisos en el centro (por ejemplo, al perder).
	aviso = UIUtil.etiqueta("", 18)
	aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	aviso.grow_vertical = Control.GROW_DIRECTION_BOTH
	aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	aviso.add_theme_constant_override("outline_size", 4)
	aviso.visible = false
	raiz.add_child(aviso)

	_crear_completado(raiz)
	_crear_conversacion(raiz)


func actualizar_tiempo(texto: String) -> void:
	tiempo.text = texto


func actualizar_toques(restantes: int) -> void:
	for i in corazones.size():
		corazones[i].texture = _lleno if i < restantes else _vacio


func mostrar_dialogo(texto: String, segundos: float = 5.0) -> void:
	dialogo_texto.text = texto
	dialogo.visible = true
	dialogo.modulate.a = 1.0
	if _animacion_dialogo:
		_animacion_dialogo.kill()
	_animacion_dialogo = create_tween()
	_animacion_dialogo.tween_interval(segundos)
	_animacion_dialogo.tween_property(dialogo, "modulate:a", 0.0, 0.6)


func mostrar_aviso(texto: String) -> void:
	aviso.text = texto
	aviso.visible = true


func mostrar_completado(texto_tiempo: String, toques: int) -> void:
	dialogo.visible = false
	completado_tiempo.text = "Tiempo: " + texto_tiempo
	completado_toques.text = "Toques recibidos: %d" % toques
	completado.visible = true


func estado_guardado(texto: String, con_error: bool) -> void:
	estado.text = texto
	estado.modulate = Color(1, 0.55, 0.55) if con_error else Color(0.7, 1, 0.7)
	boton_reintentar.visible = con_error


func _crear_completado(raiz: Control) -> void:
	completado = CenterContainer.new()
	completado.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	completado.visible = false
	raiz.add_child(completado)
	var panel := UIUtil.panel(14)
	completado.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	panel.add_child(caja)
	var titulo := UIUtil.etiqueta("¡NIVEL COMPLETADO!", 22)
	titulo.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	caja.add_child(titulo)
	completado_tiempo = UIUtil.etiqueta("", 14)
	completado_toques = UIUtil.etiqueta("", 14)
	estado = UIUtil.etiqueta("", 12)
	caja.add_child(completado_tiempo)
	caja.add_child(completado_toques)
	caja.add_child(estado)
	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	boton_continuar = UIUtil.boton("Continuar", func(): continuar_pulsado.emit(), 110)
	boton_reintentar = UIUtil.boton("Reintentar guardado", func(): reintentar_pulsado.emit())
	boton_reintentar.visible = false
	botones.add_child(boton_continuar)
	botones.add_child(boton_reintentar)
	caja.add_child(botones)


# ------------------------------------------------------------------ diálogos (RF-09)

## Muestra una conversación línea a línea. El juego queda en pausa hasta que termina.
func mostrar_conversacion(lineas: Array) -> void:
	_lineas = lineas
	_indice = 0
	dialogo.visible = false
	conversacion.visible = true
	get_tree().paused = true
	_mostrar_linea()


func _process(delta: float) -> void:
	# El alien abre y cierra la boca mientras "habla".
	if conversacion.visible and _escribiendo and _lineas[_indice].quien == "alien":
		_tiempo_boca += delta
		retrato.texture = _retratos.alien_abierta if int(_tiempo_boca / 0.12) % 2 == 0 else _retratos.alien_cerrada


func _unhandled_input(evento: InputEvent) -> void:
	if not conversacion.visible:
		return
	if evento.is_action_pressed("ui_accept") or evento.is_action_pressed("saltar"):
		get_viewport().set_input_as_handled()
		if _escribiendo:
			_terminar_linea()
		elif _indice + 1 < _lineas.size():
			_indice += 1
			_mostrar_linea()
		else:
			_cerrar_conversacion()


func _mostrar_linea() -> void:
	var linea: Dictionary = _lineas[_indice]
	if _animacion_texto:
		_animacion_texto.kill()
	_animacion_texto = create_tween()
	_escribiendo = true
	_tiempo_boca = 0.0
	if linea.quien == "alien":
		nombre.text = "???"
		retrato.texture = _retratos.alien_cerrada
		texto_conversacion.visible = false
		simbolos.visible = true
		for hijo in simbolos.get_children():
			hijo.queue_free()
		# Habla en su idioma: símbolos que aparecen uno a uno.
		var azar := RandomNumberGenerator.new()
		azar.seed = hash(str(_indice) + str(linea.simbolos))
		for i in int(linea.simbolos):
			var glifo := TextureRect.new()
			glifo.texture = _glifos[azar.randi_range(0, _glifos.size() - 1)]
			glifo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			glifo.custom_minimum_size = Vector2(14, 18)
			glifo.modulate.a = 0.0
			simbolos.add_child(glifo)
			_animacion_texto.tween_property(glifo, "modulate:a", 1.0, 0.07)
	else:
		nombre.text = "Rex"
		retrato.texture = _retratos.get("rex_" + str(linea.get("cara", "normal")), _retratos.rex_normal)
		simbolos.visible = false
		texto_conversacion.visible = true
		texto_conversacion.text = str(linea.texto).format(GestorPartida.descripcion_controles())
		texto_conversacion.visible_ratio = 0.0
		_animacion_texto.tween_property(texto_conversacion, "visible_ratio", 1.0, texto_conversacion.text.length() * 0.025)
	_animacion_texto.tween_callback(_terminar_linea)


func _terminar_linea() -> void:
	if _animacion_texto:
		_animacion_texto.kill()
	texto_conversacion.visible_ratio = 1.0
	for glifo in simbolos.get_children():
		glifo.modulate.a = 1.0
	_escribiendo = false
	if _lineas[_indice].quien == "alien":
		retrato.texture = _retratos.alien_cerrada


func _cerrar_conversacion() -> void:
	conversacion.visible = false
	# Pequeña espera para que la tecla de continuar no haga saltar a Rex.
	await get_tree().create_timer(0.15, true).timeout
	get_tree().paused = false
	conversacion_terminada.emit()


func _crear_conversacion(raiz: Control) -> void:
	for clave in ["rex_normal", "rex_preocupado", "rex_feliz", "rex_confundido"]:
		_retratos[clave] = load("res://assets/sprites/%s.png" % clave)
	_retratos["alien_cerrada"] = load("res://assets/sprites/alien_boca_cerrada.png")
	_retratos["alien_abierta"] = load("res://assets/sprites/alien_boca_abierta.png")
	var hoja: Texture2D = load("res://assets/sprites/glifos.png")
	for i in hoja.get_width() / 8:
		var glifo := AtlasTexture.new()
		glifo.atlas = hoja
		glifo.region = Rect2(i * 8, 0, 7, 9)
		_glifos.append(glifo)

	conversacion = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = OSCURO
	estilo.border_color = CLARO
	estilo.set_border_width_all(2)
	estilo.set_content_margin_all(5)
	conversacion.add_theme_stylebox_override("panel", estilo)
	conversacion.position = Vector2(16, 218)
	conversacion.custom_minimum_size = Vector2(608, 136)
	conversacion.visible = false
	raiz.add_child(conversacion)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	conversacion.add_child(fila)
	retrato = TextureRect.new()
	retrato.custom_minimum_size = Vector2(122, 122)
	retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fila.add_child(retrato)
	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(columna)
	nombre = UIUtil.etiqueta("", 15, false)
	nombre.add_theme_color_override("font_color", CLARO)
	columna.add_child(nombre)
	texto_conversacion = UIUtil.etiqueta("", 13, false)
	texto_conversacion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_conversacion.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	texto_conversacion.custom_minimum_size = Vector2(440, 0)
	texto_conversacion.add_theme_color_override("font_color", CLARO)
	columna.add_child(texto_conversacion)
	simbolos = HBoxContainer.new()
	simbolos.add_theme_constant_override("separation", 4)
	columna.add_child(simbolos)
	var hueco := Control.new()
	hueco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(hueco)
	var seguir := UIUtil.etiqueta("Espacio o Intro para continuar ▸", 10, false)
	seguir.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	seguir.modulate = Color(1, 1, 1, 0.7)
	columna.add_child(seguir)
