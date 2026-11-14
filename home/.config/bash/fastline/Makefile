BASH_INCLUDE ?= $(shell brew --prefix bash)/include/bash
READLINE ?= $(shell brew --prefix readline)
BASH_BIN ?= $(shell brew --prefix bash)/bin/bash

CFLAGS += -O2 -Wall -Wno-unused-parameter -DHAVE_CONFIG_H \
	-I$(BASH_INCLUDE) -I$(BASH_INCLUDE)/include -I$(BASH_INCLUDE)/builtins \
	-I$(READLINE)/include \
	-DFASTLINE_BUILT_FOR_BASH='"$(shell $(BASH_BIN) -c 'printf %s "$$BASH_VERSION"')"'

fastline.so: fastline.c
	$(CC) $(CFLAGS) -bundle -undefined dynamic_lookup -o $@ $< -L$(READLINE)/lib -lreadline

clean:
	$(RM) fastline.so

.PHONY: clean
