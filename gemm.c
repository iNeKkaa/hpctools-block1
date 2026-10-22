#include "gemm.h"

/* -------------------------------------------------------------------------
 * compute_XtX
 *
 * Compute XtX = X^T * X.
 *
 * XtX is symmetric, so only the upper triangle is accumulated.
 *
 * X is stored row-major. Traversing observations first makes accesses to X
 * contiguous in memory and improves cache locality compared with V1.
 * ---------------------------------------------------------------------- */
void compute_XtX(const double X[], double XtX[], int N, int p) {

  /* Initialize the upper triangle. */
  for (int a = 0; a < p; a++) {
    for (int b = a; b < p; b++) {
      XtX[a * p + b] = 0.0;
    }
  }

  /* Traverse X row by row. */
  for (int i = 0; i < N; i++) {
    for (int a = 0; a < p; a++) {
      double xa = X[i * p + a];

      for (int b = a; b < p; b++) {
        XtX[a * p + b] += xa * X[i * p + b];
      }
    }
  }

  /* Fill the lower triangle from the upper triangle. */
  for (int a = 0; a < p; a++) {
    for (int b = a + 1; b < p; b++) {
      XtX[b * p + a] = XtX[a * p + b];
    }
  }
}
