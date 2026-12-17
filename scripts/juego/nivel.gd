extends Node2D
## Nivel de una luna (RF-07, RF-08, RF-09, RF-10, RF-11, RF-17 y RF-21).
## El mapa se construye a partir de las filas de texto de niveles.gd.

const TAM := 16
const MAX_TOQUES := 3
const Niveles := preload("res://scripts/juego/niveles.gd")
const Jugador := preload("res://scripts/juego/jugador.gd")
const Enemigo := preload("res://scripts/juego/enemigo.gd")
const Cronometro := preload("res://scripts/juego/cronometro.gd")
const HUD := preload("res://scripts/juego/hud.gd")

var luna_id := 1
var datos: Dictionary
var mapa: TileMapLayer
var jugador: CharacterBody2D
var cronometro: Node
var hud: CanvasLayer
var toques := 0
var terminado := false
var ancho := 0
var alto := 0
var cristales: Array[Area2D] = []


func _ready() -> void:
	luna_id = GestorPartida.luna_actual
	datos = Niveles.LUNAS[luna_id]
	hud = HUD.new()
	add_child(hud)
	hud.continuar_pulsado.connect(func(): GestorPartida.ir_a("elegir_luna"))
	hud.reintentar_pulsado.connect(_guardar_resultado)
	hud.conversacion_terminada.connect(func(): cronometro.reanudar())
	_crear_fondo()
	_crear_mapa()
	hud.actualizar_toques(MAX_TOQUES)
	cronometro = Cronometro.new()
	add_child(cronometro)
	cronometro.iniciar()


func _process(_delta: float) -> void:
	if cronometro.activo:
		hud.actualizar_tiempo(cronometro.texto())
	# RF-21 · Si cae al vacío, muere al instante.
	if not terminado and jugador.global_position.y > alto * TAM + 32:
		_perder("¡Has caído al vacío!")


func _physics_process(_delta: float) -> void:
	# Los cristales rojos quitan un toque mientras Rex los esté tocando.
	for cristal in cristales:
		for cuerpo in cristal.get_overlapping_bodies():
			if cuerpo == jugador:
				jugador.recibir_toque()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		GestorPartida.ir_a("elegir_luna")


func _crear_fondo() -> void:
	var capa := CanvasLayer.new()
	capa.layer = -10
	var fondo := TextureRect.new()
	fondo.texture = load(datos.fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	capa.add_child(fondo)
	add_child(capa)


func _crear_mapa() -> void:
	var filas: Array = datos.mapa
	alto = filas.size()
	ancho = (filas[0] as String).length()
	mapa = TileMapLayer.new()
	mapa.tile_set = _crear_tileset(load(datos.tiles))
	add_child(mapa)
	for y in alto:
		var fila: String = filas[y]
		for x in fila.length():
			var c := fila[x]
			var centro := Vector2(x * TAM + TAM / 2.0, y * TAM + TAM / 2.0)
			match c:
				"#":
					# Superficie si encima no hay roca; si no, roca interior (a veces con cráter).
					var superficie := y == 0 or (filas[y - 1] as String)[x] != "#"
					var tile := Vector2i(0, 0)
					if not superficie:
						tile = Vector2i(3, 0) if (x * 7 + y * 3) % 5 == 0 else Vector2i(1, 0)
					mapa.set_cell(Vector2i(x, y), 0, tile)
				"=":
					mapa.set_cell(Vector2i(x, y), 0, Vector2i(2, 0))
				"P":
					_crear_jugador(centro)
				"E":
					_crear_enemigo(centro, false)
				"S":
					_crear_enemigo(centro, true)
				"X":
					_crear_cristal(centro)
				"F":
					_crear_meta(centro)
				_:
					if c.is_valid_int():
						_crear_texto(x, int(c))


## Crea el TileSet desde código: 4 casillas de 16 × 16 con colisión.
## La plataforma ('=') solo choca por arriba, para poder atravesarla saltando.
func _crear_tileset(textura: Texture2D) -> TileSet:
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(TAM, TAM)
	tileset.add_physics_layer()
	tileset.set_physics_layer_collision_layer(0, 1)
	tileset.set_physics_layer_collision_mask(0, 0)
	var fuente := TileSetAtlasSource.new()
	fuente.texture = textura
	fuente.texture_region_size = Vector2i(TAM, TAM)
	tileset.add_source(fuente, 0)
	for i in 4:
		var coords := Vector2i(i, 0)
		fuente.create_tile(coords)
		var datos_tile: TileData = fuente.get_tile_data(coords, 0)
		datos_tile.add_collision_polygon(0)
		var forma := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
		if i == 2:
			forma = PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, -1), Vector2(-8, -1)])
			datos_tile.set_collision_polygon_one_way(0, 0, true)
		datos_tile.set_collision_polygon_points(0, 0, forma)
	return tileset


func _crear_jugador(posicion: Vector2) -> void:
	jugador = Jugador.new()
	jugador.gravedad = datos.gravedad
	jugador.fuerza_salto = datos.salto
	jugador.position = posicion
	add_child(jugador)
	jugador.golpeado.connect(_on_jugador_golpeado)
	var camara := Camera2D.new()
	camara.limit_left = 0
	camara.limit_top = 0
	camara.limit_right = ancho * TAM
	camara.limit_bottom = alto * TAM
	camara.position_smoothing_enabled = true
	camara.position_smoothing_speed = 8.0
	camara.zoom = Vector2(1.5, 1.5)   # cámara más cerca de Rex
	jugador.add_child(camara)
	camara.make_current()


func _crear_enemigo(posicion: Vector2, saltarin: bool) -> void:
	var enemigo := Enemigo.new()
	enemigo.saltarin = saltarin
	enemigo.gravedad = datos.gravedad
	enemigo.velocidad = datos.velocidad_alien
	enemigo.position = posicion
	add_child(enemigo)


## Cristal rojo: obstáculo que quita un toque.
func _crear_cristal(posicion: Vector2) -> void:
	var cristal := Area2D.new()
	cristal.collision_layer = 0
	cristal.collision_mask = 2
	cristal.position = posicion
	var dibujo := Sprite2D.new()
	dibujo.texture = load("res://assets/sprites/cristal.png")
	cristal.add_child(dibujo)
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 8)
	forma.shape = rect
	forma.position = Vector2(0, 4)
	cristal.add_child(forma)
	add_child(cristal)
	cristales.append(cristal)


func _crear_meta(posicion: Vector2) -> void:
	var meta := Area2D.new()
	meta.collision_layer = 0
	meta.collision_mask = 2
	meta.position = posicion
	var dibujo := Sprite2D.new()
	dibujo.texture = load("res://assets/sprites/meta.png")
	dibujo.position = Vector2(0, -8)
	meta.add_child(dibujo)
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 32)
	forma.shape = rect
	forma.position = Vector2(0, -8)
	meta.add_child(forma)
	add_child(meta)
	meta.body_entered.connect(func(cuerpo): if cuerpo == jugador: _completar())


## RF-09 · Zona invisible que inicia un diálogo al pasar por ella.
func _crear_texto(x: int, numero: int) -> void:
	var zona := Area2D.new()
	zona.collision_layer = 0
	zona.collision_mask = 2
	zona.position = Vector2(x * TAM + TAM / 2.0, alto * TAM / 2.0)
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TAM, alto * TAM)
	forma.shape = rect
	zona.add_child(forma)
	add_child(zona)
	zona.body_entered.connect(func(cuerpo): if cuerpo == jugador: _mostrar_dialogo(numero))


## Cada diálogo sale una sola vez por partida (no se repite al reiniciar el nivel).
func _mostrar_dialogo(numero: int) -> void:
	var dialogos: Array = datos.dialogos
	var clave := "%d-%d" % [luna_id, numero]
	if numero > dialogos.size() or GestorPartida.dialogos_vistos.has(clave) or terminado:
		return
	GestorPartida.dialogos_vistos[clave] = true
	cronometro.pausar()
	hud.mostrar_conversacion(dialogos[numero - 1])


func _on_jugador_golpeado() -> void:
	toques += 1
	hud.actualizar_toques(MAX_TOQUES - toques)
	if toques >= MAX_TOQUES:
		_perder("¡Te han tocado tres veces!")


## RF-21 · El jugador pierde y empieza el nivel de nuevo.
func _perder(motivo: String) -> void:
	if terminado:
		return
	terminado = true
	cronometro.detener()
	jugador.morir()
	GestorPartida.sonido("golpe")
	hud.mostrar_aviso(motivo + "\nEmpiezas el nivel de nuevo.")
	get_tree().create_timer(1.6).timeout.connect(_reiniciar)


func _reiniciar() -> void:
	get_tree().reload_current_scene()


## Llega a la meta: se para el cronómetro y se guarda el resultado.
func _completar() -> void:
	if terminado:
		return
	terminado = true
	cronometro.detener()
	jugador.detener()
	GestorPartida.sonido("victoria")
	hud.mostrar_completado(cronometro.texto(), toques)
	_guardar_resultado()


## RF-11 y RF-17 · Guarda el progreso y el tiempo. Sin conexión, permite reintentar (CU-03).
func _guardar_resultado() -> void:
	hud.estado_guardado("Guardando el progreso...", false)
	var r: Dictionary = await GestorPartida.completar_luna(luna_id, cronometro.tiempo_ms)
	if not is_inside_tree():
		return
	if r.ok:
		var record: bool = r.datos is Dictionary and int(r.datos.get("duration_ms", 0)) == cronometro.tiempo_ms
		hud.estado_guardado("Progreso guardado. ¡Nuevo récord personal!" if record else "Progreso guardado.", false)
	else:
		hud.estado_guardado(r.error, true)
