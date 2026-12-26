shader_type canvas_item;
render_mode unshaded;

// Light falls around bright things, not on them, so screens keep their own colour.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D glow : repeat_disable, filter_nearest;
uniform float on_things = 2.2;

void fragment() {
	vec3 color = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	vec3 added = min(texture(glow, UV).rgb, vec3(0.9));
	float most = max(color.r, max(color.g, color.b));
	float left = 1.0 - most;
	color += added * on_things * most * pow(left, 1.2);
	COLOR = vec4(1.0 - (1.0 - min(color, vec3(1.0))) * (1.0 - added * pow(left, 1.3)), 1.0);
}
