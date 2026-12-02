shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 wipe_color : hint_color = vec4(0.0392, 0.0588, 0.1176, 1.0);
uniform vec4 edge_glow : hint_color = vec4(0.0, 0.898, 1.0, 1.0);

void fragment() {
	float diag = (UV.x * 0.8 + UV.y * 0.2);
	float cut = progress * 1.15;
	if (diag > cut) {
		discard;
	}
	float glow = smoothstep(cut - 0.04, cut, diag);
	COLOR = mix(wipe_color, edge_glow, glow);
}
