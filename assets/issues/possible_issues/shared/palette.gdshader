shader_type canvas_item;
render_mode unshaded;

// Snaps the finished picture to the moonlight palette. Soft glows become a dot pattern, like the drawn art.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

const int GREY = 0;
const int BLUE = 8;
const int MINT = 16;
const int RED = 23;
const int AMBER = 30;
const int COLORS = 36;
const vec3 PALETTE[36] = vec3[36](
	vec3(0.0), vec3(7.0, 9.0, 24.0), vec3(34.0, 32.0, 52.0), vec3(57.0, 76.0, 98.0), vec3(98.0, 109.0, 131.0), vec3(164.0, 194.0, 205.0), vec3(203.0, 219.0, 252.0), vec3(247.0, 248.0, 248.0),
	vec3(0.0), vec3(7.0, 9.0, 24.0), vec3(9.0, 15.0, 51.0), vec3(9.0, 30.0, 77.0), vec3(10.0, 76.0, 160.0), vec3(38.0, 132.0, 206.0), vec3(54.0, 181.0, 245.0), vec3(203.0, 219.0, 252.0),
	vec3(0.0), vec3(5.0, 67.0, 63.0), vec3(0.0, 122.0, 104.0), vec3(0.0, 176.0, 147.0), vec3(37.0, 233.0, 180.0), vec3(169.0, 245.0, 220.0), vec3(247.0, 248.0, 248.0),
	vec3(0.0), vec3(42.0, 10.0, 23.0), vec3(107.0, 21.0, 48.0), vec3(181.0, 42.0, 69.0), vec3(255.0, 77.0, 79.0), vec3(255.0, 154.0, 140.0), vec3(247.0, 248.0, 248.0),
	vec3(0.0), vec3(58.0, 26.0, 16.0), vec3(138.0, 74.0, 18.0), vec3(255.0, 181.0, 71.0), vec3(255.0, 226.0, 160.0), vec3(247.0, 248.0, 248.0));
const vec3 KEPT[13] = vec3[13](
	vec3(250.0, 247.0, 213.0), vec3(222.0, 212.0, 175.0), vec3(129.0, 149.0, 222.0), vec3(173.0, 194.0, 251.0), vec3(95.0, 108.0, 173.0), vec3(69.0, 78.0, 126.0),
	vec3(38.0, 43.0, 66.0), vec3(18.0, 20.0, 28.0), vec3(10.0, 76.0, 160.0), vec3(37.0, 233.0, 180.0), vec3(255.0, 77.0, 79.0), vec3(3.0, 20.0, 21.0), vec3(2.0, 34.0, 33.0));
const int DOTS[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);

vec3 oklab(vec3 color) {
	vec3 c = mix(color / 12.92, pow((color + 0.055) / 1.055, vec3(2.4)), step(0.04045, color));
	vec3 lms = pow(vec3(
		dot(c, vec3(0.4122215, 0.5363325, 0.0514460)),
		dot(c, vec3(0.2119035, 0.6806995, 0.1073970)),
		dot(c, vec3(0.0883025, 0.2817188, 0.6299787))), vec3(1.0 / 3.0));
	return vec3(
		dot(lms, vec3(0.2104543, 0.7936178, -0.0040720)),
		dot(lms, vec3(1.9779985, -2.4285922, 0.4505937)),
		dot(lms, vec3(0.0259040, 0.7827718, -0.8086758)));
}

bool is_same(vec3 a, vec3 b) {
	vec3 gap = abs(a - b);
	return max(gap.r, max(gap.g, gap.b)) < 1.5;
}

void fragment() {
	vec3 color = texelFetch(screen_texture, ivec2(FRAGCOORD.xy), 0).rgb * 255.0;
	bool is_ready = false;
	for (int i = 0; i < COLORS; i++) {
		is_ready = is_ready || is_same(color, PALETTE[i]);
	}
	for (int i = 0; i < 13; i++) {
		is_ready = is_ready || is_same(color, KEPT[i]);
	}
	if (!is_ready) {
		vec3 lab = oklab(color / 255.0);
		float hue = degrees(atan(lab.z, lab.y));
		int first = BLUE;
		int last = MINT - 1;
		if (length(lab.yz) < 0.036) {
			first = GREY;
			last = BLUE - 1;
		} else if (hue >= -38.0 && hue < 48.0) {
			first = RED;
			last = AMBER - 1;
		} else if (hue >= 48.0 && hue < 113.0) {
			first = AMBER;
			last = COLORS - 1;
		} else if (hue >= 113.0 || hue < -160.0) {
			first = MINT;
			last = RED - 1;
		}
		ivec2 cell = ivec2(mod(floor(FRAGCOORD.xy), 4.0));
		float dot_level = (float(DOTS[cell.y * 4 + cell.x]) + 0.5) / 16.0;
		vec3 picked = PALETTE[last];
		float below = 0.0;
		for (int i = first; i < last; i++) {
			float above = oklab(PALETTE[i + 1] / 255.0).x;
			if (lab.x < above) {
				picked = (lab.x - below) / (above - below) > dot_level ? PALETTE[i + 1] : PALETTE[i];
				break;
			}
			below = above;
		}
		color = picked;
	}
	COLOR = vec4(color / 255.0, 1.0);
}
