float dot_threshold(vec2 at) {
	int x = int(at.x) & 3;
	int y = int(at.y) & 3;
	int crossed = x ^ y;
	return (float(((crossed & 1) << 3) | ((y & 1) << 2) | (crossed & 2) | ((y & 2) >> 1)) + 0.5) / 16.0;
}
