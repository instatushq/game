shader_type canvas_item;

// The black hole over its painted sky. Every ring of the disc turns on its own, the inner ones faster.
// Crystals it has eaten turn the disc to molten gold from the inside out.

const vec2 MIDDLE = vec2(430.0, 149.0);
const float HOLE = 56.0;
const float GLOW_RING = 68.0;
const float RING_EDGE = 74.0;
const float DISC_START = 62.0;
const float DISC_END = 196.0;
const float FLAT = 0.235;
const float TILT = -0.175;
const float BAND = 9.0;

uniform float turned = 0.0;
uniform float sway = 0.0;
uniform float size = 1.0;
uniform float warmth = 0.0;
uniform float fed = 0.0;

float random(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

float streaks(float band, float angle, float pieces) {
	float cell = mod(floor(angle / TAU * pieces), pieces);
	return random(vec2(band, cell + pieces));
}

vec2 rotated(vec2 at, float angle) {
	return vec2(at.x * cos(angle) + at.y * sin(angle), at.y * cos(angle) - at.x * sin(angle));
}

vec4 fire_light(float heat) {
	if (heat > 0.96) {
		return vec4(1.0, 0.816, 0.596, 1.0);
	}
	if (heat > 0.72) {
		return vec4(1.0, 0.545, 0.29, 1.0);
	}
	if (heat > 0.38) {
		return vec4(0.984, 0.173, 0.345, 1.0);
	}
	if (heat > 0.1) {
		return vec4(0.6, 0.063, 0.365, 1.0);
	}
	if (heat > -0.06) {
		return vec4(0.318, 0.051, 0.341, 1.0);
	}
	return vec4(0.0);
}

vec4 molten_light(float heat) {
	if (heat > 0.96) {
		return vec4(1.0, 0.965, 0.847, 1.0);
	}
	if (heat > 0.72) {
		return vec4(1.0, 0.796, 0.361, 1.0);
	}
	if (heat > 0.38) {
		return vec4(1.0, 0.612, 0.212, 1.0);
	}
	if (heat > 0.1) {
		return vec4(0.91, 0.376, 0.18, 1.0);
	}
	if (heat > -0.06) {
		return vec4(0.659, 0.196, 0.247, 1.0);
	}
	return vec4(0.0);
}

vec4 disc(vec2 from_middle) {
	vec2 at = rotated(from_middle, TILT + sway);
	at.y /= FLAT;
	float far = length(at);
	if (far < DISC_START || far > DISC_END + 16.0) {
		return vec4(0.0);
	}
	float band = floor(far / BAND);
	float around = atan(at.y, at.x) - turned * sqrt(DISC_START / (band * BAND)) + random(vec2(band, 3.0)) * TAU;
	float pieces = 7.0 + floor(random(vec2(band, 7.0)) * 6.0);
	float piece = streaks(band, around, pieces) * 0.65 + streaks(band + 40.0, around, pieces * 3.0) * 0.35;
	float outward = (far - DISC_START) / (DISC_END - DISC_START);
	float clump = max(0.0, cos(atan(at.y, at.x) - turned * 0.8 - outward * 3.0)) * 0.12;
	float heat = 1.0 - outward * 1.02 + (piece - 0.5) * 0.52 + clump + at.x / DISC_END * 0.1 + warmth;
	float reach = fed * 1.12 - 0.02 + (piece - 0.5) * 0.16;
	if (fed > 0.0 && outward < reach) {
		bool is_edge = fed < 1.0 && outward > reach - 0.07 && heat > 0.1;
		return molten_light(is_edge ? 1.0 : heat - warmth);
	}
	return fire_light(heat);
}

vec3 ring(float far, float angle) {
	float flare = random(vec2(floor((angle - turned * 0.6) / TAU * 26.0), 5.0));
	if (far < GLOW_RING - 3.0 + floor(flare * 3.0) * 2.0) {
		return flare > 0.86 ? vec3(1.0, 0.816, 0.596) : vec3(1.0, 0.545, 0.29);
	}
	return vec3(0.984, 0.173, 0.345);
}

void fragment() {
	vec2 at = floor(UV / TEXTURE_PIXEL_SIZE) + 0.5;
	vec2 from_middle = floor((at - MIDDLE) / size) + 0.5;
	float far = length(from_middle);
	vec3 color = texture(TEXTURE, UV).rgb;
	if (far < DISC_END + 20.0) {
		vec4 in_disc = disc(from_middle);
		bool in_front = rotated(from_middle, TILT + sway).y > 0.0;
		if (!in_front) {
			color = mix(color, in_disc.rgb, in_disc.a);
		}
		if (far < RING_EDGE) {
			color = ring(far, atan(from_middle.y, from_middle.x));
		}
		if (far < HOLE) {
			color = vec3(0.027, 0.016, 0.125);
		}
		if (in_front) {
			color = mix(color, in_disc.rgb, in_disc.a);
		}
	}
	COLOR.rgb = color;
}
