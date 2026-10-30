/* ============================================================================
 * test_kernels.c
 *
 * Tests of the two kernels changed in Task 2, compute_XtX() (gemm.c) and
 * compute_Xty() (gemv.c):
 *
 *   [1] a small case computed by hand;
 *   [2] comparison with the Task 1 loops (ref_kernels.c), for sizes that do
 *       not fall exactly on the blocks of gemm.c: N not a multiple of the
 *       4 rows of a pass, and p = 400 and p = 513, the cases where the tiles
 *       of 256 are used with an incomplete last tile. The output arrays are
 *       filled with a wrong value before the call, so a kernel that forgets
 *       to set XtX or Xty to zero fails the test.
 *
 * In [2] the results cannot be bit for bit the ones of Task 1, because the
 * order of the additions changes the rounding. For these sizes, the
 * rounding errors are about N * 1e-16 = 1e-13 times the largest value of
 * the result, so we accept a difference of 1e-10 times this value. A missing
 * or duplicated term gives a much larger difference.
 *
 * Usage:
 *   ./test_kernels          (exit status 0 if every test passes)
 * ==========================================================================*/

#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include "../../gemm.h"
#include "../../gemv.h"
#include "ref_kernels.h"

static int n_checks = 0;
static int n_failed = 0;

static void check(int ok, const char *what, int N, int p) {
  n_checks++;
  if (!ok) {
    n_failed++;
    printf("  FAIL: %s (N=%d, p=%d)\n", what, N, p);
  }
}

/* Random value in [-1, 1). */
static double rand_unit(void) {
  return 2.0 * rand() / ((double)RAND_MAX + 1.0) - 1.0;
}

/* [1] X = [1 2; 3 4; 5 6], y = [1 1 1]: XtX = [35 44; 44 56], Xty = [9 12] */
static void test_hand_case(void) {
  const double X[6] = {1, 2, 3, 4, 5, 6};
  const double y[3] = {1, 1, 1};
  double XtX[4] = {-1, -1, -1, -1};
  double Xty[2] = {-1, -1};

  compute_XtX(X, XtX, 3, 2);
  compute_Xty(X, y, Xty, 3, 2);
  check(XtX[0] == 35 && XtX[1] == 44 && XtX[2] == 44 && XtX[3] == 56,
        "XtX of the 3x2 case", 3, 2);
  check(Xty[0] == 9 && Xty[1] == 12, "Xty of the 3x2 case", 3, 2);
}

/* [2] Comparison with the Task 1 loops. */
static void test_against_task1(int N, int p) {
  size_t pp = (size_t)p * p;
  double *X = malloc((size_t)N * p * sizeof(double));
  double *y = malloc((size_t)N * sizeof(double));
  double *XtX = malloc(pp * sizeof(double));
  double *Xty = malloc((size_t)p * sizeof(double));
  double *ref = malloc(pp * sizeof(double));
  double *refv = malloc((size_t)p * sizeof(double));
  int ok_xtx = 1, ok_xty = 1;

  if (!X || !y || !XtX || !Xty || !ref || !refv) {
    fprintf(stderr, "Allocation failed in the tests.\n");
    exit(2);
  }
  for (size_t i = 0; i < (size_t)N * p; i++) X[i] = rand_unit();
  for (int i = 0; i < N; i++) y[i] = rand_unit();
  for (size_t i = 0; i < pp; i++) XtX[i] = 1.0e300;
  for (int a = 0; a < p; a++) Xty[a] = 1.0e300;

  compute_XtX(X, XtX, N, p);
  compute_Xty(X, y, Xty, N, p);
  ref_compute_XtX(X, ref, N, p);
  ref_compute_Xty(X, y, refv, N, p);

  /* The whole matrix is compared, so both halves of XtX are checked. */
  double max_xtx = 0.0, max_xty = 0.0;
  for (size_t i = 0; i < pp; i++) max_xtx = fmax(max_xtx, fabs(ref[i]));
  for (int a = 0; a < p; a++) max_xty = fmax(max_xty, fabs(refv[a]));
  for (size_t i = 0; i < pp; i++)
    if (!(fabs(XtX[i] - ref[i]) <= 1e-10 * max_xtx)) ok_xtx = 0;
  for (int a = 0; a < p; a++)
    if (!(fabs(Xty[a] - refv[a]) <= 1e-10 * max_xty)) ok_xty = 0;
  check(ok_xtx, "XtX differs from Task 1", N, p);
  check(ok_xty, "Xty differs from Task 1", N, p);

  free(X); free(y); free(XtX); free(Xty); free(ref); free(refv);
}

int main(void) {
  static const int Ns[] = {1, 7, 1001};
  static const int ps[] = {1, 5, 63, 300, 400, 513};

  test_hand_case();
  for (size_t i = 0; i < sizeof Ns / sizeof Ns[0]; i++)
    for (size_t j = 0; j < sizeof ps / sizeof ps[0]; j++)
      test_against_task1(Ns[i], ps[j]);

  printf("%d checks, %d failed\n", n_checks, n_failed);
  return n_failed == 0 ? 0 : 1;
}
