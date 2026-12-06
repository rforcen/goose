// non reentrant gmp arena implementation

#include <gmp.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

// exteranl calls
void gmp_mem_init(size_t slab_bytes);
void gmp_mem_release_all(void);

// internal types
typedef struct ArenaSlab {
    struct ArenaSlab *next;
    size_t cap;
    size_t used;
    uint8_t data[];
} ArenaSlab;

typedef struct {
    ArenaSlab *head;
    size_t default_slab_size;
} GmpArena;

static GmpArena g_arena = { NULL, 4u * 1024u * 1024u };

static void free_all_slabs(void) {
    ArenaSlab *it = g_arena.head;
    while (it) {
        ArenaSlab *next = it->next;
        free(it);
        it = next;
    }
    g_arena.head = NULL;
}

static ArenaSlab *arena_add_slab(size_t min_size) {
    size_t cap = min_size > g_arena.default_slab_size ? min_size : g_arena.default_slab_size;
    ArenaSlab *slab = (ArenaSlab *)malloc(sizeof(ArenaSlab) + cap);
    if (!slab) {
        puts("arena_add_slab: malloc failed");
        abort();
    }
    slab->next = g_arena.head;
    slab->cap = cap;
    slab->used = 0;
    g_arena.head = slab;
    return slab;
}

// gmp alloc
static void *gmp_hook_alloc(size_t alloc_size) {
    if (alloc_size == 0) {
        alloc_size = 1;
    }
    /* Alineación a 16 bytes para limbs / alineación segura */
    size_t aligned = (alloc_size + 15u) & ~(size_t)15u;
    if (aligned < alloc_size) {
        abort();
    }

    ArenaSlab *slab = g_arena.head;
    if (!slab || slab->used + aligned > slab->cap) {
        slab = arena_add_slab(aligned);
    }

    void *ptr = slab->data + slab->used;
    slab->used += aligned;
    return ptr;
}

// gmp realloc
static void *gmp_hook_realloc(void *ptr, size_t old_size, size_t new_size) {
    void *next = gmp_hook_alloc(new_size);
    size_t copy_len = old_size < new_size ? old_size : new_size;
    if (ptr && copy_len > 0) {
        memcpy(next, ptr, copy_len);
    }
    return next;
}

// gmp free
static void gmp_hook_free(void *ptr, size_t size) {
    (void)ptr;
    (void)size;
}

void gmp_mem_init(size_t slab_bytes) {
    if (g_arena.head != NULL) {
        free_all_slabs();
    }
    if (slab_bytes >= 4096u) {
        g_arena.default_slab_size = slab_bytes;
    }
    arena_add_slab(g_arena.default_slab_size);

    // link with gmp hooks
    mp_set_memory_functions(gmp_hook_alloc, gmp_hook_realloc, gmp_hook_free);
}

void gmp_mem_release_all(void) {
    free_all_slabs();
}