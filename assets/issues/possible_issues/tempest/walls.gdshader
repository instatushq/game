shader_type canvas_item;

#include "res://assets/issues/possible_issues/tempest/dots.gdshaderinc"

const float LANES = 16.0;
const int LEVELS = 5;
const int KINDS[15] = int[15](2, 2, 0, 1, 0, 0, 3, 0, 2, 1, 2, 3, 1, 0, 2);
const vec3 RAMPS[20] = vec3[20](
	vec3(9.0, 15.0, 51.0), vec3(9.0, 30.0, 77.0), vec3(10.0, 76.0, 160.0), vec3(38.0, 132.0, 206.0), vec3(54.0, 181.0, 245.0),
	vec3(7.0, 9.0, 24.0), vec3(18.0, 20.0, 28.0), vec3(57.0, 76.0, 98.0), vec3(164.0, 194.0, 205.0), vec3(203.0, 219.0, 252.0),
	vec3(7.0, 9.0, 24.0), vec3(18.0, 20.0, 28.0), vec3(38.0, 43.0, 66.0), vec3(95.0, 108.0, 173.0), vec3(129.0, 149.0, 222.0),
	vec3(7.0, 9.0, 24.0), vec3(9.0, 15.0, 51.0), vec3(5.0, 67.0, 63.0), vec3(0.0, 122.0, 104.0), vec3(0.0, 176.0, 147.0));

uniform vec2 screen = vec2(664.0, 373.0);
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
	vec2 edge = vec2(cos(angle), sin(angle)) * radius * (1.0 - 0.07 * cos(angle * 4.0));
	float turn = tilt(way + depth);
	vec2 along = vec2(cos(turn), sin(turn));
	vec2 across = vec2(-along.y, along.x);
	vec2 at = along * dot(edge, along) * (0.52 + 0.48 * UV.y);
	at += across * dot(edge, across) * UV.y * (1.0 - 0.88 * smoothstep(0.0, 9.0, depth));
	if (depth > 0.0) {
		at += (swing(way + depth) - bend) * UV.y * 0.55;
	}
	place = middle + at;
	VERTEX = place;
}

float random(float seed) {
	return fract(sin(seed * 127.1 + 11.7) * 43758.5453);
}

float noise(float at, float row) {
	float cell = floor(at);
	return mix(random(cell + row * 57.0), random(cell + 1.0 + row * 57.0), smoothstep(0.0, 1.0, fract(at)));
}

float lanes_between(float lane, float other) {
	return mod(lane - other + LANES / 2.0, LANES) - LANES / 2.0;
}

float behind_hud() {
	float clock = 1.0 - smoothstep(30.0, 90.0, length((place - vec2(screen.x / 2.0, 14.0)) * vec2(1.0, 1.6)));
	float keys = 1.0 - smoothstep(50.0, 130.0, length((place - screen + vec2(54.0, 18.0)) * vec2(1.0, 1.6)));
	float gauge = 1.0 - smoothstep(50.0, 110.0, length(place - vec2(30.0, screen.y - 60.0)));
	return max(clock, max(keys, gauge));
}

vec3 shade(vec3 color, int level) {
	if (level == 0) {
		return vec3(0.012, 0.012, 0.04);
	}
	if (level == 1) {
		return color * 0.17 + vec3(0.012, 0.01, 0.042);
	}
	if (level == 2) {
		return color * 0.4 + vec3(0.008, 0.008, 0.038);
	}
	if (level == 3) {
		return color * 0.8;
	}
	return mix(color, vec3(1.0, 0.98, 0.92), 0.5) * 0.92;
}

void fragment() {
	float lane = UV.x;
	float depth = (1.0 / UV.y - 1.0) / 0.85;
	float distance_flown = way + depth;
	float dots = dot_threshold(FRAGCOORD.xy);
	float gate_edge = distance_flown + (dots - 0.5) * 1.2;
	float world = step(gates.x, gate_edge) + step(gates.y, gate_edge);
	float mirrored = abs(mod(lane, 8.0) - 4.0);

	float band = mirrored * 4.0;
	float band_id = floor(band);
	float hue = random(band_id + world * 13.0);
	float streak = smoothstep(0.36, 0.9, noise(distance_flown * (0.06 + 0.09 * hue) + hue * 91.0, band_id));
	float patches = noise(mirrored * 1.5, 7.0) * 0.6 + noise(distance_flown * 0.07 + band_id * 0.3, 9.0) * 0.6;
	float light = 0.64 * streak * (0.35 + 0.75 * smoothstep(0.2, 0.75, patches));
	if (abs(fract(band) - 0.5) > 0.4) {
		light -= 0.3;
	}

	float line = mirrored * 14.0;
	float line_id = floor(line);
	float line_seed = random(line_id * 1.7 + 5.0 + world * 29.0);
	float line_light = smoothstep(0.5, 0.78, noise(distance_flown * (0.07 + 0.11 * line_seed) + line_seed * 37.0, line_id + 40.0));
	line_light *= step(0.3, line_seed) * step(abs(fract(line) - 0.5), 0.3);
	if (fwidth(line) < 0.55 && line_light > light) {
		light = line_light;
		hue = fract(line_seed * 7.3);
	}

	float level = light * 4.2 * mix(1.0, 0.72, 1.0 - smoothstep(-0.4, 1.0, depth)) + 1.5 * smoothstep(8.0, 13.0, depth);
	level *= 1.0 - 0.75 * behind_hud();
	int ramp = KINDS[int(world) * 5 + int(hue * 5.0)] * LEVELS;
	bool is_lit = false;
	vec3 color;

	float from_ship = abs(lanes_between(lane, ship_lane));
	level += 0.9 * ship_light * (1.0 - smoothstep(0.0, 6.0, depth)) * (1.0 - smoothstep(0.5, 1.1, from_ship));
	for (int i = 0; i < 8; i++) {
		float reach = length(vec2(lanes_between(lane, waves[i].x), (depth - waves[i].y) * 1.1));
		float strength = max(0.0, 1.0 - abs(reach - (1.0 - waves[i].z) * 2.8) * 1.3) * waves[i].z;
		if (strength > dots * 0.5) {
			is_lit = true;
			color = wave_colors[i];
			level = max(level, 1.0 + strength * 2.0);
		}
	}
	for (int i = 0; i < 4; i++) {
		float strength = (1.0 - smoothstep(0.0, 4.0, depth)) * misses[i].y;
		if (strength > dots && abs(lanes_between(lane, misses[i].x)) < 0.5) {
			is_lit = true;
			color = vec3(1.0, 0.302, 0.31);
			level = level * 0.4 + 1.4 + strength;
		}
	}
	int step_up = int(clamp(floor(level + dots), 0.0, 4.0));
	COLOR = vec4(is_lit ? shade(color, step_up) : RAMPS[ramp + step_up] / 255.0, 1.0);
}
