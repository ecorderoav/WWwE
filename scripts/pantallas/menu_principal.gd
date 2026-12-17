extends Control
## Menú principal (RF-06): Jugar, Clasificación, Perfil y configuración, y Salir.

@onready var saludo: Label = %Saludo
@onready var mensaje: Label = %Mensaje


func _ready() -> void:
	# Si alguien llega aquí sin sesión, vuelve al inicio de sesión.
	if not Supabase.ha_iniciado_sesion():
		GestorPartida.call_deferred("ir_a", "inicio_sesion")
		return
	UIUtil.poner_fondo(self)
	saludo.text = "Hola, %s" % Supabase.nombre_usuario
	mensaje.text = ""
	%Jugar.pressed.connect(abrir_jugar)
	%Clasificacion.pressed.connect(abrir_clasificacion)
	%PerfilConfiguracion.pressed.connect(abrir_perfil)
	%Salir.pressed.connect(func(): get_tree().quit())
	# Al entrar después de iniciar sesión se cargan el progreso y la configuración.
	if not GestorPartida.datos_cargados:
		mensaje.text = "Cargando tu partida..."
		var r: Dictionary = await GestorPartida.cargar_datos()
		if is_inside_tree():
			mensaje.text = "" if r.ok else r.error


func abrir_jugar() -> void:
	GestorPartida.ir_a("elegir_luna")


func abrir_clasificacion() -> void:
	GestorPartida.ir_a("clasificacion")


func abrir_perfil() -> void:
	GestorPartida.ir_a("perfil")
