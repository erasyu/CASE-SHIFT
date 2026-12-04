shader_type canvas_item;
// Chrono-Review "memory" look: desaturate, violet-amber split, slow scanlines, vignette.
// GL Compatibility safe (screen texture read on a CanvasLayer ColorRect).

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float wob = sin(uv.y * 90.0 + TIME * 2.2) * 0.0005 * strength;
	vec3 c = texture(screen_tex, uv + vec2(wob, 0.0)).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 lo = vec3(0.30, 0.22, 0.48);
	vec3 hi = vec3(1.00, 0.84, 0.62);
	vec3 tone = mix(lo, hi, smoothstep(0.05, 0.85, g)) * (0.55 + g * 0.75);
	vec3 outc = mix(c, tone, 0.78 * strength);
	float scan = 0.94 + 0.06 * sin((uv.y * 360.0 - TIME * 14.0));
	vec2 d = uv - 0.5;
	float vig = smoothstep(0.85, 0.25, length(d * vec2(1.25, 1.0)));
	outc *= mix(1.0, scan * (0.55 + 0.45 * vig), strength);
	COLOR = vec4(outc, 1.0);
}
