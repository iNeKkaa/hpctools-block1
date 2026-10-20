#include "ref_kernels.h"

/* -------------------------------------------------------------------------
 * Reference kernels for the tests.
 *
 * ref_compute_XtX / ref_compute_Xty are frozen copies of the Task 1 loops
 * (gemm.c and gemv.c at commit 28cad85). They must never be optimized: the
 * optimized kernels are compared against them.
 * ---------------------------------------------------------------------- */
void ref_compute_XtX(const double X[], double XtX[], int N, int p) {

  for (int a = 0; a < p; a++) {
    for (int b = 0; b < p; b++) {
      double sum = 0.0;
      for (int i = 0; i < N; i++) {
        sum += X[i * p + a] * X[i * p + b];
      }
      XtX[a * p + b] = sum;
    }
  }

}

void ref_compute_Xty(const double X[], const double y[], double Xty[],
                     int N, int p) {

  for (int a = 0; a < p; a++) {
    double sum = 0.0;
    for (int i = 0; i < N; i++) {
      sum += X[i * p + a] * y[i];
    }
    Xty[a] = sum;
  }

}
