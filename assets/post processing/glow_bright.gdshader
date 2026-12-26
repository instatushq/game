shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	vec3 color = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	float most = max(color.r, max(color.g, color.b));
	float least = min(color.r, min(color.g, color.b));
	float saturation = (most - least) / max(most, 0.001);
	float strength = clamp((most - 0.52) / 0.35, 0.0, 1.0) * clamp((saturation - 0.28) / 0.3, 0.0, 1.0);
	COLOR = vec4(color * strength, 1.0);
}
