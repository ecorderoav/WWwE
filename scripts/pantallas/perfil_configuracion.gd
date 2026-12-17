extends Control
## Perfil y configuración (RF-03, RF-04, RF-05, RF-14, RF-15 y RF-16).

var nombre_actual: Label
var campo_nombre: LineEdit
var campo_clave: LineEdit
var opcion_controles: OptionButton
var mensaje: Label
var sliders := {}


func _ready() -> void:
	theme = UIUtil.tema(12)
	UIUtil.poner_fondo(self)
	var v := UIUtil.centro(self)
	v.add_child(UIUtil.etiqueta("Perfil y configuración", 20))
	var columnas := HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 12)
	v.add_child(columnas)
	columnas.add_child(_crear_perfil())
	columnas.add_child(_crear_configuracion())
	mensaje = UIUtil.etiqueta("", 12)
	mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mensaje.custom_minimum_size = Vector2(460, 0)
	v.add_child(mensaje)
	var volver := UIUtil.boton("Volver al menú", func(): GestorPartida.ir_a("menu"), 150)
	volver.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(volver)


func _crear_perfil() -> PanelContainer:
	var marco := UIUtil.panel(8)
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 5)
	marco.add_child(p)
	p.add_child(UIUtil.etiqueta("Perfil", 15))
	nombre_actual = UIUtil.etiqueta("Jugador: " + Supabase.nombre_usuario, 12)
	p.add_child(nombre_actual)
	campo_nombre = LineEdit.new()
	campo_nombre.placeholder_text = "Nuevo nombre de usuario"
	campo_nombre.custom_minimum_size.x = 150
	p.add_child(_fila(campo_nombre, UIUtil.boton("Cambiar", _cambiar_nombre)))
	campo_clave = LineEdit.new()
	campo_clave.placeholder_text = "Nueva contraseña"
	campo_clave.secret = true
	campo_clave.custom_minimum_size.x = 150
	p.add_child(_fila(campo_clave, UIUtil.boton("Cambiar", _cambiar_clave)))
	p.add_child(UIUtil.boton("Reiniciar progreso", func(): _confirmar(
		"Se borrará el progreso de las dos lunas. Tus mejores tiempos se mantienen. ¿Continuar?", _reiniciar_progreso)))
	p.add_child(UIUtil.boton("Eliminar cuenta", func(): _confirmar(
		"Se eliminarán tu cuenta y todos tus datos. Esta acción no se puede deshacer. ¿Continuar?", _eliminar_cuenta)))
	p.add_child(UIUtil.boton("Cerrar sesión", _cerrar_sesion))
	return marco


func _crear_configuracion() -> PanelContainer:
	var marco := UIUtil.panel(8)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 3)
	marco.add_child(c)
	c.add_child(UIUtil.etiqueta("Configuración", 15))
	for clave in ["master_volume", "music_volume", "effects_volume"]:
		var titulo: String = {"master_volume": "Volumen general", "music_volume": "Música", "effects_volume": "Efectos"}[clave]
		c.add_child(UIUtil.etiqueta(titulo, 12, false))
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.custom_minimum_size.x = 170
		slider.value = int(GestorPartida.configuracion[clave])
		slider.value_changed.connect(_cambiar_volumen.bind(clave))
		c.add_child(slider)
		sliders[clave] = slider
	c.add_child(UIUtil.etiqueta("Controles", 12, false))
	opcion_controles = OptionButton.new()
	opcion_controles.add_item("Flechas + Espacio")
	opcion_controles.add_item("WASD + Espacio")
	opcion_controles.selected = 1 if GestorPartida.esquema_controles() == "wasd" else 0
	opcion_controles.item_selected.connect(_cambiar_controles)
	c.add_child(opcion_controles)
	c.add_child(UIUtil.boton("Guardar configuración", _guardar_configuracion))
	return marco


func _fila(a: Control, b: Control) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_child(a)
	fila.add_child(b)
	return fila


func _confirmar(texto: String, accion: Callable) -> void:
	var dialogo := ConfirmationDialog.new()
	dialogo.title = "Confirmar"
	dialogo.dialog_text = texto
	dialogo.dialog_autowrap = true
	dialogo.ok_button_text = "Sí"
	dialogo.cancel_button_text = "Cancelar"
	dialogo.min_size = Vector2i(320, 0)
	add_child(dialogo)
	dialogo.confirmed.connect(accion)
	dialogo.popup_centered()


func _mostrar(r: Dictionary, texto_ok: String) -> void:
	mensaje.text = texto_ok if r.ok else r.error
	mensaje.modulate = Color(0.7, 1, 0.7) if r.ok else Color(1, 0.6, 0.6)


## RF-03 · Cambiar el nombre de usuario.
func _cambiar_nombre() -> void:
	var r: Dictionary = await Supabase.actualizar_nombre_usuario(campo_nombre.text)
	_mostrar(r, "Nombre de usuario cambiado.")
	if r.ok:
		nombre_actual.text = "Jugador: " + Supabase.nombre_usuario
		campo_nombre.text = ""


## RF-04 · Cambiar la contraseña.
func _cambiar_clave() -> void:
	var r: Dictionary = await Supabase.cambiar_contrasena(campo_clave.text)
	_mostrar(r, "Contraseña cambiada.")
	if r.ok:
		campo_clave.text = ""


## RF-14 · Reiniciar el progreso.
func _reiniciar_progreso() -> void:
	var r: Dictionary = await GestorPartida.reiniciar_progreso()
	_mostrar(r, "Progreso reiniciado: vuelves a empezar desde la primera luna.")


## RF-05 · Eliminar la cuenta.
func _eliminar_cuenta() -> void:
	var r: Dictionary = await Supabase.eliminar_cuenta()
	if r.ok:
		GestorPartida.limpiar()
		GestorPartida.ir_a("inicio_sesion")
	else:
		_mostrar(r, "")


func _cerrar_sesion() -> void:
	await Supabase.cerrar_sesion()
	GestorPartida.limpiar()
	GestorPartida.ir_a("inicio_sesion")


## RF-15 · El volumen se aplica al momento para poder probarlo.
func _cambiar_volumen(valor: float, clave: String) -> void:
	GestorPartida.configuracion[clave] = int(valor)
	GestorPartida.aplicar_configuracion()


func _cambiar_controles(indice: int) -> void:
	GestorPartida.configuracion.controls = {"esquema": "wasd" if indice == 1 else "flechas"}
	GestorPartida.aplicar_configuracion()


## RF-16 · La configuración se guarda en la cuenta del jugador.
func _guardar_configuracion() -> void:
	var r: Dictionary = await GestorPartida.guardar_configuracion()
	_mostrar(r, "Configuración guardada en tu cuenta.")
