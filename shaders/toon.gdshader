// Sombreado de dibujo animado: luz en tres tonos, brillo de borde suave y
// patrones (rayas, lunares, madera, azulejos...) elegidos con el alfa del color de vértice.
shader_type spatial;
render_mode cull_back;

uniform float suavidad = 0.06;
uniform float borde_luz = 0.07;

varying vec3 pos_local;
varying vec3 pos_mundo;

vec3 a_lineal(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// El renderizador de compatibilidad ya trabaja en sRGB
	return c;
#else
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
#endif
}

float franjas(float x, float ancho) {
	return step(0.5, fract(x / ancho));
}

vec3 patron(vec3 c, float id) {
	if (id > 0.9) { // liso
		return c;
	}
	if (id > 0.8) { // rayas horizontales (pijamas)
		return mix(c, c * 0.72, franjas(pos_local.y, 0.14));
	}
	if (id > 0.7) { // lunares blancos
		vec2 p = vec2(atan(pos_local.x, pos_local.z) * 2.2, pos_local.y * 7.0);
		vec2 g = fract(p) - 0.5;
		return mix(c, vec3(0.97), (1.0 - smoothstep(0.17, 0.21, length(g))) * 0.9);
	}
	if (id > 0.6) { // tablas de madera
		float u = pos_mundo.x / 0.8;
		float tabla = floor(u);
		float ruido = fract(sin(tabla * 12.9898) * 43758.5453);
		float junta = smoothstep(0.0, 0.035, fract(u)) * smoothstep(1.0, 0.965, fract(u));
		float corte = step(0.025, fract((pos_mundo.z + ruido * 3.0) / 3.2));
		float veta = 0.96 + 0.04 * sin(pos_mundo.z * 9.0 + ruido * 20.0);
		return c * (0.88 + ruido * 0.2) * veta * mix(0.68, 1.0, junta * corte);
	}
	if (id > 0.5) { // azulejos de cocina en damero
		vec2 q = pos_mundo.xz / 0.65;
		vec2 a = floor(q);
		float tablero = mod(a.x + a.y, 2.0);
		vec2 f = fract(q);
		float junta = step(0.04, f.x) * step(0.04, f.y);
		return mix(c, vec3(0.93, 0.94, 0.97), tablero) * mix(0.72, 1.0, junta);
	}
	if (id > 0.4) { // papel pintado con rayas verticales
		float u = pos_mundo.x + pos_mundo.z;
		return mix(c, c * 0.9, franjas(u, 0.32));
	}
	if (id > 0.3) { // moqueta con motitas
		vec2 g = fract(pos_mundo.xz * 1.6) - 0.5;
		return mix(c, c * 1.22, 1.0 - smoothstep(0.07, 0.11, length(g)));
	}
	if (id > 0.2) { // cuadros (mantas y cojines)
		vec2 q = step(0.5, fract(pos_local.xz * 3.5 + pos_local.y * 0.0));
		return c * (0.82 + 0.1 * (q.x + q.y));
	}
	if (id > 0.1) { // agujeros oscuros (colador)
		vec2 p = vec2(atan(pos_local.x, pos_local.z) * 2.6, pos_local.y * 16.0);
		vec2 g = fract(p) - 0.5;
		return mix(c, c * 0.25, 1.0 - smoothstep(0.16, 0.2, length(g)));
	}
	return c;
}

void vertex() {
	pos_local = VERTEX;
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = a_lineal(patron(COLOR.rgb, COLOR.a));
	ALBEDO = base;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	METALLIC = 0.0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = base * fres * borde_luz;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float d = smoothstep(0.0, suavidad, ndl) * ATTENUATION;
	float tono = smoothstep(0.04, 0.1, d) * 0.65 + smoothstep(0.5, 0.56, d) * 0.35;
	// LIGHT_COLOR ya viene multiplicado por PI en Godot 4: hay que dividirlo
	DIFFUSE_LIGHT += LIGHT_COLOR * tono / PI;
}
