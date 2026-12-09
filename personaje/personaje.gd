extends CharacterBody3D
## ROL PERSONAJE · Movimiento normalizado, salto con gravedad y animación por cuadros clave.

@export var velocidad := 6.0       ## Metros por segundo al caminar.
@export var fuerza_salto := 6.5    ## Velocidad vertical (m/s) con la que despega.
@export var gravedad := 18.0       ## Aceleración hacia abajo (m/s²).
@export var giro := 10.0           ## Qué tan rápido voltea hacia donde camina.

@onready var modelo: Node3D = $Modelo
@onready var animacion: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	add_to_group("jugador")
	# Empieza parado sobre el suelo, mirando hacia el centro de la isla (−z).
	var terreno = get_tree().get_first_node_in_group("terreno")
	position.y = terreno.altura(position.x, position.z) + 0.2
	modelo.rotation.y = PI
	_crear_animaciones()
	animacion.play("quieto")


func _physics_process(delta: float) -> void:
	# 1) Leer el teclado en un vector. Con dos teclas a la vez (diagonal),
	#    el vector (1, 0, −1) mide √2 ≈ 1.41: iría 41 % más rápido.
	var entrada := Vector3.ZERO
	if Input.is_action_pressed("mover_derecha"):
		entrada.x += 1.0
	if Input.is_action_pressed("mover_izquierda"):
		entrada.x -= 1.0
	if Input.is_action_pressed("mover_atras"):
		entrada.z += 1.0
	if Input.is_action_pressed("mover_adelante"):
		entrada.z -= 1.0
	# 2) Normalizar: misma dirección, pero largo 1. Así la diagonal no es más rápida.
	var direccion := entrada.normalized()

	velocity.x = direccion.x * velocidad
	velocity.z = direccion.z * velocidad

	# 3) Gravedad: la velocidad vertical cambia `gravedad · dt` cada paso.
	#    Al multiplicar por dt (delta) no depende de los cuadros por segundo.
	if not is_on_floor():
		velocity.y -= gravedad * delta
	elif Input.is_action_just_pressed("saltar"):
		velocity.y = fuerza_salto  # altura máxima = v² / (2·g) ≈ 1.17 m

	move_and_slide()  # mueve con velocity · dt y resuelve los choques

	# 4) Voltear el modelo hacia donde camina (atan2 da el ángulo del vector).
	if direccion.length() > 0.1:
		var angulo := atan2(direccion.x, direccion.z)
		modelo.rotation.y = lerp_angle(modelo.rotation.y, angulo, 1.0 - exp(-giro * delta))

	# 5) Animación según el estado.
	if direccion.length() > 0.1 and is_on_floor():
		animacion.play("caminar", 0.15)
	else:
		animacion.play("quieto", 0.2)


## Animaciones por cuadros clave (keyframes), creadas en código.
## Cada pista anima una propiedad de un nodo; entre cuadro y cuadro Godot interpola.
func _crear_animaciones() -> void:
	var biblioteca := AnimationLibrary.new()

	# CAMINAR: 5 cuadros clave en 0.6 s, en bucle. Piernas y brazos se balancean opuestos.
	var caminar := Animation.new()
	caminar.length = 0.6
	caminar.loop_mode = Animation.LOOP_LINEAR
	_pista(caminar, "Modelo/PiernaI:rotation:x", [0.0, 0.6, 0.0, -0.6, 0.0])
	_pista(caminar, "Modelo/PiernaD:rotation:x", [0.0, -0.6, 0.0, 0.6, 0.0])
	_pista(caminar, "Modelo/Cuerpo/BrazoI:rotation:x", [0.0, -0.5, 0.0, 0.5, 0.0])
	_pista(caminar, "Modelo/Cuerpo/BrazoD:rotation:x", [0.0, 0.5, 0.0, -0.5, 0.0])
	_pista(caminar, "Modelo/Cuerpo:position:y", [0.0, 0.05, 0.0, 0.05, 0.0])
	biblioteca.add_animation("caminar", caminar)

	# QUIETO: respira despacio; brazos y piernas regresan a 0.
	var quieto := Animation.new()
	quieto.length = 1.6
	quieto.loop_mode = Animation.LOOP_LINEAR
	_pista(quieto, "Modelo/PiernaI:rotation:x", [0.0, 0.0])
	_pista(quieto, "Modelo/PiernaD:rotation:x", [0.0, 0.0])
	_pista(quieto, "Modelo/Cuerpo/BrazoI:rotation:x", [0.0, 0.0])
	_pista(quieto, "Modelo/Cuerpo/BrazoD:rotation:x", [0.0, 0.0])
	_pista(quieto, "Modelo/Cuerpo:position:y", [0.0, 0.03, 0.0])
	biblioteca.add_animation("quieto", quieto)

	animacion.add_animation_library("", biblioteca)


## Agrega una pista con cuadros clave repartidos parejo en la duración de la animación.
func _pista(anim: Animation, ruta: String, valores: Array) -> void:
	var pista := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(pista, NodePath(ruta))
	var ultimo := valores.size() - 1
	for i in valores.size():
		var tiempo := anim.length * i / ultimo
		anim.track_insert_key(pista, tiempo, valores[i])
