extends MeshInstance3D
## ROL MUNDO · Árbol fractal generado con una regla recursiva.
##
## La regla: «una rama dibuja un segmento y, en su punta, nacen
## `ramas_por_nivel` ramas más cortas, más delgadas y giradas».
## Cada rama nueva vuelve a aplicar la MISMA regla, hasta llegar al nivel 0
## (el caso base), donde ya no nacen ramas y ponemos una hoja.
##
## Cuántos segmentos salen, con k ramas por nivel y n niveles:
##     1 + k + k² + ... + kⁿ  =  (k^(n+1) − 1) / (k − 1)
## Con k = 3 y n = 4:  1 + 3 + 9 + 27 + 81 = 121 segmentos y 3⁴ = 81 hojas.
## Con un nivel más (n = 5) salen 364 segmentos y 243 hojas: cada nivel
## multiplica por k las ramas nuevas, por eso crece tan rápido.

@export_range(0, 6) var niveles := 4
@export_range(1, 5) var ramas_por_nivel := 3
@export_range(0.0, 90.0) var apertura_grados := 32.0  ## Cuánto se abre cada rama respecto a su madre.
@export var factor_largo := 0.72    ## Cada rama mide esto × la anterior.
@export var factor_grosor := 0.62   ## Cada rama es esto × de gruesa que la anterior.
@export var largo_tronco := 2.0
@export var grosor_tronco := 0.22
@export var lados := 5               ## Caras del prisma de cada rama.
@export var tamano_hoja := 0.32
@export var color_tronco := Color(0.36, 0.22, 0.12)
@export var color_hoja := Color(0.22, 0.58, 0.20)
@export var semilla := 1             ## Cambia la semilla y cambia la pequeña variación al azar.
@export var con_colision := true     ## Para que el personaje no atraviese el tronco.

var segmentos := 0   # cuántas ramas se crearon (sirve para comprobar la fórmula)
var hojas := 0
var _st: SurfaceTool
var _azar := RandomNumberGenerator.new()


func _ready() -> void:
	construir()
	if con_colision:
		_agregar_colision()


func construir() -> void:
	segmentos = 0
	hojas = 0
	_azar.seed = semilla
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# El tronco empieza en el origen del árbol, creciendo hacia +y.
	_rama(Transform3D.IDENTITY, largo_tronco, grosor_tronco, niveles)
	mesh = _st.commit()


## LA REGLA RECURSIVA.
## `base` es una matriz de transformación (Transform3D): su origen es donde
## empieza la rama y su eje Y (base.basis.y) apunta hacia donde crece.
func _rama(base: Transform3D, largo: float, grosor: float, nivel: int) -> void:
	_prisma(base, largo, grosor, grosor * factor_grosor)
	segmentos += 1

	# La punta: movemos la matriz `largo` metros sobre su propio eje Y.
	var punta := base.translated_local(Vector3(0.0, largo, 0.0))

	if nivel == 0:
		# Caso base: aquí se detiene la recursión.
		_hoja(punta.origin)
		hojas += 1
		return

	for i in ramas_por_nivel:
		# 1) Giro alrededor del eje de la madre: reparte a las hijas en círculo.
		var giro := TAU * i / ramas_por_nivel + _azar.randf_range(-0.3, 0.3)
		# 2) Inclinación: la hija se abre `apertura_grados` respecto a la madre.
		var inclinacion := deg_to_rad(apertura_grados + _azar.randf_range(-6.0, 6.0))
		# Multiplicar matrices = aplicar una rotación después de la otra.
		var rotacion := Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, inclinacion)
		var hija := Transform3D(punta.basis * rotacion, punta.origin)
		_rama(hija, largo * factor_largo, grosor * factor_grosor, nivel - 1)


## Un prisma de `lados` caras que va de base.origin hasta `largo` metros sobre
## base.basis.y. Abajo mide r0 de radio y arriba r1 (se va adelgazando).
func _prisma(base: Transform3D, largo: float, r0: float, r1: float) -> void:
	var eje_x := base.basis.x.normalized()
	var eje_y := base.basis.y.normalized()
	var eje_z := base.basis.z.normalized()
	var abajo := base.origin
	var arriba := base.origin + eje_y * largo
	var centro := base.origin + eje_y * (largo / 2.0)
	_st.set_color(color_tronco)
	for k in lados:
		var a0 := TAU * k / lados
		var a1 := TAU * (k + 1) / lados
		# Dirección radial con coseno y seno: un punto del círculo de la rama.
		var d0 := eje_x * cos(a0) + eje_z * sin(a0)
		var d1 := eje_x * cos(a1) + eje_z * sin(a1)
		var b0 := abajo + d0 * r0
		var b1 := abajo + d1 * r0
		var t0 := arriba + d0 * r1
		var t1 := arriba + d1 * r1
		_triangulo_hacia_afuera(b0, b1, t0, centro)
		_triangulo_hacia_afuera(t0, b1, t1, centro)


## Una hoja: un octaedro pequeño (8 triángulos) en la punta de la rama.
func _hoja(centro: Vector3) -> void:
	var s := tamano_hoja * _azar.randf_range(0.8, 1.2)
	var arriba := centro + Vector3.UP * s
	var abajo := centro + Vector3.DOWN * s
	var ecuador: Array[Vector3] = [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	_st.set_color(color_hoja)
	for k in 4:
		var p0: Vector3 = centro + ecuador[k] * s
		var p1: Vector3 = centro + ecuador[(k + 1) % 4] * s
		_triangulo_hacia_afuera(arriba, p0, p1, centro)
		_triangulo_hacia_afuera(abajo, p1, p0, centro)


## Agrega un triángulo cuya cara de enfrente mira hacia afuera de `centro`.
## Godot toma como cara de enfrente la que ve los vértices en sentido horario;
## con ese orden, la normal de la cara es (c − a) × (b − a).
func _triangulo_hacia_afuera(a: Vector3, b: Vector3, c: Vector3, centro: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	var hacia_afuera := (a + b + c) / 3.0 - centro
	if normal.dot(hacia_afuera) < 0.0:
		# Quedó volteado: intercambiamos b y c y la normal cambia de signo.
		var temporal := b
		b = c
		c = temporal
		normal = -normal
	_st.set_normal(normal)
	_st.add_vertex(a)
	_st.add_vertex(b)
	_st.add_vertex(c)


## Un cilindro invisible del tamaño del tronco, para que el personaje choque con él.
func _agregar_colision() -> void:
	var cuerpo := StaticBody3D.new()
	var colision := CollisionShape3D.new()
	var cilindro := CylinderShape3D.new()
	cilindro.radius = grosor_tronco * 1.3
	cilindro.height = largo_tronco
	colision.shape = cilindro
	colision.position = Vector3(0.0, largo_tronco / 2.0, 0.0)
	cuerpo.add_child(colision)
	add_child(cuerpo)
