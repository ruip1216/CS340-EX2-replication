CC = clang
CFLAGS = -O2 -I./polybench/utilities
ASAN_FLAGS = -fsanitize=address -g
LDLIBS = -lm

POLYBENCH_UTILS = ./polybench/utilities/polybench.c

GEMM_DIR = ./polybench/linear-algebra/blas/gemm
CHOLESKY_DIR = ./polybench/linear-algebra/solvers/cholesky
MVT_DIR = ./polybench/linear-algebra/kernels/mvt

TARGETS = gemm_normal gemm_asan \
          cholesky_normal cholesky_asan \
          mvt_normal mvt_asan

.PHONY: all clean

all: $(TARGETS)

# GEMM
gemm_normal: $(GEMM_DIR)/gemm.c $(POLYBENCH_UTILS)
	$(CC) $(CFLAGS) -I$(GEMM_DIR) $(POLYBENCH_UTILS) $< -o $@ $(LDLIBS)

gemm_asan: $(GEMM_DIR)/gemm.c $(POLYBENCH_UTILS)
	$(CC) $(CFLAGS) $(ASAN_FLAGS) -I$(GEMM_DIR) $(POLYBENCH_UTILS) $< -o $@ $(LDLIBS)

# Cholesky
cholesky_normal: $(CHOLESKY_DIR)/cholesky.c $(POLYBENCH_UTILS)
	$(CC) $(CFLAGS) -I$(CHOLESKY_DIR) $(POLYBENCH_UTILS) $< -o $@ $(LDLIBS)

cholesky_asan: $(CHOLESKY_DIR)/cholesky.c $(POLYBENCH_UTILS)
	$(CC) $(CFLAGS) $(ASAN_FLAGS) -I$(CHOLESKY_DIR) $(POLYBENCH_UTILS) $< -o $@ $(LDLIBS)

# MVT
mvt_normal: $(MVT_DIR)/mvt.c $(POLYBENCH_UTILS)
	$(CC) $(CFLAGS) -I$(MVT_DIR) $(POLYBENCH_UTILS) $< -o $@ $(LDLIBS)

mvt_asan: $(MVT_DIR)/mvt.c $(POLYBENCH_UTILS)
	$(CC) $(CFLAGS) $(ASAN_FLAGS) -I$(MVT_DIR) $(POLYBENCH_UTILS) $< -o $@ $(LDLIBS)

clean:
	rm -f $(TARGETS)
