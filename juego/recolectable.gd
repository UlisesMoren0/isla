extends Area3D
## ROL JUEGO · Objeto que se recoge al tocarlo y suma puntos.

signal recogido(valor: int)

@export var valor := 10
@export var color := Color(1.0, 0.78, 0.15)

var _altura_base := 0.0
var _tiempo := 0.0
var _tomado := false


func _ready() -> void:
	var modelo := MeshInstance3D.new()
	var moneda := CylinderMesh.new()
	moneda.top_radius = 0.45
	moneda.bottom_radius = 0.45
	moneda.height = 0.12
	modelo.mesh = moneda
	modelo.rotation_degrees.x = 90.0  # de canto, como una moneda parada
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.6
	material.roughness = 0.3
	material.emission_enabled = true
	material.emission = color * 0.25
	modelo.material_override = material
	add_child(modelo)

	var colision := CollisionShape3D.new()
	var forma := SphereShape3D.new()
	forma.radius = 0.9
	colision.shape = forma
	add_child(colision)

	_altura_base = position.y
	_tiempo = position.x  # cada moneda empieza su vaivén en un momento distinto
	body_entered.connect(_al_entrar)


func _process(delta: float) -> void:
	_tiempo += delta
	rotate_y(2.5 * delta)
	position.y = _altura_base + 0.15 * sin(_tiempo * 3.0)


func _al_entrar(cuerpo: Node3D) -> void:
	if _tomado or not cuerpo.is_in_group("jugador"):
		return
	_tomado = true
	recogido.emit(valor)
	queue_free()
