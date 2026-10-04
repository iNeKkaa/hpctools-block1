#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include "gauss_jordan.h"

void gauss_jordan_solve(const double *XtX, const double *Xty,
                        double *beta, int p) {

  int cols = p + 1;
  double *A = malloc((size_t)p * cols * sizeof(double));
  if (!A) {
    fprintf(stderr, "Allocation failed in Gauss-Jordan solver.\n");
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
      fprintf(stderr, "Singular matrix in Gauss-Jordan solver.\n");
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

    double pivot = A[k * cols + k];
    for (int j = k; j < cols; j++)
      A[k * cols + j] /= pivot;

    for (int i = 0; i < p; i++) {
      if (i == k) continue;
      double factor = A[i * cols + k];
      A[i * cols + k] = 0.0;
      for (int j = k + 1; j < cols; j++)
        A[i * cols + j] -= factor * A[k * cols + j];
    }
  }

  for (int i = 0; i < p; i++)
    beta[i] = A[i * cols + p];

  free(A);
}
