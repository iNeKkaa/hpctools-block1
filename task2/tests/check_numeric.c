/* ============================================================================
 * check_numeric.c
 *
 * Numerical check of the kernels on the real problem sizes.
 *
 * The data are generated exactly as in linreg (same generate_data(), same
 * seed handling), then:
 *   - XtX and Xty from the kernels under test (gemm.c, gemv.c) are compared
 *     with the frozen Task 1 loops (ref_kernels.c) built with the same
 *     compiler and flags;
 *   - both solvers are run on the two pairs (XtX, Xty); we report the
 *     difference between the two solutions, the error against beta_true
 *     and the relative residual of the solved system.
 *
 * Unlike linreg, the errors are printed with all their significant digits.
 * Nothing here is used for the official timings.
 *
 * Usage:
 *   ./check_numeric N p [seed] [noise_std]
 *   e.g. ./check_numeric 2000 2000 42 0.5
 * ==========================================================================*/

/* linreg.c is included as is, with its main() renamed, so that the data
 * generation is the one of the program and not a copy of it. */
#define main linreg_main
#include "../../linreg.c"
#undef main

#include <float.h>
#include "ref_kernels.h"

typedef void (*solver_fn)(const double *, const double *, double *, int);

static double max_abs(const double *v, size_t n) {
  double m = 0.0;
  for (size_t i = 0; i < n; i++)
    if (fabs(v[i]) > m) m = fabs(v[i]);
  return m;
}

static double max_abs_diff(const double *u, const double *v, size_t n) {
  double m = 0.0;
  for (size_t i = 0; i < n; i++)
    if (fabs(u[i] - v[i]) > m) m = fabs(u[i] - v[i]);
  return m;
}

static double rms_diff(const double *u, const double *v, size_t n) {
  double s = 0.0;
  for (size_t i = 0; i < n; i++)
    s += (u[i] - v[i]) * (u[i] - v[i]);
  return sqrt(s / (double)n);
}

/* ||A*x - b||_inf / (||A||_inf * ||x||_inf + ||b||_inf) */
static double relative_residual(const double *A, const double *x,
                                const double *b, int p) {
  double norm_A = 0.0, norm_r = 0.0;

  for (int i = 0; i < p; i++) {
    double sum = 0.0, row = 0.0;
    for (int j = 0; j < p; j++) {
      sum += A[i * p + j] * x[j];
      row += fabs(A[i * p + j]);
    }
    if (row > norm_A) norm_A = row;
    if (fabs(sum - b[i]) > norm_r) norm_r = fabs(sum - b[i]);
  }

  return norm_r / (norm_A * max_abs(x, (size_t)p) + max_abs(b, (size_t)p));
}

int main(int argc, char **argv) {
  if (argc < 3) {
    fprintf(stderr, "Usage: %s N p [seed] [noise_std]\n", argv[0]);
    return 1;
  }

  int N = atoi(argv[1]);
  int p = atoi(argv[2]);
  unsigned int seed = (argc > 3) ? (unsigned int)atoi(argv[3]) : 42u;
  double noise_std = (argc > 4) ? atof(argv[4]) : 0.5;
  size_t pp = (size_t)p * p;

  printf("Config: N=%d p=%d seed=%u noise_std=%.3f\n", N, p, seed, noise_std);

  rng_seed(seed);

  double *X         = malloc((size_t)N * p * sizeof(double));
  double *beta_true = malloc((size_t)p * sizeof(double));
  double *y         = malloc((size_t)N * sizeof(double));
  double *XtX       = malloc(pp * sizeof(double));
  double *Xty       = malloc((size_t)p * sizeof(double));
  double *XtX_ref   = malloc(pp * sizeof(double));
  double *Xty_ref   = malloc((size_t)p * sizeof(double));
  double *beta      = malloc((size_t)p * sizeof(double));
  double *beta_ref  = malloc((size_t)p * sizeof(double));

  if (!X || !beta_true || !y || !XtX || !Xty || !XtX_ref || !Xty_ref ||
      !beta || !beta_ref) {
    fprintf(stderr, "Allocation failed (try smaller N/p).\n");
    return 1;
  }

  generate_data(X, beta_true, y, N, p, noise_std);

  compute_XtX(X, XtX, N, p);
  compute_Xty(X, y, Xty, N, p);
  ref_compute_XtX(X, XtX_ref, N, p);
  ref_compute_Xty(X, y, Xty_ref, N, p);

  double xtx_scale = max_abs(XtX_ref, pp);
  double xty_scale = max_abs(Xty_ref, (size_t)p);
  double xtx_diff = max_abs_diff(XtX, XtX_ref, pp);
  double xty_diff = max_abs_diff(Xty, Xty_ref, (size_t)p);
  double asym = 0.0;
  for (int a = 0; a < p; a++)
    for (int b = a + 1; b < p; b++)
      if (fabs(XtX[a * p + b] - XtX[b * p + a]) > asym)
        asym = fabs(XtX[a * p + b] - XtX[b * p + a]);

  printf("XtX max |kernel - ref|: %.6e (relative to max |ref|: %.6e)\n",
         xtx_diff, xtx_diff / xtx_scale);
  printf("XtX max asymmetry: %.6e\n", asym);
  printf("Xty max |kernel - ref|: %.6e (relative to max |ref|: %.6e)\n",
         xty_diff, xty_diff / xty_scale);

  static const char *names[2] = {"gaussian", "gaussjordan"};
  solver_fn solvers[2] = {gaussian_elimination_solve, gauss_jordan_solve};

  for (int s = 0; s < 2; s++) {
    solvers[s](XtX, Xty, beta, p);
    solvers[s](XtX_ref, Xty_ref, beta_ref, p);

    double beta_scale = max_abs(beta_ref, (size_t)p);
    double d_ref = max_abs_diff(beta, beta_ref, (size_t)p);
    double e_max = max_abs_diff(beta, beta_true, (size_t)p);
    double e_rms = rms_diff(beta, beta_true, (size_t)p);
    double e_max_ref = max_abs_diff(beta_ref, beta_true, (size_t)p);
    double res = relative_residual(XtX, beta, Xty, p);
    double res_ref = relative_residual(XtX_ref, beta_ref, Xty_ref, p);

    printf("[%s] max |beta - beta_ref|: %.6e (relative: %.6e)\n",
           names[s], d_ref, d_ref / beta_scale);
    printf("[%s] max |beta - beta_true|: %.6e (ref kernels: %.6e)\n",
           names[s], e_max, e_max_ref);
    printf("[%s] rms |beta - beta_true|: %.6e\n", names[s], e_rms);
    printf("[%s] relative residual: %.6e (ref kernels: %.6e)\n",
           names[s], res, res_ref);

    /* One machine-readable line per solver. */
    printf("CSV,%d,%d,%u,%g,%s,%.6e,%.6e,%.6e,%.6e,%.6e,%.6e,%.6e,%.6e,%.6e,%.6e\n",
           N, p, seed, noise_std, names[s],
           xtx_diff / xtx_scale, asym / xtx_scale, xty_diff / xty_scale,
           d_ref, d_ref / beta_scale, e_max, e_rms, e_max_ref, res, res_ref);
  }

  free(X);
  free(beta_true);
  free(y);
  free(XtX);
  free(Xty);
  free(XtX_ref);
  free(Xty_ref);
  free(beta);
  free(beta_ref);

  return 0;
}
