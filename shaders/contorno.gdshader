// Contorno negro de cómic: se dibuja la malla un poco hinchada y por dentro.
// El grosor crece con la distancia para que se vea parecido cerca y lejos.
shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;

uniform float grosor = 0.012;
uniform vec4 color : source_color = vec4(0.12, 0.09, 0.17, 1.0);

void vertex() {
	float distancia = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * grosor * clamp(distancia * 0.22, 0.7, 3.0);
}

void fragment() {
	ALBEDO = color.rgb;
}
