#include "gemm.h"

#ifndef XTX_TILE
#define XTX_TILE 256
#endif

#ifndef XTX_CHUNK_BYTES
#define XTX_CHUNK_BYTES (512 * 1024)
#endif

#ifndef XTX_NO_TILE_BYTES
#define XTX_NO_TILE_BYTES (512 * 1024)
#endif

/* -------------------------------------------------------------------------
 * compute_XtX
 *
 * Compute XtX = X^T * X.
 *
 * Only the upper triangle is computed because XtX is symmetric.
 * X is traversed row by row and the computation is cache blocked.
 *
 * restrict tells the compiler that X and XtX do not overlap.
 * Four rows of X are accumulated during the same pass over each block.
 * ---------------------------------------------------------------------- */
void compute_XtX(const double X[restrict],
                 double XtX[restrict],
                 int N, int p) {

  int row_bytes = p * (int)sizeof(double);
  int chunk = (row_bytes > 0) ? XTX_CHUNK_BYTES / row_bytes : 1;

  if (chunk < 1) {
    chunk = 1;
  }

  int tile = XTX_TILE;

  if ((long)p * p * 4 <= (long)XTX_NO_TILE_BYTES) {
    tile = p;
  }

  /* Initialize the upper triangle. */
  for (int a = 0; a < p; a++) {
    for (int b = a; b < p; b++) {
      XtX[a * p + b] = 0.0;
    }
  }

  for (int i0 = 0; i0 < N; i0 += chunk) {
    int i1 = (i0 + chunk < N) ? i0 + chunk : N;

    for (int a0 = 0; a0 < p; a0 += tile) {
      int a1 = (a0 + tile < p) ? a0 + tile : p;

      for (int b0 = a0; b0 < p; b0 += tile) {
        int b1 = (b0 + tile < p) ? b0 + tile : p;

        int i = i0;

        /* Process four rows at a time. */
        for (; i + 3 < i1; i += 4) {
          for (int a = a0; a < a1; a++) {

            double x0 = X[i * p + a];
            double x1 = X[(i + 1) * p + a];
            double x2 = X[(i + 2) * p + a];
            double x3 = X[(i + 3) * p + a];

            int bstart = (b0 > a) ? b0 : a;

            for (int b = bstart; b < b1; b++) {
              double sum = XtX[a * p + b];

              sum += x0 * X[i * p + b];
              sum += x1 * X[(i + 1) * p + b];
              sum += x2 * X[(i + 2) * p + b];
              sum += x3 * X[(i + 3) * p + b];

              XtX[a * p + b] = sum;
            }
          }
        }

        /* Remaining rows. */
        for (; i < i1; i++) {
          for (int a = a0; a < a1; a++) {
            double xa = X[i * p + a];
            int bstart = (b0 > a) ? b0 : a;

            for (int b = bstart; b < b1; b++) {
              XtX[a * p + b] += xa * X[i * p + b];
            }
          }
        }
      }
    }
  }

  /* Fill the lower triangle. */
  for (int a = 0; a < p; a++) {
    for (int b = a + 1; b < p; b++) {
      XtX[b * p + a] = XtX[a * p + b];
    }
  }
}
