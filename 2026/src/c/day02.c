#include <stdint.h>
#include <stdio.h>

enum State {
	STATE_R = 0,
	STATE_O = 1,
	STATE_Y = 2,
	STATE_G = 3,
	STATE_B = 4,
	STATE_V = 5,
};

static uint64_t distance(enum State const first, enum State const second) {
	int dist = second - first;
	if (dist <= 0) dist += 6;
	return dist;
}

extern uint64_t cPartOne(char const* const filename) {
	FILE* file = fopen(filename, "r");
	uint64_t dist = 0;
	enum State current = STATE_R;
	int c;
	while ((c = fgetc(file)) != EOF) {
		enum State next;
		switch (c) {
			case 'r':
				next = STATE_R;
				break;
			case 'o':
				next = STATE_O;
				break;
			case 'y':
				next = STATE_Y;
				break;
			case 'g':
				next = STATE_G;
				break;
			case 'b':
				next = STATE_B;
				break;
			case 'v':
				next = STATE_V;
				break;
			case '\n':
				continue;
			default:
				return 0;
		}
		dist += distance(current, next);
		current = next;
	}
	fclose(file);
	return dist;
}

extern uint64_t cPartTwo(char const* const filename) {
	return 42;
}
