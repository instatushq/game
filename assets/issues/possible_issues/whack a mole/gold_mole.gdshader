shader_type canvas_item;

uniform bool is_gold = false;

const vec3 OUTLINE = vec3(1.0, 0.886, 0.627);
const vec3 BODY = vec3(1.0, 0.71, 0.278);
const vec3 SHADE = vec3(0.541, 0.29, 0.071);

void fragment() {
	vec3 color = COLOR.rgb;
	if (is_gold && color.g > 0.65) {
		COLOR.rgb = OUTLINE;
	} else if (is_gold && color.b > 0.2) {
		COLOR.rgb = mix(SHADE, BODY, step(0.7, color.b));
	}
}
