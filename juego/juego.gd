extends Node3D
## ROL JUEGO · Las reglas: objetos, obstáculos, tiempo y estados del juego.
##   JUGANDO  → corre el tiempo y se pueden recoger objetos.
##   GANASTE  → recogiste todos los objetos.
##   PERDISTE → te tocó un obstáculo, se acabó el tiempo o caíste al mar.

const Recolectable = preload("res://juego/recolectable.gd")
const Obstaculo = preload("res://juego/obstaculo.gd")

enum Estado { JUGANDO, GANASTE, PERDISTE }

@export var tiempo_limite := 120.0  ## Segundos para juntar todo.
@export var posiciones_objetos: Array[Vector2] = [
	Vector2(-6, 14), Vector2(8, 15), Vector2(16, 6), Vector2(20, -6),
	Vector2(10, -14), Vector2(-2, -22), Vector2(-14, -16), Vector2(-22, -4),
	Vector2(-16, 8), Vector2(-4, 2), Vector2(6, -4), Vector2(0, -10),
]
## 4 puntos de control de la Bézier cúbica (obstáculo rojo, va y viene).
@export var curva_bezier: Array[Vector2] = [
	Vector2(-18, 8), Vector2(-8, 24), Vector2(6, -6), Vector2(18, 10),
]
## Puntos de control de la B-spline cerrada (obstáculo morado, da vueltas).
@export var curva_bspline: Array[Vector2] = [
	Vector2(12, -2), Vector2(10, -16), Vector2(-2, -20),
	Vector2(-14, -10), Vector2(-12, 2), Vector2(0, -2),
]

var estado: Estado = Estado.JUGANDO
var puntaje := 0
var recogidos := 0
var tiempo_restante := 0.0
var motivo := ""
var terreno

@onready var personaje: CharacterBody3D = get_node("../Personaje")
@onready var hud = get_node("../HUD/Dibujo")


func _ready() -> void:
	# Juego sigue funcionando en pausa para escuchar la tecla R de reinicio.
	process_mode = Node.PROCESS_MODE_ALWAYS
	terreno = get_tree().get_first_node_in_group("terreno")
	tiempo_restante = tiempo_limite
	_crear_objetos()
	_crear_obstaculo(Obstaculo.Tipo.BEZIER, curva_bezier, Color(0.95, 0.25, 0.3), 18.0)
	_crear_obstaculo(Obstaculo.Tipo.BSPLINE, curva_bspline, Color(0.62, 0.3, 0.95), 14.0)
	_actualizar_hud()


func _process(delta: float) -> void:
	if estado == Estado.JUGANDO:
		tiempo_restante -= delta
		if tiempo_restante <= 0.0:
			tiempo_restante = 0.0
			_terminar(Estado.PERDISTE, "Se acabó el tiempo")
		elif personaje.global_position.y < terreno.nivel_agua - 0.8:
			_terminar(Estado.PERDISTE, "Te caíste al mar")
		_actualizar_hud()
	elif Input.is_action_just_pressed("reiniciar"):
		get_tree().paused = false
		get_tree().reload_current_scene()


func _crear_objetos() -> void:
	for i in posiciones_objetos.size():
		var p: Vector2 = posiciones_objetos[i]
		var objeto = Recolectable.new()
		objeto.name = "Objeto%d" % (i + 1)
		objeto.process_mode = Node.PROCESS_MODE_PAUSABLE  # se congela al terminar
		objeto.position = Vector3(p.x, terreno.altura(p.x, p.y) + 1.0, p.y)
		objeto.recogido.connect(_al_recoger)
		add_child(objeto)


func _crear_obstaculo(tipo: int, puntos: Array[Vector2], color: Color, segundos: float) -> void:
	var obstaculo = Obstaculo.new()
	obstaculo.name = "Obstaculo%s" % ("Bezier" if tipo == Obstaculo.Tipo.BEZIER else "BSpline")
	obstaculo.tipo = tipo
	obstaculo.puntos_control = puntos
	obstaculo.color = color
	obstaculo.segundos_por_vuelta = segundos
	obstaculo.process_mode = Node.PROCESS_MODE_PAUSABLE
	obstaculo.choco_con_jugador.connect(_al_chocar)
	add_child(obstaculo)


func _al_recoger(valor: int) -> void:
	if estado != Estado.JUGANDO:
		return
	puntaje += valor
	recogidos += 1
	if recogidos >= posiciones_objetos.size():
		_terminar(Estado.GANASTE, "Juntaste los %d objetos" % recogidos)
	_actualizar_hud()


func _al_chocar() -> void:
	if estado == Estado.JUGANDO:
		_terminar(Estado.PERDISTE, "Te golpeó un obstáculo")


func _terminar(nuevo_estado: Estado, texto: String) -> void:
	estado = nuevo_estado
	motivo = texto
	get_tree().paused = true  # se congela todo lo que es «pausable»
	_actualizar_hud()


func _actualizar_hud() -> void:
	hud.actualizar(puntaje, recogidos, posiciones_objetos.size(), tiempo_restante, tiempo_limite, estado, motivo)
