shader_type canvas_item;

// Mixes the dark and the lit ship. Each screen snaps on by itself and the room follows in steps.

uniform sampler2D dark : filter_nearest;
uniform float lit = 6.0;

const vec2 SHIP_SIZE = vec2(370.0, 490.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

bool within(vec2 at, vec2 from, vec2 to) {
	return all(greaterThanEqual(at, from)) && all(lessThan(at, to));
}

void fragment() {
	vec2 at = floor(UV * SHIP_SIZE);
	float shown = lit / 6.0;
	if (within(at, vec2(150.0, 221.0), vec2(216.0, 247.0))) {
		shown = step(1.0, lit);
	} else if (within(at, vec2(88.0, 210.0), vec2(136.0, 254.0))) {
		shown = step(2.0, lit);
	} else if (within(at, vec2(172.0, 253.0), vec2(194.0, 272.0))) {
		shown = step(3.0, lit);
	} else if (within(at, vec2(230.0, 230.0), vec2(300.0, 300.0))) {
		shown = step(4.0, lit);
	}
	vec4 bright = texture(TEXTURE, UV);
	COLOR = vec4(mix(texture(dark, UV).rgb, bright.rgb, shown), bright.a) * tint;
}
