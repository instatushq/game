shader_type canvas_item;

#include "res://assets/issues/possible_issues/tempest/dots.gdshaderinc"

void fragment() {
	if (COLOR.a * 2.0 <= dot_threshold(FRAGCOORD.xy)) {
		discard;
	}
	COLOR.a = 1.0;
}
