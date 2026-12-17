extends CharacterBody2D
## Astronauta controlado por el jugador (RF-08 y RF-21).

signal golpeado

const VELOCIDAD := 110.0
const INVULNERABILIDAD := 1.0

var gravedad := 520.0
var fuerza_salto := 270.0
var vivo := true
var invulnerable := false
var sprite: AnimatedSprite2D
var _tiempo_suelo := 0.0     # margen para saltar justo después de salir de una plataforma
var _salto_pedido := 0.0     # margen para saltar si se pulsa justo antes de aterrizar


func _ready() -> void:
	collision_layer = 2   # capa 2: jugador
	collision_mask = 1    # choca solo con el mapa
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 14)
	forma.shape = rect
	forma.position = Vector2(0, 1)
	add_child(forma)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = _crear_animaciones()
	add_child(sprite)
	sprite.play("quieto")


func _physics_process(delta: float) -> void:
	if not vivo:
		return
	if is_on_floor():
		_tiempo_suelo = 0.1
	else:
		velocity.y += gravedad * delta
		_tiempo_suelo -= delta

	_salto_pedido = 0.12 if Input.is_action_just_pressed("saltar") else _salto_pedido - delta
	if _salto_pedido > 0.0 and _tiempo_suelo > 0.0:
		velocity.y = -fuerza_salto
		_salto_pedido = 0.0
		_tiempo_suelo = 0.0
		GestorPartida.sonido("salto")
	# Si se suelta el botón a mitad de subida, el salto es más corto.
	if Input.is_action_just_released("saltar") and velocity.y < 0.0:
		velocity.y *= 0.5

	var direccion := Input.get_axis("mover_izquierda", "mover_derecha")
	velocity.x = direccion * VELOCIDAD
	move_and_slide()
	_animar(direccion)


## Rebote al eliminar a un alien saltando encima.
func rebotar() -> void:
	velocity.y = -fuerza_salto * 0.7


## RF-21 · Un toque de un alien. Después hay un segundo de invulnerabilidad.
func recibir_toque() -> void:
	if invulnerable or not vivo:
		return
	invulnerable = true
	GestorPartida.sonido("golpe")
	golpeado.emit()
	var parpadeo := create_tween().set_loops(6)
	parpadeo.tween_property(sprite, "modulate:a", 0.2, 0.08)
	parpadeo.tween_property(sprite, "modulate:a", 1.0, 0.08)
	get_tree().create_timer(INVULNERABILIDAD).timeout.connect(_fin_invulnerabilidad)


## El jugador deja de moverse (al morir o al llegar a la meta).
func detener() -> void:
	vivo = false
	velocity = Vector2.ZERO
	sprite.play("quieto")


func morir() -> void:
	detener()
	sprite.modulate = Color(1, 0.4, 0.4)


func _fin_invulnerabilidad() -> void:
	invulnerable = false


func _animar(direccion: float) -> void:
	if direccion != 0.0:
		sprite.flip_h = direccion < 0.0
	if not is_on_floor():
		sprite.play("saltar")
	elif direccion != 0.0:
		sprite.play("andar")
	else:
		sprite.play("quieto")


func _crear_animaciones() -> SpriteFrames:
	var textura: Texture2D = load("res://assets/sprites/astronauta.png")
	var frames := SpriteFrames.new()
	_animacion(frames, textura, "quieto", [0], 1.0)
	_animacion(frames, textura, "andar", [1, 0, 2, 0], 8.0)
	_animacion(frames, textura, "saltar", [3], 1.0)
	return frames


static func _animacion(frames: SpriteFrames, textura: Texture2D, nombre: String, cuadros: Array, fps: float) -> void:
	frames.add_animation(nombre)
	frames.set_animation_speed(nombre, fps)
	frames.set_animation_loop(nombre, true)
	for i in cuadros:
		var region := AtlasTexture.new()
		region.atlas = textura
		region.region = Rect2(i * 16, 0, 16, 16)
		frames.add_frame(nombre, region)
