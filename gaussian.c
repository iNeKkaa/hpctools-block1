#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include "gaussian.h"

/* -------------------------------------------------------------------------
 * gaussian_elimination_solve
 *
 * Solve the p x p system:
 *
 *   XtX * beta = Xty
 *
 * using Gaussian elimination with partial pivoting, followed by back
 * substitution:
 *
 *   1. Build an augmented p x (p+1) matrix [XtX | Xty] (work on a local
 *      copy — do not modify XtX/Xty in place, you may want to keep them
 *      for the report).
 *   2. Forward elimination: for each pivot column k = 0..p-1,
 *        a. partial pivoting: find the row r >= k with the largest
 *           absolute value in column k, and swap rows k and r if r != k
 *           (this avoids dividing by a very small/zero pivot).
 *        b. eliminate column k from all rows below k by subtracting an
 *           appropriate multiple of row k.
 *   3. Back substitution: once the augmented matrix is in upper
 *      triangular form, solve for beta[p-1], beta[p-2], ..., beta[0]
 *      from the bottom row upward.
 *
 * XtX  : p x p, row-major (read-only)
 * Xty  : p (right-hand side, read-only)
 * beta : p (output, caller-allocated)
 * ---------------------------------------------------------------------- */
void gaussian_elimination_solve(const double *XtX, const double *Xty,
                                double *beta, int p) {

  int cols = p + 1;
  double *A = malloc((size_t)p * cols * sizeof(double));
  if (!A) {
    fprintf(stderr, "Allocation failed in Gaussian solver.\n");
    exit(1);
  }

  for (int i = 0; i < p; i++) {
    for (int j = 0; j < p; j++)
      A[i * cols + j] = XtX[i * p + j];
    A[i * cols + p] = Xty[i];
  }

  for (int k = 0; k < p; k++) {
    int pivot_row = k;
    double pivot_abs = fabs(A[k * cols + k]);

    for (int i = k + 1; i < p; i++) {
      double value = fabs(A[i * cols + k]);
      if (value > pivot_abs) {
        pivot_abs = value;
        pivot_row = i;
      }
    }

    if (pivot_abs == 0.0) {
      fprintf(stderr, "Singular matrix in Gaussian solver.\n");
      free(A);
      exit(1);
    }

    if (pivot_row != k) {
      for (int j = k; j < cols; j++) {
        double tmp = A[k * cols + j];
        A[k * cols + j] = A[pivot_row * cols + j];
        A[pivot_row * cols + j] = tmp;
      }
    }

    for (int i = k + 1; i < p; i++) {
      double factor = A[i * cols + k] / A[k * cols + k];
      A[i * cols + k] = 0.0;
      for (int j = k + 1; j < cols; j++)
        A[i * cols + j] -= factor * A[k * cols + j];
    }
  }

  for (int i = p - 1; i >= 0; i--) {
    double value = A[i * cols + p];
    for (int j = i + 1; j < p; j++)
      value -= A[i * cols + j] * beta[j];
    beta[i] = value / A[i * cols + i];
  }

  free(A);
}
