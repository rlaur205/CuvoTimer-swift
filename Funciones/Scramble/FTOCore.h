#ifndef CUVO_FTO_CORE_H
#define CUVO_FTO_CORE_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Lee cuatro palabras de entropía. 1: mezcla lista, 0: error, -1: cancelación. */
int cuvo_fto_generar(const uint64_t *entropia, bool (*cancelado)(void *),
                     void *contexto, char *salida, size_t capacidad);

#ifdef __cplusplus
}
#endif
#endif
