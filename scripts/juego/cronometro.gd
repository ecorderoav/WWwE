extends Node
## Cronómetro del nivel (RF-10). Mide el tiempo con el reloj del sistema en milisegundos.
## Se pausa mientras hablan los personajes, para que los diálogos no cuenten en la clasificación.

var tiempo_ms := 0
var activo := false
var en_pausa := false
var _inicio := 0
var _inicio_pausa := 0


func iniciar() -> void:
	_inicio = Time.get_ticks_msec()
	tiempo_ms = 0
	activo = true
	en_pausa = false


func pausar() -> void:
	if activo and not en_pausa:
		en_pausa = true
		_inicio_pausa = Time.get_ticks_msec()


func reanudar() -> void:
	if en_pausa:
		_inicio += Time.get_ticks_msec() - _inicio_pausa
		en_pausa = false


func detener() -> void:
	if activo:
		reanudar()
		tiempo_ms = Time.get_ticks_msec() - _inicio
		activo = false


func actual() -> int:
	if not activo:
		return tiempo_ms
	if en_pausa:
		return _inicio_pausa - _inicio
	return Time.get_ticks_msec() - _inicio


func texto() -> String:
	return GestorPartida.formato_tiempo(actual())
