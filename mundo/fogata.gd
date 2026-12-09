extends OmniLight3D
## ROL MUNDO · Luz puntual (OmniLight3D) de una fogata.
## Una luz puntual sale de un punto hacia todos lados y se apaga con la
## distancia (omni_range). Aquí además parpadea un poco, como fuego.

@export var altura_sobre_suelo := 1.2
@export_range(0.0, 1.0) var parpadeo := 0.3  ## 0 = luz fija

var _energia_base := 1.0
var _tiempo := 0.0


func _ready() -> void:
	_energia_base = light_energy
	# Se pone sola sobre el suelo, aunque cambies la forma del terreno.
	var terreno = get_tree().get_first_node_in_group("terreno")
	position.y = terreno.altura(position.x, position.z) + altura_sobre_suelo


func _process(delta: float) -> void:
	_tiempo += delta
	# Dos senos de distinta frecuencia dan un parpadeo menos repetitivo.
	light_energy = _energia_base * (1.0 + parpadeo * sin(_tiempo * 9.0) * sin(_tiempo * 5.3))
