extends Node3D
## ROL MUNDO · Decoración: reparte árboles fractales sobre la isla.
## Todos los árboles comparten un mismo material con el shader de bandas de luz.

const ArbolFractal = preload("res://mundo/arbol_fractal.gd")

## Posiciones (x, z) de los árboles; la altura se toma del terreno.
@export var posiciones: Array[Vector2] = [
	Vector2(-10, 10), Vector2(12, 10), Vector2(18, -12), Vector2(-18, -12),
	Vector2(-6, -14), Vector2(14, 18), Vector2(-20, 4), Vector2(8, -20),
]
@export_range(0, 6) var niveles := 4    ## Niveles de recursión de cada árbol.
@export_range(1, 8) var bandas_de_luz := 2  ## Se lo pasamos al shader.
@export var shader_bandas: Shader = preload("res://mundo/bandas_luz.gdshader")


func _ready() -> void:
	var terreno = get_tree().get_first_node_in_group("terreno")

	var material := ShaderMaterial.new()
	material.shader = shader_bandas
	material.set_shader_parameter("bandas", bandas_de_luz)

	var total_segmentos := 0
	var total_hojas := 0
	var segmentos_por_arbol := 0
	var hojas_por_arbol := 0
	for i in posiciones.size():
		var p: Vector2 = posiciones[i]
		var arbol = ArbolFractal.new()
		arbol.name = "Arbol%d" % (i + 1)
		arbol.niveles = niveles
		arbol.semilla = i + 1
		arbol.material_override = material
		# Enterramos un poquito el tronco (−0.1) para que no flote en las pendientes.
		arbol.position = Vector3(p.x, terreno.altura(p.x, p.y) - 0.1, p.y)
		arbol.rotation.y = i * 1.3
		arbol.scale = Vector3.ONE * (0.9 + 0.1 * (i % 3))
		add_child(arbol)  # al entrar al árbol de escena se llama su _ready() y se construye
		segmentos_por_arbol = arbol.segmentos
		hojas_por_arbol = arbol.hojas
		total_segmentos += segmentos_por_arbol
		total_hojas += hojas_por_arbol

	# Comprueba la fórmula: con 3 ramas y 4 niveles deben salir 121 segmentos y 81 hojas por árbol.
	print("Árbol fractal: %d segmentos y %d hojas por árbol" % [segmentos_por_arbol, hojas_por_arbol])
	print("Bosque fractal: %d árboles, %d segmentos y %d hojas en total" % [posiciones.size(), total_segmentos, total_hojas])
