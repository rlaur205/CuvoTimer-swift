#ifndef CUVO_SQUARE_ONE_CORE_H
#define CUVO_SQUARE_ONE_CORE_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

bool cuvo_sq1_cargar(const uint8_t *datos, size_t cantidad);

/* Resultado: 1 si generó la mezcla, 0 si falló y -1 si se canceló. */
int cuvo_sq1_generar(uint64_t semilla, bool (*cancelado)(void *), void *contexto,
                     char *salida, size_t capacidad);

#ifdef __cplusplus
}
#endif

#endif
