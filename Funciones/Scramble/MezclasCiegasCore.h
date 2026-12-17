#ifndef CUVO_MEZCLAS_CIEGAS_CORE_H
#define CUVO_MEZCLAS_CIEGAS_CORE_H

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Escribe hasta dos índices de giro de 3x3v2. Devuelve la cantidad, o -1 si falla. */
int cuvo_bld_ajuste3(int orientacion, int *giros);

/* 1: mezcla lista, 2: estado trivial que debe volver a muestrearse, 0: error. */
int cuvo_bld_formatear(int tamano, int orientacion, const char *cuerpo,
                       char *salida, size_t capacidad);

#ifdef __cplusplus
}
#endif
#endif
