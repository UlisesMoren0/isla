extends Camera3D
## ROL PERSONAJE · Cámara en perspectiva que sigue al personaje, suavizada con dt.

@export var objetivo_ruta: NodePath = ^"../Personaje"
@export var distancia := Vector3(0.0, 7.0, 10.0)  ## Dónde va la cámara respecto al personaje.
@export var suavizado := 5.0  ## Más alto = alcanza al personaje más rápido.

var objetivo: Node3D


func _ready() -> void:
	objetivo = get_node(objetivo_ruta)
	global_position = objetivo.global_position + distancia
	look_at(objetivo.global_position + Vector3.UP, Vector3.UP)


func _physics_process(delta: float) -> void:
	var deseada := objetivo.global_position + distancia
	# Suavizado exponencial: cada paso recorre la fracción t de lo que falta.
	# t = 1 − e^(−suavizado·dt) hace que en un segundo se avance lo mismo
	# con 30, 60 o 144 cuadros por segundo (no depende de los FPS).
	var t := 1.0 - exp(-suavizado * delta)
	global_position = global_position.lerp(deseada, t)
	# look_at arma la matriz de rotación para que la cámara mire al personaje.
	look_at(objetivo.global_position + Vector3.UP, Vector3.UP)
