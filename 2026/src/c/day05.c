#include <stdlib.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

enum Type {
	TYPE_APPEND,
	TYPE_MUL,
	TYPE_DIV,
	TYPE_REPLACE,
	TYPE_OCTAL,
	TYPE_BACKSPACE,
};
struct Node {
	enum Type type;
	uint16_t v1;
	uint16_t v2;
	char name[7];
};

uint64_t ipow(uint64_t base, uint64_t power) {
	uint64_t result = 1;
	for (;;) {
		if (power & 1) result *= base;
		power >>= 1;
		if (!power) break;
		base *= base;
	}
	return result;
}

struct Node parseNode(char const* const desc) {
	struct Node result = {0};
	switch (desc[1]) {
		case '*':
			sscanf(desc, "[*%hd]", &result.v1);
			result.type = TYPE_MUL;
			snprintf(result.name, 6, "[*%hd]", result.v1);
			break;
		case '/':
			sscanf(desc, "[/%hd]", &result.v1);
			result.type = TYPE_DIV;
			snprintf(result.name, 6, "[/%hd]", result.v1);
			break;
		case 'o':
			result.type = TYPE_OCTAL;
			snprintf(result.name, 6, "[oct]");
			break;
		case 'b':
			result.type = TYPE_BACKSPACE;
			snprintf(result.name, 7, "[bksp]");
			break;
		default:
			if (desc[2] == '-') {
				result.type = TYPE_REPLACE;
				sscanf(desc, "[%hd->%hd]", &result.v1, &result.v2);
				snprintf(result.name, 7, "[%hd->%hd]", result.v1, result.v2);
			} else {
				result.type = TYPE_APPEND;
				sscanf(desc, "[%hd]", &result.v1);
				snprintf(result.name, 7, "[%hd]", result.v1);
			}
			break;
	}
	return result;
}

uint64_t processNode(uint64_t value, struct Node const node) {
	uint64_t result = value;
	uint64_t original = result;
	size_t i = 0;
	switch (node.type) {
		case TYPE_APPEND:
			result *= 10;
			result += node.v1;
			break;
		case TYPE_MUL:
			result *= node.v1;
			break;
		case TYPE_DIV:
			result /= node.v1;
			break;
		case TYPE_REPLACE:
			{
				result = 0;
				do {
					uint64_t rem = value % 10;
					if (rem == node.v1) {
						rem = node.v2;
					}
					result += ipow(10, i) * rem;
					value /= 10;
					i += 1;
				} while (value > 0);
			} break;
		case TYPE_OCTAL:
			{
				result = 0;
				while (value > 0) {
					result += ipow(10, i) * (value % 8);
					value /= 8;
					i += 1;
				}
			} break;
		case TYPE_BACKSPACE:
			result /= 10;
			break;
	}
	return (result > 9999) ? original : result;
}

int isStartingPoint(struct Node node) {
	switch (node.type) {
		case TYPE_APPEND:
			return 1;
		case TYPE_REPLACE:
			if (node.v1 == 0) return 1;
			break;
		default:
			break;
	}
	return 0;
}

void parseInput(char const* const filename, struct Node* const nodes, size_t* const count) {
	FILE* file = fopen(filename, "r");
	*count = 0;
	char buf[64] = { 0 };
	char cur = 0;
	size_t i = 0;
	while ((cur = fgetc(file)) != EOF) {
		if (cur == ' ' || cur == '\n') {
			nodes[(*count)++] = parseNode(buf);
			memset(buf, 0, sizeof(buf));
			i = 0;
			continue;
		}
		buf[i++] = cur;
	}
	fclose(file);
}

int findValue(uint64_t* const values, size_t const index, uint64_t const val) {
	for (size_t i = 0; i < index; ++i) {
		if (values[i] == val) return 1;
	}
	return 0;
}

uint64_t findValues(uint64_t const value, struct Node const* const nodes, size_t const node_count, uint64_t* const values, size_t* const index, size_t const depth, size_t const max_depth) {
	if (max_depth > 0 && depth >= max_depth) return 0;
	uint64_t result = 0;
	for (size_t i = 0; i < node_count; ++i) {
		if (depth == 0 && !isStartingPoint(nodes[i])) continue;
		uint64_t val = processNode(value, nodes[i]);
		uint64_t v = findValue(values, *index, val);
		if (v == 0) {
			values[(*index)++] = val;
			result += val;
		}
		if (max_depth == 0) {
			if (v == 0) result += findValues(val, nodes, node_count, values, index, depth + 1, max_depth);
		} else {
			result += findValues(val, nodes, node_count, values, index, depth + 1, max_depth);
		}
	}
	return result;
}

extern uint64_t cPartOne(char const* const filename) {
	struct Node nodes[16] = { 0 };
	size_t count = 0;
	parseInput(filename, nodes, &count);

	uint64_t* values = (uint64_t*)calloc(count * count * count, sizeof(uint64_t));

	size_t index = 0;
	uint64_t total = findValues(0, nodes, count, values, &index, 0, 3);

	free(values);
	return total;
}

extern uint64_t cPartTwo(char const* const filename) {
	struct Node nodes[16] = { 0 };
	size_t count = 0;
	parseInput(filename, nodes, &count);

	uint64_t* values = (uint64_t*)calloc(10000, sizeof(uint64_t));

	size_t index = 0;
	uint64_t total = findValues(0, nodes, count, values, &index, 0, 0);

	free(values);
	return total;
}
