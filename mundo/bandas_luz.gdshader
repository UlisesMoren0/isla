shader_type spatial;
// ROL MUNDO · Shader de bandas de luz («cel shading» o «toon»).
// Lo usan los árboles fractales. En vez de que la luz cambie suavemente,
// la cortamos en un número fijo de bandas, como en una caricatura.

uniform int bandas : hint_range(1, 8) = 2; // número de bandas de luz

void fragment() {
	// Color base: el que pusimos en cada vértice de la malla
	// (café en el tronco, verde en las hojas).
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0; // mate: sin brillo
}

void light() {
	// Ley de Lambert: lo que ilumina una luz es el coseno del ángulo entre
	// la normal N de la superficie y la dirección L hacia la luz: dot(N, L).
	float lambert = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	// ATTENUATION vale 0 en la sombra y 1 a plena luz (y baja con la distancia).
	float intensidad = lambert * ATTENUATION;
	// Cuantizar: con 2 bandas, cualquier valor se redondea hacia arriba a 0.5 o 1.0.
	float banda = ceil(intensidad * float(bandas)) / float(bandas);
	// Godot multiplica LIGHT_COLOR por PI; dividimos entre PI para compensar.
	DIFFUSE_LIGHT += banda * LIGHT_COLOR / PI;
}
