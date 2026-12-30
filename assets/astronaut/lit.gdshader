shader_type canvas_item;

// Lights the edge that faces the lamp and shades the other side.

uniform vec2 lamp = vec2(-0.6, -0.8);
uniform vec4 lamp_color : source_color = vec4(0.48, 0.85, 1.0, 1.0);
uniform vec4 shade : source_color = vec4(0.48, 0.47, 0.78, 1.0);
uniform vec4 tint : source_color = vec4(1.0);

const float SHADED = 0.9;

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	vec2 to_lamp = lamp * TEXTURE_PIXEL_SIZE * 2.0;
	float open_side = 0.0;
	for (int i = 1; i <= 3; i++) {
		open_side += 1.0 - texture(TEXTURE, UV + to_lamp * float(i)).a;
	}
	float far_side = 0.0;
	for (int i = 1; i <= 5; i++) {
		far_side += 1.0 - texture(TEXTURE, UV - to_lamp * float(i) * 1.6).a;
	}
	vec3 shown = mix(color.rgb, color.rgb * shade.rgb, step(0.5, far_side) * SHADED);
	shown = mix(shown, max(shown, lamp_color.rgb), step(0.5, open_side));
	COLOR = vec4(shown, color.a) * tint;
}
