shader_type spatial;
// ROL MUNDO · Shader de agua que se mueve.
// vertex():   sube y baja cada vértice del plano con ondas de seno y coseno.
// fragment(): elige el color con un efecto Fresnel (de lado el agua se ve más clara)
//             y la deja un poco transparente y brillante.
render_mode blend_mix, cull_back;

uniform vec4 color_profundo : source_color = vec4(0.03, 0.22, 0.40, 1.0);
uniform vec4 color_claro : source_color = vec4(0.25, 0.65, 0.78, 1.0);
uniform float amplitud = 0.15;    // altura de las olas, en metros
uniform float frecuencia = 0.6;   // qué tan juntas están las olas
uniform float velocidad = 1.2;    // qué tan rápido avanzan
uniform float transparencia : hint_range(0.0, 1.0) = 0.8;

void vertex() {
	// Usamos la posición en el mundo para que las olas no dependan de la malla.
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fase_x = p.x * frecuencia + TIME * velocidad;
	float fase_z = p.z * frecuencia * 0.8 + TIME * velocidad * 0.7;
	VERTEX.y += amplitud * sin(fase_x) * cos(fase_z);

	// Normal de la ola: derivadas parciales de la altura respecto a x y a z.
	float dx = amplitud * frecuencia * cos(fase_x) * cos(fase_z);
	float dz = -amplitud * frecuencia * 0.8 * sin(fase_x) * sin(fase_z);
	NORMAL = normalize(vec3(-dx, 1.0, -dz));
}

void fragment() {
	// Fresnel: 0 cuando miras el agua de frente, 1 cuando la miras de lado.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(color_profundo.rgb, color_claro.rgb, fresnel);
	ROUGHNESS = 0.08; // casi espejo: se ve el reflejo del sol
	SPECULAR = 0.6;
	ALPHA = transparencia;
}
