shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float halo = 0.36;
uniform float wide_halo = 0.48;
uniform float room = 0.38;

const float STEPS = 16.0;
const int DOTS[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);

vec3 blur(vec2 uv, vec2 reach, float level) {
	vec3 sum = textureLod(screen_texture, uv, level).rgb * 4.0;
	for (int i = 0; i < 8; i++) {
		float angle = float(i) * 0.785398;
		sum += textureLod(screen_texture, uv + vec2(cos(angle), sin(angle)) * reach, level).rgb * 1.5;
	}
	return sum / 16.0;
}

void fragment() {
	vec2 pixel = SCREEN_PIXEL_SIZE;
	vec3 far = blur(SCREEN_UV, pixel * 14.0, 3.0) * wide_halo + blur(SCREEN_UV, pixel * 40.0, 4.5) * room;
	ivec2 cell = ivec2(mod(floor(FRAGCOORD.xy), 4.0));
	float dot_level = (float(DOTS[cell.y * 4 + cell.x]) + 0.5) / 16.0 - 0.5;
	far = clamp(round(far * STEPS + dot_level * 0.9) / STEPS, 0.0, 1.0);
	COLOR = vec4(blur(SCREEN_UV, pixel * 4.0, 1.5) * halo + far, 1.0);
}
