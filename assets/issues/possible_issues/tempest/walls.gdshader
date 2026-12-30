shader_type canvas_item;

const float LANES = 16.0;
const vec3 AIM = vec3(0.145, 0.914, 0.706);
const vec3 MISSED = vec3(1.0, 0.302, 0.31);
const vec3 STONE[3] = vec3[3](vec3(1.0), vec3(0.86, 0.72, 1.45), vec3(1.65, 0.60, 1.30));

uniform sampler2D tile : filter_nearest, repeat_enable;
uniform vec2 middle;
uniform vec2 radius;
uniform vec2 bend;
uniform float way;
uniform vec2 gates = vec2(1000000.0);
uniform float ship_lane;
uniform float ship_light;
uniform vec4 waves[8];
uniform vec3 wave_colors[8];
uniform vec2 misses[4];

varying vec2 place;

vec2 swing(float distance_flown) {
	return vec2(sin(distance_flown * 0.06) * 260.0 + sin(distance_flown * 0.031 + 1.0) * 200.0, cos(distance_flown * 0.05) * 120.0);
}

float tilt(float distance_flown) {
	return PI / 2.0 * (1.0 - smoothstep(0.0, 7.0, distance_flown - gates.x)) - max(0.0, distance_flown - gates.y) * 0.07;
}

void vertex() {
	float depth = (1.0 / UV.y - 1.0) / 0.85;
	float angle = UV.x / LANES * TAU;
	vec2 edge = vec2(cos(angle), sin(angle)) * radius;
	float turn = tilt(way + depth);
	vec2 along = vec2(cos(turn), sin(turn));
	vec2 across = vec2(-along.y, along.x);
	vec2 at = along * dot(edge, along) * (0.06 + 0.94 * UV.y);
	at += across * dot(edge, across) * UV.y;
	if (depth > 0.0) {
		at += (swing(way + depth) - bend) * UV.y * 0.55;
	}
	place = middle + at;
	VERTEX = place;
}

float random(float seed) {
	return fract(sin(seed * 127.1 + 11.7) * 43758.5453);
}

float lanes_between(float lane, float other) {
	return mod(lane - other + LANES / 2.0, LANES) - LANES / 2.0;
}

vec3 distance_light(vec3 stone, float steps) {
	if (steps < 2.0) {
		return stone;
	}
	if (steps < 3.0) {
		return mix(stone, vec3(0.04, 0.16, 0.36), 0.35);
	}
	if (steps < 4.0) {
		return mix(stone, vec3(0.11, 0.10, 0.42), 0.65);
	}
	if (steps < 5.0) {
		return mix(stone, vec3(0.28, 0.10, 0.46), 0.85);
	}
	if (steps < 6.0) {
		return vec3(0.56, 0.13, 0.46);
	}
	if (steps < 7.0) {
		return vec3(0.94, 0.33, 0.36);
	}
	return steps < 8.0 ? vec3(1.0, 0.71, 0.28) : vec3(1.0, 0.92, 0.70);
}

void fragment() {
	float lane = UV.x;
	float depth = (1.0 / UV.y - 1.0) / 0.85;
	float flown = way + depth;
	int world = int(step(gates.x, flown) + step(gates.y, flown));
	vec3 stone = texture(tile, vec2(lane / LANES + 0.021 + floor(flown / 2.0) * 0.137, flown / 8.0)).rgb * STONE[world];

	float angle = lane / LANES * TAU;
	float shift = (random(floor(flown * 2.0) + 3.0) - 0.5) * 0.9;
	float sunny = floor((0.5 + 0.5 * cos(angle - 3.9 + shift)) * 6.0 + 0.5) / 6.0;
	stone *= mix(vec3(0.84, 0.86, 1.04), vec3(1.22, 1.20, 1.12), sunny);
	vec3 color = distance_light(stone, floor(clamp(depth / 11.0, 0.0, 1.0) * 8.0 + 0.2));

	float from_ship = abs(lanes_between(lane, ship_lane));
	if (ship_light > 0.0 && depth < 5.6) {
		bool is_edge = abs(from_ship - 0.5) < max(fwidth(lane) * 0.8, 0.02);
		color = is_edge ? AIM * 0.85 : mix(color, AIM, 0.2 * step(from_ship, 0.5));
	}
	for (int i = 0; i < 8; i++) {
		float reach = length(vec2(lanes_between(lane, waves[i].x), (depth - waves[i].y) * 1.1));
		float strength = max(0.0, 1.0 - abs(reach - (1.0 - waves[i].z) * 1.6) * 2.0) * waves[i].z;
		color = mix(color, wave_colors[i], floor(strength * 4.0) / 4.0 * 0.6);
	}
	for (int i = 0; i < 4; i++) {
		float strength = (1.0 - smoothstep(0.0, 4.0, depth)) * misses[i].y;
		if (abs(lanes_between(lane, misses[i].x)) < 0.5) {
			color = mix(color, MISSED, floor(strength * 4.0) / 4.0 * 0.6);
		}
	}
	COLOR = vec4(color, 1.0);
}
