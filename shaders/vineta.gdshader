// Oscurece los bordes de la pantalla (cuanto más sueño, más se cierran los "párpados").
shader_type canvas_item;

void fragment() {
	vec2 d = UV - vec2(0.5);
	d.y *= 1.25;
	float r = length(d);
	float borde = smoothstep(0.25, 0.75, r);
	// Párpados: franjas arriba y abajo que crecen con la intensidad
	float parpado = smoothstep(0.5 - COLOR.a * 0.35, 0.5 - COLOR.a * 0.35 + 0.08, abs(UV.y - 0.5));
	COLOR = vec4(COLOR.rgb, clamp(COLOR.a * (borde * 1.6 + parpado), 0.0, 0.92));
}
