extends RefCounted
## ROL JUEGO · Evaluación de curvas en 2D (sobre el plano x-z del suelo).
## Las evaluamos nosotros con su fórmula: no usamos Curve3D ni Path3D de Godot.


## Bézier cúbica: 4 puntos de control. Pasa por P0 (t = 0) y por P3 (t = 1);
## P1 y P2 «jalan» la curva pero ella no los toca.
##     B(t) = (1−t)³·P0 + 3(1−t)²t·P1 + 3(1−t)t²·P2 + t³·P3
## Los cuatro pesos (polinomios de Bernstein) suman 1 para cualquier t.
static func bezier_cubica(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3


## B-spline cúbica uniforme y CERRADA: recorre todos los puntos de control en bucle.
## No pasa por los puntos, los aproxima, y cada tramo depende solo de 4 puntos
## vecinos (control local: mover un punto solo cambia la curva cerca de él).
## t va de 0 a 1 para dar la vuelta completa.
static func bspline_cerrada(puntos: Array[Vector2], t: float) -> Vector2:
	var n := puntos.size()
	var s := fposmod(t, 1.0) * n   # en qué parte de los n tramos vamos
	var i := int(s)                 # número de tramo
	var u := s - i                  # avance dentro del tramo, de 0 a 1
	var p0: Vector2 = puntos[(i - 1 + n) % n]
	var p1: Vector2 = puntos[i % n]
	var p2: Vector2 = puntos[(i + 1) % n]
	var p3: Vector2 = puntos[(i + 2) % n]
	# Funciones base de la B-spline cúbica uniforme (también suman 1).
	var b0 := (1.0 - u) * (1.0 - u) * (1.0 - u) / 6.0
	var b1 := (3.0 * u * u * u - 6.0 * u * u + 4.0) / 6.0
	var b2 := (-3.0 * u * u * u + 3.0 * u * u + 3.0 * u + 1.0) / 6.0
	var b3 := u * u * u / 6.0
	return b0 * p0 + b1 * p1 + b2 * p2 + b3 * p3
