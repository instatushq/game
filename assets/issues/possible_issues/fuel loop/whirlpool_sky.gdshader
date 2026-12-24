shader_type canvas_item;
render_mode unshaded;

const vec3 DARK = vec3(0.012, 0.016, 0.059);
const vec2 NEBULA_SIZE = vec2(834.0, 490.0);
const float DITHER[16] = { 0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0 };

uniform vec2 size = vec2(553.0, 373.0);
uniform float turn = 0.0;
uniform sampler2D sky : filter_nearest, repeat_enable;
uniform sampler2D nebula : filter_nearest;
uniform vec4 whirls[3];
uniform float whirl_turns[3];

void fragment() {
	vec2 pixel = floor(UV * size);
	vec2 from_middle = pixel - floor(size / 2.0);
	float dither = DITHER[(int(pixel.y) % 4) * 4 + int(pixel.x) % 4] / 16.0 - 0.5;
	vec3 color = mix(texture(sky, pixel / vec2(64.0, 376.0)).rgb, DARK, 0.62);

	float angle = -turn * 0.35;
	vec2 turned = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * from_middle;
	vec2 spot = turned / NEBULA_SIZE + 0.5;
	vec2 edge = smoothstep(vec2(0.0), vec2(0.12), spot) * smoothstep(vec2(0.0), vec2(0.12), 1.0 - spot);
	vec4 cloud = texture(nebula, clamp(spot, 0.0, 1.0));
	color = mix(color, cloud.rgb, cloud.a * 0.28 * edge.x * edge.y);
	color = mix(color, DARK, 0.18);

	float far = length(from_middle);
	if (far > 6.0) {
		float wave = 0.5 + 0.5 * sin(2.0 * atan(from_middle.y, from_middle.x) - turn - 3.1 * log(far / 40.0));
		wave = wave * min(1.0, 0.5 + 50.0 / far) + dither * 0.2;
		if (wave > 0.8) {
			color = mix(color, vec3(0.122, 0.267, 0.533), 0.15);
		} else if (wave > 0.55) {
			color = mix(color, vec3(0.102, 0.165, 0.447), 0.1);
		}
	}

	for (int i = 0; i < 3; i++) {
		vec2 offset = pixel - whirls[i].xy;
		float near = length(offset) / max(whirls[i].z, 1.0);
		if (whirls[i].w <= 0.0 || near >= 1.0 || length(offset) < 3.0) {
			continue;
		}
		float wave = 0.5 + 0.5 * sin(3.0 * atan(offset.y, offset.x) - whirl_turns[i] - 6.0 * log(near));
		wave = wave * min(1.0, (1.0 - near) / 0.3) + dither * 0.25;
		if (wave > 0.8) {
			color = mix(color, vec3(0.22, 0.878, 0.784), 0.2 * whirls[i].w);
		} else if (wave > 0.5) {
			color = mix(color, vec3(0.098, 0.647, 0.659), 0.13 * whirls[i].w);
		}
	}
	COLOR = vec4(color, 1.0);
}
