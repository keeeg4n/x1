#include "support.h"
int main(void) {
    initialise_benchmark();
    warm_caches(1);
    int result = benchmark();
#ifdef HOST_RESULT
    if (result != HOST_RESULT) return 1;
#endif
    return verify_benchmark(result) != 1;
}
