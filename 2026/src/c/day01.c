#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

struct Entry {
	uint16_t count;
	uint16_t id;
};

static void addEntry(struct Entry* const table, uint16_t const id) {
	size_t i = 0;
	struct Entry cur = table[i];
	while (!(cur.id == 0 || cur.id == id)) {
		cur = table[++i];
	}
	table[i].id = id;
	table[i].count += 1;
}

static struct Entry* parseInput(char const* const filename) {
	FILE* file = fopen(filename, "r");
	struct Entry* table = (struct Entry*)malloc(4096);
	memset(table, 0, 4096);
	char line[16] = {0};
	while (fgets(line, 16, file) != NULL) {
		uint16_t id = strtol(line, NULL, 0);
		addEntry(table, id);
	}
	fclose(file);
	return table;
}

static uint64_t findThree(struct Entry const* const table, int const smallest) {
	union { struct Entry entry; uint32_t bytes; } first, second, third;
	if (!smallest) {
		first.bytes = second.bytes = third.bytes = 0;
	} else {
		first.bytes = second.bytes = third.bytes = ~0;
	}
	size_t i = 0;
	struct Entry cur = table[i];
	do {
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
		cur = table[++i];
	} while (cur.id != 0);
	return first.entry.id * second.entry.id * third.entry.id;
}

extern uint64_t cPartOne(char const* const filename) {
	struct Entry* table = parseInput(filename);
	uint64_t result = findThree(table, 0);
	free(table);
	return result;
}

extern uint64_t cPartTwo(char const* const filename) {
	struct Entry* table = parseInput(filename);
	uint64_t result = findThree(table, 1);
	free(table);
	return result;
}
