shader_type canvas_item;
render_mode blend_mul;

void fragment() {
	vec2 uv = UV - 0.5;
	float edge = smoothstep(0.18, 0.78, length(uv) * 1.15);
	COLOR = vec4(0.04, 0.09, 0.11, edge * 0.42);
}