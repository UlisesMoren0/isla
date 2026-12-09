extends Area3D
## ROL JUEGO · Obstáculo que recorre una curva Bézier o B-spline.
## La curva se evalúa en 2D (x, z) y la altura se toma del terreno,
## así el obstáculo se desliza sobre el suelo de la isla.

const Curvas = preload("res://juego/curvas.gd")

enum Tipo { BEZIER, BSPLINE }

signal choco_con_jugador

@export var tipo: Tipo = Tipo.BEZIER
@export var puntos_control: Array[Vector2] = []
@export var segundos_por_vuelta := 8.0
@export var altura_sobre_suelo := 0.9
@export var color := Color(0.9, 0.2, 0.25)
@export var mostrar_curva := true  ## Dibuja la curva con puntitos y los puntos de control con cubos.

var t := 0.0
var terreno


func _ready() -> void:
	terreno = get_tree().get_first_node_in_group("terreno")

	var cuerpo := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.7
	esfera.height = 1.4
	cuerpo.mesh = esfera
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color * 0.4
	cuerpo.material_override = material
	add_child(cuerpo)

	var colision := CollisionShape3D.new()
	var forma := SphereShape3D.new()
	forma.radius = 0.75
	colision.shape = forma
	add_child(colision)

	body_entered.connect(_al_tocar)
	if mostrar_curva:
		_dibujar_curva()
	global_position = posicion_3d(0.0)


func _physics_process(delta: float) -> void:
	t += delta / segundos_por_vuelta
	global_position = posicion_3d(t)
	rotate_y(2.0 * delta)


## Punto de la curva (en 2D) para un tiempo t.
func punto_curva(tiempo: float) -> Vector2:
	if tipo == Tipo.BEZIER:
		# La Bézier es abierta (va de P0 a P3): la recorremos de ida y vuelta.
		var u := pingpong(tiempo * 2.0, 1.0)
		return Curvas.bezier_cubica(puntos_control[0], puntos_control[1], puntos_control[2], puntos_control[3], u)
	return Curvas.bspline_cerrada(puntos_control, tiempo)


## Pasa el punto 2D a 3D: x y z de la curva, y la altura del suelo en ese punto.
func posicion_3d(tiempo: float) -> Vector3:
	var p := punto_curva(tiempo)
	var y: float = terreno.altura(p.x, p.y) + altura_sobre_suelo
	return Vector3(p.x, y, p.y)


func _al_tocar(cuerpo: Node3D) -> void:
	if cuerpo.is_in_group("jugador"):
		choco_con_jugador.emit()


## Marca el recorrido con puntitos y los puntos de control con cubos.
## El nodo «Trazo» es top_level: no se mueve ni gira junto con el obstáculo.
func _dibujar_curva() -> void:
	var trazo := Node3D.new()
	trazo.name = "Trazo"
	trazo.top_level = true
	add_child(trazo)

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color.lightened(0.35)

	var punto := SphereMesh.new()
	punto.radius = 0.1
	punto.height = 0.2
	punto.material = material
	var pasos := 70
	for k in pasos:
		var tiempo := float(k) / pasos
		if tipo == Tipo.BEZIER:
			tiempo *= 0.5  # con 0..0.5 ya cubrimos la ida completa
		var marca := MeshInstance3D.new()
		marca.mesh = punto
		marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marca.position = posicion_3d(tiempo) - Vector3(0.0, altura_sobre_suelo - 0.12, 0.0)
		trazo.add_child(marca)

	var cubo := BoxMesh.new()
	cubo.size = Vector3(0.3, 0.3, 0.3)
	cubo.material = material
	for p in puntos_control:
		var control := MeshInstance3D.new()
		control.mesh = cubo
		control.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		control.position = Vector3(p.x, terreno.altura(p.x, p.y) + 0.2, p.y)
		trazo.add_child(control)
