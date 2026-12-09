extends Node
## Registra las teclas del juego al arrancar.
## Se carga solo, antes que la escena (Proyecto > Configuración del proyecto > Globales/Autoload).

func _ready() -> void:
	_agregar_accion("mover_adelante", [KEY_W, KEY_UP])
	_agregar_accion("mover_atras", [KEY_S, KEY_DOWN])
	_agregar_accion("mover_izquierda", [KEY_A, KEY_LEFT])
	_agregar_accion("mover_derecha", [KEY_D, KEY_RIGHT])
	_agregar_accion("saltar", [KEY_SPACE])
	_agregar_accion("reiniciar", [KEY_R, KEY_ENTER])


func _agregar_accion(nombre: String, teclas: Array) -> void:
	if InputMap.has_action(nombre):
		return
	InputMap.add_action(nombre)
	for tecla in teclas:
		var evento := InputEventKey.new()
		evento.physical_keycode = tecla
		InputMap.action_add_event(nombre, evento)
