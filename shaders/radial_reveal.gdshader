shader_type canvas_item;

// Radial reveal anchored at the edge where the neck connects to the rest of
// the body, plus an optional directional cut used by the tail cell.
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform vec2 center = vec2(1.0, 0.5);
uniform float cut : hint_range(0.0, 0.5) = 0.5;
uniform int cut_axis = 1; // 0 = local x, 1 = local y

void fragment() {
	vec2 to_center = UV - center;
	float radius = sqrt(reveal) * 1.2;
	float mask = 1.0 - smoothstep(radius - 0.02, radius + 0.02, length(to_center));

	vec2 local = UV - vec2(0.5);
	float axis = cut_axis == 0 ? local.x : local.y;
	if (axis > cut) {
		mask = 0.0;
	}

	vec4 tex = texture(TEXTURE, UV);
	tex.a *= mask;
	COLOR = tex;
}
