CC = gcc
OPT = O2

ifeq ($(OPT),O0)
OPTFLAGS = -O0
else
OPTFLAGS = -$(OPT) -march=native
endif

CFLAGS = -std=c11 -Wall -Wextra -D_DEFAULT_SOURCE $(OPTFLAGS)
LDLIBS = -lm
SRC = linreg.c rng.c gemm.c gemv.c gaussian.c gauss_jordan.c

linreg: $(SRC)
	$(CC) $(CFLAGS) $(SRC) -o $@ $(LDLIBS)

clean:
	rm -f linreg

.PHONY: clean
