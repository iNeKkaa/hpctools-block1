CC = gcc
OPT = O2

ifeq ($(OPT),O0)
OPTFLAGS = -O0
else
OPTFLAGS = -$(OPT) -march=native
endif

# Task 2 profiling options.
# Empty by default, so the Task 1 build remains unchanged.
EXTRA_CFLAGS =
EXTRA_LDFLAGS =
BIN = linreg

ifeq ($(DEBUG),1)
DBGFLAGS += -g -fno-omit-frame-pointer
endif

ifeq ($(GPROF),1)
DBGFLAGS += -pg
endif

CFLAGS = -std=c11 -Wall -Wextra -D_DEFAULT_SOURCE $(OPTFLAGS) $(DBGFLAGS) $(EXTRA_CFLAGS)
LDFLAGS = $(EXTRA_LDFLAGS)
LDLIBS = -lm

SRC = linreg.c rng.c gemm.c gemv.c gaussian.c gauss_jordan.c
HDR = rng.h timer.h gemm.h gemv.h gaussian.h gauss_jordan.h

# Independent numerical tests for the optimized kernels.
KERNELS = gemm.c gemv.c gaussian.c gauss_jordan.c
TESTDIR = task2/tests
TEST_BIN = test_kernels
TEST_SRC = $(TESTDIR)/test_kernels.c $(TESTDIR)/ref_kernels.c $(KERNELS)
CHECK_BIN = check_numeric
CHECK_SRC = $(TESTDIR)/check_numeric.c $(TESTDIR)/ref_kernels.c rng.c $(KERNELS)

BUILD_CMD = $(CC) $(CFLAGS) $(SRC) -o $(BIN) $(LDFLAGS) $(LDLIBS)

$(BIN): $(SRC) $(HDR) $(BIN).flags
	$(CC) $(CFLAGS) $(SRC) -o $@ $(LDFLAGS) $(LDLIBS)

$(BIN).flags: FORCE
	@echo '$(BUILD_CMD)' | cmp -s - $@ || echo '$(BUILD_CMD)' > $@

$(TEST_BIN): $(TEST_SRC) $(HDR) $(TESTDIR)/ref_kernels.h $(BIN).flags
	$(CC) $(CFLAGS) $(TEST_SRC) -o $@ $(LDFLAGS) $(LDLIBS)

$(CHECK_BIN): $(CHECK_SRC) linreg.c $(HDR) $(TESTDIR)/ref_kernels.h $(BIN).flags
	$(CC) $(CFLAGS) $(CHECK_SRC) -o $@ $(LDFLAGS) $(LDLIBS)

tests: $(TEST_BIN) $(CHECK_BIN)

test: $(TEST_BIN)
	./$(TEST_BIN)

clean:
	rm -f $(BIN) $(BIN).flags $(TEST_BIN) $(CHECK_BIN)

FORCE:

.PHONY: clean tests test FORCE
