# Isla de recolección

Proyecto final de Graficación: un juego 3D pequeño en Godot 4 (renderizador
Compatibility, para que se pueda exportar a web).

Caminas por una isla, juntas las 12 monedas antes de que se acabe el tiempo y
esquivas dos obstáculos: uno recorre una curva Bézier y el otro una B-spline.

## Cómo abrirlo

1. Abre Godot 4.3 o más nuevo.
2. En el administrador de proyectos, elige «Importar» y selecciona `project.godot`.
3. Presiona F5 para jugar.

## Controles

| Tecla | Acción |
| --- | --- |
| Flechas o WASD | Moverte |
| Espacio | Saltar |
| R o Enter | Jugar otra vez al terminar |

## Qué hay en cada carpeta (por rol)

| Carpeta | Rol | Piezas |
| --- | --- | --- |
| `mundo/` | Mundo | Terreno con `ArrayMesh` propio (`terreno.gd`), árboles fractales recursivos (`arbol_fractal.gd`, `bosque.gd`), material con textura, sol con sombras y fogata (`fogata.gd`), shaders propios (`agua.gdshader`, `bandas_luz.gdshader`) |
| `personaje/` | Personaje | Movimiento normalizado, salto con gravedad y animación por cuadros clave (`personaje.gd`), cámara suavizada con `dt` (`camara_sigue.gd`) |
| `juego/` | Juego | Curvas Bézier y B-spline (`curvas.gd`, `obstaculo.gd`), objetos y colisiones (`recolectable.gd`), HUD 2D con HSV (`hud.gd`), estados del juego (`juego.gd`) |

## Exportar a web

El boceto está en `entrega/boceto.png`.

El preset «Web» ya está configurado para exportar a `docs/index.html`, sin hilos
(funciona en GitHub Pages e itch.io sin configuración extra).
