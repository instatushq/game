shader_type canvas_item;

uniform bool is_gold = false;

void fragment() {
	vec3 color = COLOR.rgb;
	if (is_gold && color.b > color.r + 0.157 && color.g > 0.47) {
		COLOR.rgb = vec3(1.0, 0.886, 0.47);
	} else if (is_gold && color.r > 0.176 && color.r < 0.59 && color.g < 0.39 && color.r >= color.g) {
		COLOR.rgb = min(vec3(0.84, 0.59, 0.18) * (color.r + color.g + color.b) / 0.88, vec3(1.0));
	}
}
