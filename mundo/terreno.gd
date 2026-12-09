extends StaticBody3D
## ROL MUNDO · Terreno de la isla hecho con una malla propia (ArrayMesh).
##
## No usamos ninguna primitiva de Godot (PlaneMesh, BoxMesh...). Armamos la
## malla a mano: una cuadrícula de vértices cuya altura sale de altura(x, z).
## Para cada vértice guardamos:
##   - su posición  (x, altura, z)
##   - su normal    (vector perpendicular a la superficie; la usa la luz)
##   - su UV        (coordenada para pegar la textura)
##   - su color     (arena, pasto o roca según la altura)
## y con un arreglo de índices unimos los vértices en triángulos.

@export_group("Forma de la isla")
@export var tamano := 90.0             ## Lado del terreno, en metros.
@export var resolucion := 90           ## Celdas por lado. Más celdas = más detalle.
@export var radio_isla := 30.0         ## Distancia aproximada del centro a la costa.
@export var altura_max := 6.0          ## Altura del centro de la isla.
@export var altura_lomas := 1.4        ## Qué tan altas son las lomas.
@export var frecuencia_lomas := 0.22   ## Qué tan juntas están las lomas.
@export var profundidad_min := -4.0    ## El fondo del mar no baja de aquí.
@export var nivel_agua := 0.0          ## Altura del mar (Juego la usa para saber si caíste).

@export_group("Material")
@export var textura: Texture2D = preload("res://mundo/texturas/detalle_suelo.png")
@export var metros_por_textura := 4.0  ## Cada cuántos metros se repite la textura.
@export var color_arena := Color(0.86, 0.78, 0.55)
@export var color_pasto := Color(0.36, 0.62, 0.27)
@export var color_roca := Color(0.55, 0.51, 0.47)
@export_range(0.0, 1.0) var aspereza := 0.85  ## Roughness: 0 = brilla como espejo, 1 = mate.

var malla: ArrayMesh


func _ready() -> void:
	add_to_group("terreno")
	malla = construir_malla()

	var instancia := MeshInstance3D.new()
	instancia.name = "Malla"
	instancia.mesh = malla
	instancia.material_override = crear_material()
	add_child(instancia)

	# Colisión: Godot arma una forma con los mismos triángulos de nuestra malla,
	# así el personaje camina exactamente sobre lo que se ve.
	var forma := malla.create_trimesh_shape() as ConcavePolygonShape3D
	forma.backface_collision = true  # que choque por los dos lados de cada triángulo
	var colision := CollisionShape3D.new()
	colision.name = "Colision"
	colision.shape = forma
	add_child(colision)

	print("Terreno: %d vértices, %d triángulos" % [(resolucion + 1) * (resolucion + 1), resolucion * resolucion * 2])


## Altura del suelo en el punto (x, z). Es una función pura (solo depende de x y z),
## por eso la decoración y Juego también la usan para poner cosas sobre el suelo.
func altura(x: float, z: float) -> float:
	# 1) Costa irregular: el radio cambia con el ángulo (coordenadas polares).
	var angulo := atan2(z, x)
	var radio := radio_isla * (1.0 + 0.12 * sin(3.0 * angulo) + 0.06 * cos(5.0 * angulo))
	# 2) r vale 0 en el centro y 1 en la costa.
	var r := Vector2(x, z).length() / radio
	# 3) Paraboloide: 1 en el centro, 0 en la costa y negativo en el mar.
	var forma := 1.0 - r * r
	# 4) Lomas con seno y coseno; «tierra» las apaga fuera de la isla.
	var tierra := clampf(forma, 0.0, 1.0)
	var lomas := sin(x * frecuencia_lomas) * cos(z * frecuencia_lomas * 0.8) * altura_lomas
	return maxf(altura_max * forma + lomas * tierra, profundidad_min)


func construir_malla() -> ArrayMesh:
	var n := resolucion + 1          # vértices por lado
	var paso := tamano / resolucion  # distancia entre dos vértices vecinos
	var inicio := -tamano / 2.0      # así la isla queda centrada en (0, 0)

	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colores := PackedColorArray()
	var indices := PackedInt32Array()

	# --- 1) Vértices: recorremos la cuadrícula fila por fila ---
	for j in n:
		for i in n:
			var x := inicio + i * paso
			var z := inicio + j * paso
			var y := altura(x, z)
			vertices.append(Vector3(x, y, z))
			normales.append(normal_en(x, z, paso))
			uvs.append(Vector2(x, z) / metros_por_textura)
			colores.append(color_por_altura(y))

	# --- 2) Índices: cada celda de la cuadrícula son 2 triángulos ---
	#
	#     a ----- b        a = (i, j)       b = (i + 1, j)
	#     |     / |        c = (i, j + 1)   d = (i + 1, j + 1)
	#     |   /   |
	#     | /     |        Godot dibuja la cara de enfrente cuando ve los
	#     c ----- d        vértices en sentido horario. Vistos desde arriba
	#                      (con +z hacia abajo), a→b→d y a→d→c lo son.
	for j in resolucion:
		for i in resolucion:
			var a := j * n + i
			var b := a + 1
			var c := a + n
			var d := c + 1
			# triángulo 1: a → b → d
			indices.append(a)
			indices.append(b)
			indices.append(d)
			# triángulo 2: a → d → c
			indices.append(a)
			indices.append(d)
			indices.append(c)

	# --- 3) Juntamos todo en un ArrayMesh ---
	var arreglos := []
	arreglos.resize(Mesh.ARRAY_MAX)
	arreglos[Mesh.ARRAY_VERTEX] = vertices
	arreglos[Mesh.ARRAY_NORMAL] = normales
	arreglos[Mesh.ARRAY_TEX_UV] = uvs
	arreglos[Mesh.ARRAY_COLOR] = colores
	arreglos[Mesh.ARRAY_INDEX] = indices

	var resultado := ArrayMesh.new()
	resultado.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
	return resultado


## Normal con producto cruz. Tomamos dos vectores tangentes a la superficie
## (uno que avanza en x y otro que avanza en z) usando la altura de los vecinos.
## Su producto cruz es perpendicular a los dos, o sea, perpendicular al suelo.
func normal_en(x: float, z: float, paso: float) -> Vector3:
	var tangente_x := Vector3(2.0 * paso, altura(x + paso, z) - altura(x - paso, z), 0.0)
	var tangente_z := Vector3(0.0, altura(x, z + paso) - altura(x, z - paso), 2.0 * paso)
	# El orden importa: tangente_z × tangente_x apunta hacia arriba (+y).
	return tangente_z.cross(tangente_x).normalized()


## Color por altura: arena en la playa, pasto en medio y roca arriba.
## smoothstep da una mezcla suave en lugar de un corte brusco.
func color_por_altura(y: float) -> Color:
	var hacia_pasto := smoothstep(0.6, 1.4, y)
	var hacia_roca := smoothstep(4.8, 5.8, y)
	var resultado := color_arena.lerp(color_pasto, hacia_pasto)
	resultado = resultado.lerp(color_roca, hacia_roca)
	if y < nivel_agua:
		resultado = resultado.darkened(0.35)  # el fondo del mar se ve más oscuro
	return resultado


## Material propio: color por vértice × textura, con su brillo (aspereza).
func crear_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true  # usa los colores que pusimos en cada vértice
	material.vertex_color_is_srgb = true        # esos colores se eligieron como se ven en pantalla
	material.albedo_texture = textura           # la textura se multiplica por el color
	material.roughness = aspereza               # brillo: qué tan nítido es el reflejo de la luz
	material.metallic = 0.0                     # el suelo no es metal
	return material
