// Sonámbulo: fantasma translúcido azulado con borde brillante y un leve temblor.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;

uniform vec3 tinte : source_color = vec3(0.72, 0.84, 1.0);

void vertex() {
	VERTEX.x += sin(TIME * 3.0 + VERTEX.y * 7.0) * 0.008;
	VERTEX.z += cos(TIME * 2.6 + VERTEX.y * 6.0) * 0.008;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 base = mix(COLOR.rgb, tinte, 0.6);
	ALBEDO = base + vec3(0.35, 0.45, 0.6) * fres;
	ALPHA = 0.42 + fres * 0.45;
}
