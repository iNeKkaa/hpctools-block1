#include "gemv.h"

/* -------------------------------------------------------------------------
 * compute_Xty
 *
 * Compute Xty = X^T * y.
 *
 * X is stored row-major. Traversing observations first makes accesses to X
 * contiguous in memory and improves cache locality.
 * ---------------------------------------------------------------------- */
void compute_Xty(const double X[], const double y[],
                 double Xty[], int N, int p) {

  for (int a = 0; a < p; a++) {
    Xty[a] = 0.0;
  }

  for (int i = 0; i < N; i++) {
    double yi = y[i];

    for (int a = 0; a < p; a++) {
      Xty[a] += X[i * p + a] * yi;
    }
  }
}
