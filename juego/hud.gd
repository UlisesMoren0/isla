extends Control
## ROL JUEGO · HUD dibujado a mano en 2D con primitivas: polígono, líneas, rectángulos,
## círculo y texto. Los colores se eligen con el modelo HSV (tono, saturación, valor):
##   H (tono) va de 0 a 1 alrededor del círculo de color: 0 rojo, 0.33 verde, 0.66 azul.
##   S (saturación): 0 = gris, 1 = color puro.   V (valor): 0 = negro, 1 = brillante.

# Mismo orden que el enum Estado de juego.gd
const JUGANDO := 0
const GANASTE := 1
const PERDISTE := 2

const ANCHO := 300.0
const ALTO := 110.0

@export var esquina := Vector2(24, 24)  ## Traslación de la matriz: dónde va el panel.
@export var escala := 1.0               ## Escala de la matriz: tamaño del panel.
@export_range(0.0, 1.0) var tono_panel := 0.58  ## H del fondo del panel (0.58 ≈ azul).

var puntaje := 0
var recogidos := 0
var total := 0
var tiempo := 0.0
var tiempo_total := 1.0
var estado := JUGANDO
var motivo := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func actualizar(nuevo_puntaje: int, nuevos_recogidos: int, nuevo_total: int, nuevo_tiempo: float, nuevo_tiempo_total: float, nuevo_estado: int, nuevo_motivo: String) -> void:
	puntaje = nuevo_puntaje
	recogidos = nuevos_recogidos
	total = nuevo_total
	tiempo = nuevo_tiempo
	tiempo_total = nuevo_tiempo_total
	estado = nuevo_estado
	motivo = nuevo_motivo
	queue_redraw()  # pide que se vuelva a llamar _draw()


func _draw() -> void:
	var fuente := ThemeDB.fallback_font
	var blanco := Color.from_hsv(0.0, 0.0, 1.0)

	# ---------- Panel: todo pasa por una matriz de transformación 2D ----------
	# Transform2D(rotación, escala, sesgo, traslación). Cada punto que dibujamos
	# después se multiplica por esta matriz: cambiar `esquina` mueve todo el panel.
	var matriz := Transform2D(0.0, Vector2(escala, escala), 0.0, esquina)
	draw_set_transform_matrix(matriz)

	# Fondo: un polígono de 8 vértices (rectángulo con las esquinas cortadas).
	var corte := 14.0
	var fondo := PackedVector2Array([
		Vector2(corte, 0), Vector2(ANCHO - corte, 0), Vector2(ANCHO, corte), Vector2(ANCHO, ALTO - corte),
		Vector2(ANCHO - corte, ALTO), Vector2(corte, ALTO), Vector2(0, ALTO - corte), Vector2(0, corte),
	])
	draw_colored_polygon(fondo, Color.from_hsv(tono_panel, 0.6, 0.18, 0.78))
	# Borde: una línea entre cada par de vértices vecinos.
	for i in fondo.size():
		draw_line(fondo[i], fondo[(i + 1) % fondo.size()], Color.from_hsv(tono_panel, 0.35, 0.95), 2.0)

	# Puntaje (texto) y una moneda (círculo).
	draw_string(fuente, Vector2(18, 30), "PUNTAJE", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.from_hsv(tono_panel, 0.3, 0.85))
	draw_string(fuente, Vector2(18, 62), "%d  (%d/%d)" % [puntaje, recogidos, total], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, blanco)
	draw_circle(Vector2(ANCHO - 34, 48), 13.0, Color.from_hsv(0.13, 0.85, 1.0))
	draw_circle(Vector2(ANCHO - 34, 48), 7.0, Color.from_hsv(0.11, 0.9, 0.8))

	# Tiempo: el tono va de verde (H = 0.33) con todo el tiempo a rojo (H = 0) al final.
	var fraccion := clampf(tiempo / tiempo_total, 0.0, 1.0)
	var color_tiempo := Color.from_hsv(0.33 * fraccion, 0.85, 0.95)
	draw_string(fuente, Vector2(ANCHO - 170, 30), "TIEMPO %d s" % ceili(tiempo), HORIZONTAL_ALIGNMENT_RIGHT, 110, 15, color_tiempo)
	draw_rect(Rect2(18, 78, ANCHO - 36, 14), Color.from_hsv(0.0, 0.0, 0.3, 0.8))
	draw_rect(Rect2(18, 78, (ANCHO - 36) * fraccion, 14), color_tiempo)

	# Regresamos a la matriz identidad para lo que va en coordenadas de pantalla.
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var pantalla := get_viewport_rect().size
	draw_string(fuente, Vector2(24, pantalla.y - 20), "Flechas o WASD: moverte   ·   Espacio: saltar", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.from_hsv(0.0, 0.0, 1.0, 0.85))

	# ---------- Pantallas de «ganaste» y «perdiste» ----------
	if estado != JUGANDO:
		var gano := estado == GANASTE
		var tono := 0.33 if gano else 0.0  # verde si ganaste, rojo si perdiste
		draw_rect(Rect2(Vector2.ZERO, pantalla), Color.from_hsv(tono, 0.7, 0.12, 0.75))
		var y := pantalla.y / 2.0
		var titulo := "¡GANASTE!" if gano else "PERDISTE"
		draw_string(fuente, Vector2(0, y - 20), titulo, HORIZONTAL_ALIGNMENT_CENTER, pantalla.x, 72, Color.from_hsv(tono, 0.55, 1.0))
		draw_string(fuente, Vector2(0, y + 30), motivo, HORIZONTAL_ALIGNMENT_CENTER, pantalla.x, 26, blanco)
		draw_string(fuente, Vector2(0, y + 75), "Puntaje: %d   ·   Presiona R para jugar otra vez" % puntaje, HORIZONTAL_ALIGNMENT_CENTER, pantalla.x, 20, Color.from_hsv(0.0, 0.0, 0.85))
