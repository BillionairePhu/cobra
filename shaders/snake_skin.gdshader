shader_type canvas_item;

uniform sampler2D head_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D body_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D curve_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D tail_tex : source_color, filter_linear, repeat_disable;
uniform float skin_length = 2.0;

varying vec3 curve_data;

void vertex() {
	curve_data = COLOR.rgb;
}

void fragment() {
	float d = UV.x;
	float tip = skin_length - d;
	// Mirror the camouflage so neighboring repeats share the same boundary.
	float u = abs(mod((d - 1.0) * 0.8, 2.0) - 1.0);
	vec4 skin = texture(body_tex, vec2(u, UV.y));
	vec4 curve = texture(curve_tex, curve_data.xy);
	// Keep the continuous silhouette while fading the bend into moving skin.
	float weight = curve_data.z * curve.a * smoothstep(1.0, 1.09, min(d, tip));
	float interior = 1.0 - smoothstep(0.19, 0.25, abs(UV.y - 0.5));
	// Let the moving pattern carry through the elbow. The painted corner
	// adds detail without imposing its square change of grain.
	skin.rgb = mix(skin.rgb, curve.rgb, 0.72 * weight * interior);
	vec4 head = texture(head_tex, vec2(1.0 - d, UV.y));
	// Center the tail's painted axis (y=118..123 in the 256px sprite).
	float axis = mix(0.48, 0.462, smoothstep(0.0, 0.4, tip));
	axis += 0.014 * smoothstep(0.86, 1.0, tip);
	vec4 tail = texture(tail_tex, vec2(tip, UV.y - 0.5 + axis));
	skin = mix(skin, tail, 1.0 - smoothstep(0.94, 1.0, tip));
	COLOR = mix(skin, head, 1.0 - smoothstep(0.82, 1.0, d));
}
