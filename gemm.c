#include "gemm.h"

/* -------------------------------------------------------------------------
 * compute_XtX
 *
 * Compute XtX = X^T * X, where:
 *   X   is N x p (row-major): X[i*p + j] is element (i,j)
 *   XtX is p x p (row-major, caller-allocated): XtX[a*p + b] is element (a,b)
 *
 *   XtX[a][b] = sum over i=0..N-1 of X[i][a] * X[i][b]
 *
 * XtX is symmetric, so only the upper triangle is computed.
 * Each computed value is copied to the corresponding lower-triangle entry.
 * ---------------------------------------------------------------------- */
void compute_XtX(const double X[], double XtX[], int N, int p) {

  for (int a = 0; a < p; a++) {
    for (int b = a; b < p; b++) {
      double sum = 0.0;

      for (int i = 0; i < N; i++) {
        sum += X[i * p + a] * X[i * p + b];
      }

      XtX[a * p + b] = sum;
      XtX[b * p + a] = sum;
    }
  }

}
