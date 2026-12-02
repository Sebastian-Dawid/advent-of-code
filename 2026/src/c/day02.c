#include <stdint.h>
#include <stdio.h>

enum State {
	STATE_R = 0,
	STATE_O = 1,
	STATE_Y = 2,
	STATE_G = 3,
	STATE_B = 4,
	STATE_V = 5,
	STATE_MAX = 6,
};

static enum State toState(int const val) {
	switch (val) {
		case 'r':
			return STATE_R;
		case 'o':
			return STATE_O;
		case 'y':
			return STATE_Y;
		case 'g':
			return STATE_G;
		case 'b':
			return STATE_B;
		case 'v':
			return STATE_V;
		default:
			return STATE_MAX;
	}
}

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
		enum State next = toState(c);
		if (next == STATE_MAX) continue;
		dist += distance(current, next);
		current = next;
	}
	fclose(file);
	return dist;
}

extern uint64_t cPartTwo(char const* const filename) {
	FILE* file = fopen(filename, "r");
	uint64_t table[STATE_MAX] = {0};
	int c;
	while ((c = fgetc(file)) != EOF) {
		enum State s = toState(c);
		if (s == STATE_MAX) continue;
		table[s] += 1;
	}
	fclose(file);
	uint64_t result = table[STATE_R] * 6;
	enum State current = STATE_R;
	for (size_t i = STATE_V; i > 0; --i) {
		if (table[i] == 0) continue;
		result += distance(current, i) + (table[i] - 1) * 6;
		current = i;
	}
	return result;
}
