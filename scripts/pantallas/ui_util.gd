class_name UIUtil
extends RefCounted
## Funciones comunes para construir las pantallas de interfaz desde código.

const FONDO_MENU := "res://assets/sprites/fondo_menu.png"


## Pone el fondo de estrellas detrás de todos los nodos de la pantalla.
static func poner_fondo(pantalla: Control, ruta: String = FONDO_MENU) -> void:
	var fondo := TextureRect.new()
	fondo.texture = load(ruta)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pantalla.add_child(fondo)
	pantalla.move_child(fondo, 0)


static func tema(tamano: int = 14) -> Theme:
	var tema_nuevo := Theme.new()
	tema_nuevo.default_font_size = tamano
	return tema_nuevo


static func etiqueta(texto: String, tamano: int = 14, centrada: bool = true) -> Label:
	var label := Label.new()
	label.text = texto
	label.add_theme_font_size_override("font_size", tamano)
	if centrada:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


static func boton(texto: String, accion: Callable, ancho: int = 0) -> Button:
	var b := Button.new()
	b.text = texto
	if ancho > 0:
		b.custom_minimum_size.x = ancho
	b.pressed.connect(accion)
	return b


static func panel(margen: int = 8) -> PanelContainer:
	var p := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.06, 0.14, 0.88)
	estilo.border_color = Color(0.45, 0.5, 0.8)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(4)
	estilo.set_content_margin_all(margen)
	p.add_theme_stylebox_override("panel", estilo)
	return p


## Contenedor vertical centrado en la pantalla.
static func centro(pantalla: Control) -> VBoxContainer:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pantalla.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	c.add_child(v)
	return v
