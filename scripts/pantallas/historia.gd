extends Control
## Historia al empezar cada luna (RF-09): texto blanco sobre fondo negro.

const Niveles := preload("res://scripts/juego/niveles.gd")

var texto: Label
var _animacion: Tween


func _ready() -> void:
	theme = UIUtil.tema(14)
	var negro := ColorRect.new()
	negro.color = Color.BLACK
	negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(negro)
	var datos: Dictionary = Niveles.LUNAS[GestorPartida.luna_actual]
	var v := UIUtil.centro(self)
	v.add_theme_constant_override("separation", 14)
	v.add_child(UIUtil.etiqueta(datos.nombre.to_upper(), 20))
	texto = UIUtil.etiqueta("\n\n".join(datos.historia), 13)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(520, 0)
	texto.add_theme_color_override("font_color", Color.WHITE)
	# El texto ocupa desde el principio su tamaño final, aunque aparezca poco a poco.
	texto.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	texto.visible_ratio = 0.0
	v.add_child(texto)
	var continuar := UIUtil.boton("Continuar", _continuar, 140)
	continuar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(continuar)
	# El texto aparece poco a poco, como en una máquina de escribir.
	_animacion = create_tween()
	_animacion.tween_property(texto, "visible_ratio", 1.0, texto.text.length() * 0.022)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_accept") and texto.visible_ratio < 1.0:
		_animacion.kill()
		texto.visible_ratio = 1.0


func _continuar() -> void:
	if texto.visible_ratio < 1.0:
		_animacion.kill()
		texto.visible_ratio = 1.0
		return
	GestorPartida.ir_a("nivel")
