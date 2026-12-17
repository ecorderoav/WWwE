extends CharacterBody2D
## Alien que patrulla el suelo y se da la vuelta al llegar a un borde o a una pared (RF-08).
## Hay dos tipos: el normal (verde) y el saltarín (morado), que además da saltos en el sitio cada cierto tiempo.

var velocidad := 40.0
var gravedad := 520.0
var direccion := -1
var vivo := true
var sprite: AnimatedSprite2D
var zona: Area2D
var sensor: RayCast2D
var saltarin := false
var fuerza_salto := 170.0
var espera_salto := 1.4
var tiempo_salto := 0.0


func _ready() -> void:
	collision_layer = 4   # capa 3: enemigos
	collision_mask = 1    # choca solo con el mapa
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 12)
	forma.shape = rect
	forma.position = Vector2(0, 2)
	add_child(forma)

	sprite = AnimatedSprite2D.new()
	var textura: Texture2D = load("res://assets/sprites/alien_saltarin.png" if saltarin else "res://assets/sprites/alien.png")
	var frames := SpriteFrames.new()
	frames.add_animation("andar")
	frames.set_animation_speed("andar", 4.0)
	frames.add_animation("aplastado")
	for i in [0, 1, 2]:
		var region := AtlasTexture.new()
		region.atlas = textura
		region.region = Rect2(i * 16, 0, 16, 16)
		frames.add_frame("aplastado" if i == 2 else "andar", region)
	sprite.sprite_frames = frames
	add_child(sprite)
	sprite.play("andar")

	# Zona que detecta al jugador (capa 2) para saber si pisa al alien o si le toca.
	zona = Area2D.new()
	zona.collision_layer = 0
	zona.collision_mask = 2
	var forma_zona := CollisionShape2D.new()
	var rect_zona := RectangleShape2D.new()
	rect_zona.size = Vector2(14, 13)
	forma_zona.shape = rect_zona
	forma_zona.position = Vector2(0, 2)
	zona.add_child(forma_zona)
	add_child(zona)

	# Rayo que mira el suelo de delante para no caerse de las plataformas.
	sensor = RayCast2D.new()
	sensor.collision_mask = 1
	sensor.target_position = Vector2(0, 14)
	sensor.position = Vector2(7 * direccion, 2)
	add_child(sensor)


func _physics_process(delta: float) -> void:
	if not vivo:
		return
	if not is_on_floor():
		velocity.y += gravedad * delta
	elif saltarin:
		tiempo_salto += delta
		if tiempo_salto >= espera_salto:
			tiempo_salto = 0.0
			velocity.y = -fuerza_salto
	# El saltarín salta en vertical para no caerse de las plataformas.
	velocity.x = 0.0 if saltarin and not is_on_floor() else direccion * velocidad
	move_and_slide()
	if is_on_wall() or (is_on_floor() and not sensor.is_colliding()):
		direccion *= -1
		sensor.position.x = 7 * direccion
	sprite.flip_h = direccion > 0
	for cuerpo in zona.get_overlapping_bodies():
		if cuerpo.has_method("recibir_toque"):
			_tocar(cuerpo)


## Si el jugador cae desde arriba, elimina al alien; si no, recibe un toque.
func _tocar(jugador: CharacterBody2D) -> void:
	if not vivo or not jugador.vivo:
		return
	if jugador.velocity.y > 0.0 and jugador.global_position.y < global_position.y - 5.0:
		ser_pisado()
		jugador.rebotar()
	else:
		jugador.recibir_toque()


func ser_pisado() -> void:
	vivo = false
	GestorPartida.sonido("pisar")
	sprite.play("aplastado")
	set_deferred("collision_layer", 0)
	zona.set_deferred("monitoring", false)
	var desaparecer := create_tween()
	desaparecer.tween_interval(0.4)
	desaparecer.tween_property(sprite, "modulate:a", 0.0, 0.3)
	desaparecer.tween_callback(queue_free)
