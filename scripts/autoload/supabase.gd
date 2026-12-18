extends Node
## Servicio centralizado de conexión con Supabase Auth y la API REST.
## Se registra como Autoload con el nombre "Supabase".

# Datos públicos del proyecto. La clave administrativa no debe incluirse nunca.
const URL := "https://xdzgyutxpdydamxtyqkg.supabase.co"
const CLAVE_PUBLICA := "sb_publishable_bxgNOhsasATAXw4EBoI0nw_ygUtSxMO"

# Sesión del jugador mientras el juego está abierto.
var access_token := ""
var refresh_token := ""
var usuario_id := ""
var correo := ""
var nombre_usuario := ""


func ha_iniciado_sesion() -> bool:
	return access_token != "" and usuario_id != ""


## RF-01 - Crear una cuenta. El trigger de la base de datos crea el perfil
## y la configuración inicial a partir de estos metadatos.
func registrar(email: String, password: String, nombre: String, fecha_nacimiento: String) -> Dictionary:
	var cuerpo := {
		"email": email,
		"password": password,
		"data": {"nombre_usuario": nombre, "fecha_nacimiento": fecha_nacimiento},
	}
	var r: Dictionary = await _peticion("/auth/v1/signup", HTTPClient.METHOD_POST, cuerpo)
	if r.ok:
		_guardar_sesion(r.datos)
		await _cargar_nombre_real()
	elif r.codigo == 500:
		r.error = "No se ha podido crear la cuenta: el nombre de usuario ya existe o la fecha no es válida."
	return r


## RF-02 - Iniciar sesión con correo y contraseña.
func iniciar_sesion(email: String, password: String) -> Dictionary:
	var cuerpo := {"email": email, "password": password}
	var r: Dictionary = await _peticion("/auth/v1/token?grant_type=password", HTTPClient.METHOD_POST, cuerpo)
	if r.ok:
		_guardar_sesion(r.datos)
		await _cargar_nombre_real()
	return r


# El nombre que vale es el de la tabla players (se puede cambiar desde el perfil);
# el de los metadatos de la cuenta solo es el que se escribió al registrarse.
func _cargar_nombre_real() -> void:
	if ha_iniciado_sesion():
		await obtener_perfil()


func cerrar_sesion() -> void:
	if ha_iniciado_sesion():
		await _peticion("/auth/v1/logout", HTTPClient.METHOD_POST, {})
	_limpiar_sesion()


## RF-03 - Consultar el perfil privado del jugador autenticado.
func obtener_perfil() -> Dictionary:
	if not ha_iniciado_sesion():
		return _error_sin_sesion()
	var ruta := "/rest/v1/players?select=user_id,username,date_of_birth&user_id=eq.%s" % usuario_id.uri_encode()
	var r: Dictionary = await _peticion(ruta, HTTPClient.METHOD_GET)
	if r.ok and r.datos is Array and not r.datos.is_empty():
		nombre_usuario = str(r.datos[0].get("username", nombre_usuario))
	return r


## RF-03 - Cambiar el nombre visible. La unicidad también se valida en PostgreSQL.
func actualizar_nombre_usuario(nuevo_nombre: String) -> Dictionary:
	if not ha_iniciado_sesion():
		return _error_sin_sesion()
	var nombre := nuevo_nombre.strip_edges()
	var regex := RegEx.create_from_string("^[A-Za-z0-9_]{3,24}$")
	if regex.search(nombre) == null:
		return _error_local("El nombre debe tener de 3 a 24 caracteres (letras, números o _).")
	var ruta := "/rest/v1/players?user_id=eq.%s" % usuario_id.uri_encode()
	var headers := PackedStringArray(["Prefer: return=representation"])
	var r: Dictionary = await _peticion(ruta, HTTPClient.METHOD_PATCH, {"username": nombre}, headers)
	if r.ok:
		nombre_usuario = nombre
	return r


## RF-04 - Supabase Auth cambia la contraseña; nunca se almacena en tablas públicas.
func cambiar_contrasena(nueva_contrasena: String) -> Dictionary:
	if not ha_iniciado_sesion():
		return _error_sin_sesion()
	if nueva_contrasena.length() < 6:
		return _error_local("La contraseña debe tener al menos 6 caracteres.")
	return await _peticion("/auth/v1/user", HTTPClient.METHOD_PUT, {"password": nueva_contrasena})


## RF-05 - La función SQL elimina auth.users y el borrado en cascada limpia sus datos.
func eliminar_cuenta() -> Dictionary:
	if not ha_iniciado_sesion():
		return _error_sin_sesion()
	var r: Dictionary = await _peticion("/rest/v1/rpc/delete_own_account", HTTPClient.METHOD_POST, {})
	if r.ok:
		_limpiar_sesion()
	return r


## RF-15 y RF-16 - Configuración privada del jugador.
func obtener_configuracion() -> Dictionary:
	if not ha_iniciado_sesion():
		return _error_sin_sesion()
	var ruta := "/rest/v1/player_settings?select=master_volume,music_volume,effects_volume,controls&user_id=eq.%s" % usuario_id.uri_encode()
	return await _peticion(ruta, HTTPClient.METHOD_GET)


func guardar_configuracion(
	master_volume: int,
	music_volume: int,
	effects_volume: int,
	controls: Dictionary = {}
) -> Dictionary:
	if not ha_iniciado_sesion():
		return _error_sin_sesion()
	if not _volumen_valido(master_volume) or not _volumen_valido(music_volume) or not _volumen_valido(effects_volume):
		return _error_local("Los valores de volumen deben estar entre 0 y 100.")
	var cuerpo := {
		"master_volume": master_volume,
		"music_volume": music_volume,
		"effects_volume": effects_volume,
		"controls": controls,
	}
	var ruta := "/rest/v1/player_settings?user_id=eq.%s" % usuario_id.uri_encode()
	var headers := PackedStringArray(["Prefer: return=representation"])
	return await _peticion(ruta, HTTPClient.METHOD_PATCH, cuerpo, headers)


## RF-11, RF-12 y RF-13 - Progreso por nivel.
func obtener_progreso() -> Dictionary:
	if not ha_iniciado_sesion():
		return _error_sin_sesion()
	var ruta := "/rest/v1/player_progress?select=level_id,unlocked,completed,completed_at,updated_at&user_id=eq.%s&order=level_id.asc" % usuario_id.uri_encode()
	return await _peticion(ruta, HTTPClient.METHOD_GET)


func guardar_progreso(level_id: int, desbloqueado: bool, completado: bool) -> Dictionary:
	if not ha_iniciado_sesion():
		return _error_sin_sesion()
	if level_id <= 0:
		return _error_local("El nivel indicado no es válido.")
	if completado and not desbloqueado:
		return _error_local("Un nivel completado debe estar desbloqueado.")
	var cuerpo := {
		"user_id": usuario_id,
		"level_id": level_id,
		"unlocked": desbloqueado,
		"completed": completado,
		"completed_at": Time.get_datetime_string_from_system(true) if completado else null,
	}
	var ruta := "/rest/v1/player_progress?on_conflict=user_id,level_id"
	var headers := PackedStringArray(["Prefer: resolution=merge-duplicates,return=representation"])
	return await _peticion(ruta, HTTPClient.METHOD_POST, cuerpo, headers)


func completar_nivel(level_id: int) -> Dictionary:
	return await guardar_progreso(level_id, true, true)


## RF-14 - Reinicia únicamente el progreso; no borra el perfil ni la clasificación.
func reiniciar_progreso() -> Dictionary:
	if not ha_iniciado_sesion():
		return _error_sin_sesion()
	return await _peticion("/rest/v1/rpc/reset_own_progress", HTTPClient.METHOD_POST, {})


## RF-17 - La función SQL conserva solamente la mejor marca de cada luna.
func registrar_mejor_tiempo(moon_id: int, duracion_ms: int) -> Dictionary:
	if not ha_iniciado_sesion():
		return _error_sin_sesion()
	if moon_id <= 0 or duracion_ms <= 0:
		return _error_local("La luna o el tiempo no son válidos.")
	var cuerpo := {"p_moon_id": moon_id, "p_duration_ms": duracion_ms}
	return await _peticion("/rest/v1/rpc/submit_best_time", HTTPClient.METHOD_POST, cuerpo)


## RF-18 y RNF-03 - Clasificación pública sin correo ni fecha de nacimiento.
func obtener_clasificacion(moon_id: int = 0) -> Dictionary:
	var cuerpo := {} if moon_id <= 0 else {"p_moon_id": moon_id}
	return await _peticion("/rest/v1/rpc/get_leaderboard", HTTPClient.METHOD_POST, cuerpo)


func _volumen_valido(valor: int) -> bool:
	return valor >= 0 and valor <= 100


func _limpiar_sesion() -> void:
	access_token = ""
	refresh_token = ""
	usuario_id = ""
	correo = ""
	nombre_usuario = ""


# Guarda el token y los datos del usuario que devuelve Supabase.
func _guardar_sesion(datos) -> void:
	if not (datos is Dictionary):
		return
	access_token = str(datos.get("access_token", ""))
	refresh_token = str(datos.get("refresh_token", ""))
	var usuario: Dictionary = datos.get("user", {})
	usuario_id = str(usuario.get("id", ""))
	correo = str(usuario.get("email", ""))
	var metadatos: Dictionary = usuario.get("user_metadata", {})
	nombre_usuario = str(metadatos.get("nombre_usuario", ""))


## Envía una petición HTTP y devuelve siempre:
## { ok: bool, codigo: int, datos: Variant, error: String }
## La sesión de Supabase caduca a la hora. Si la API responde 401 (por ejemplo, «JWT expired»),
## se renueva la sesión con el refresh token y se repite la petición una sola vez.
func _peticion(
	ruta: String,
	metodo: int,
	cuerpo = null,
	cabeceras_extra: PackedStringArray = PackedStringArray()
) -> Dictionary:
	var r: Dictionary = await _enviar(ruta, metodo, cuerpo, cabeceras_extra, true)
	if r.codigo == 401 and refresh_token != "" and not ruta.begins_with("/auth/v1/token"):
		if await _renovar_sesion():
			r = await _enviar(ruta, metodo, cuerpo, cabeceras_extra, true)
	return r


# Pide a Supabase Auth una sesión nueva a partir del refresh token.
func _renovar_sesion() -> bool:
	var cuerpo := {"refresh_token": refresh_token}
	var r: Dictionary = await _enviar(
		"/auth/v1/token?grant_type=refresh_token", HTTPClient.METHOD_POST, cuerpo, PackedStringArray(), false
	)
	if not r.ok or not (r.datos is Dictionary):
		return false
	access_token = str(r.datos.get("access_token", ""))
	refresh_token = str(r.datos.get("refresh_token", ""))
	return access_token != ""


func _enviar(
	ruta: String,
	metodo: int,
	cuerpo,
	cabeceras_extra: PackedStringArray,
	con_sesion: bool
) -> Dictionary:
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = 10.0  # sin respuesta en 10 s se considera que no hay conexión (RT-03)

	var cabeceras := PackedStringArray(["apikey: " + CLAVE_PUBLICA, "Content-Type: application/json"])
	if con_sesion and access_token != "":
		cabeceras.append("Authorization: Bearer " + access_token)
	for cabecera in cabeceras_extra:
		cabeceras.append(cabecera)

	var texto := "" if cuerpo == null else JSON.stringify(cuerpo)
	if http.request(URL + ruta, cabeceras, metodo, texto) != OK:
		http.queue_free()
		return {"ok": false, "codigo": 0, "datos": null, "error": "No se ha podido enviar la petición."}

	var respuesta: Array = await http.request_completed
	http.queue_free()
	var resultado: int = respuesta[0]
	var codigo: int = respuesta[1]
	var cuerpo_texto: String = respuesta[3].get_string_from_utf8()
	var datos = null if cuerpo_texto == "" else JSON.parse_string(cuerpo_texto)

	if resultado != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "codigo": 0, "datos": null, "error": "Sin conexión. Comprueba tu conexión a internet."}
	if codigo >= 200 and codigo < 300:
		return {"ok": true, "codigo": codigo, "datos": datos, "error": ""}
	return {"ok": false, "codigo": codigo, "datos": datos, "error": _traducir_error(datos)}


func _error_sin_sesion() -> Dictionary:
	return _error_local("Debes iniciar sesión para realizar esta acción.")


func _error_local(mensaje: String) -> Dictionary:
	return {"ok": false, "codigo": 0, "datos": null, "error": mensaje}


# Convierte los códigos de Supabase en mensajes comprensibles para el jugador.
func _traducir_error(datos) -> String:
	var clave := ""
	var detalle := ""
	if datos is Dictionary:
		clave = str(datos.get("error_code", datos.get("code", datos.get("error", ""))))
		detalle = str(datos.get("message", datos.get("msg", "")))
	match clave:
		"invalid_credentials", "invalid_grant":
			return "Correo o contraseña incorrectos."
		"user_already_exists", "email_exists":
			return "Ya existe una cuenta con ese correo."
		"weak_password":
			return "La contraseña es demasiado débil."
		"email_address_invalid", "validation_failed":
			return "El correo no es válido."
		"email_not_confirmed":
			return "Falta confirmar el correo."
		"over_request_rate_limit", "over_email_send_rate_limit":
			return "Demasiados intentos. Espera un momento."
		"23505":
			return "Ese nombre de usuario ya está en uso."
		"42501":
			return "No tienes permiso para realizar esta acción."
	if detalle != "":
		return "No se ha podido completar la operación: " + detalle
	return "Ha ocurrido un error. Inténtalo de nuevo."
