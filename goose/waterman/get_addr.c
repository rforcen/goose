/* goose -> python wrapper
 */

#include <stddef.h>
#include <stdint.h>

// generic goose slice T[:]
typedef struct {
  void *data;
  int64_t len;
} gs_slice;

uint64_t gs_get_addr(gs_slice src) { return (uint64_t)src.data; }