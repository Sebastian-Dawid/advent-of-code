#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#define TABLE_SIZE 8192
static uint16_t* parseInput(char const* const filename) {
	FILE* file = fopen(filename, "r");
	uint16_t* table = (uint16_t*)malloc(TABLE_SIZE);
	memset(table, 0, TABLE_SIZE);
	char line[16] = {0};
	size_t i = 0;
	while (fgets(line, 16, file) != NULL) {
		uint16_t id = strtol(line, NULL, 0);
		if (table[512 + id] == 0) {
			table[i++] = id;
		}
		table[512 + id] += 1;
	}
	fclose(file);
	return table;
}

struct Entry {
	uint16_t count;
	uint16_t id;
};

static uint64_t findThree(uint16_t const* const table, int const smallest) {
	union { struct Entry entry; uint32_t bytes; } first, second, third;
	if (!smallest) {
		first.bytes = second.bytes = third.bytes = 0;
	} else {
		first.bytes = second.bytes = third.bytes = ~0;
	}
	size_t i = 0;
	struct Entry cur = { 0 };
	do {
		cur.id = table[i];
		cur.count = table[512 + cur.id];
		if (!smallest) {
			if (first.entry.count <= cur.count) {
				first.entry = cur;
			}
			if (second.entry.count <= cur.count) {
				first.entry = second.entry;
				second.entry = cur;
			}
			if (third.entry.count <= cur.count) {
				second.entry = third.entry;
				third.entry = cur;
			}
		} else {
			if (first.entry.count >= cur.count) {
				first.entry = cur;
			}
			if (second.entry.count >= cur.count) {
				first.entry = second.entry;
				second.entry = cur;
			}
			if (third.entry.count >= cur.count) {
				second.entry = third.entry;
				third.entry = cur;
			}
		}
		i += 1;
	} while (table[i] != 0);
	return first.entry.id * second.entry.id * third.entry.id;
}

extern uint64_t cPartOne(char const* const filename) {
	uint16_t* table = parseInput(filename);
	uint64_t result = findThree(table, 0);
	free(table);
	return result;
}

extern uint64_t cPartTwo(char const* const filename) {
	uint16_t* table = parseInput(filename);
	uint64_t result = findThree(table, 1);
	free(table);
	return result;
}
