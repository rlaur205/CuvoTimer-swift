#!/usr/bin/env python3
"""Empaqueta las tablas calculadas por el generador 3x3v2 original de CuvoTimer."""
import argparse
import importlib.util
from array import array
from pathlib import Path
import sys


def palabras(valores):
    datos = array("H", valores)
    if sys.byteorder != "little":
        datos.byteswap()
    return datos.tobytes()


def empaquetar(modulo):
    fase_uno, fase_dos, cortes, _, _ = modulo.modelo_3x3()
    yield b"CUVO333\x01"
    for fase in (fase_uno, fase_dos):
        for tabla in (fase.tabla_a, fase.tabla_b, fase.tabla_c):
            yield palabras(valor for fila in tabla for valor in fila)
        yield fase.dist_ac
        yield fase.dist_bc

    indices = [65535] * (1 << 12)
    for capa, indice in cortes.items():
        mascara = sum(int(marcada) << i for i, marcada in enumerate(capa))
        indices[mascara] = indice
    yield palabras(indices)

    for (pc, oc), (pa, oa) in modulo.mapas_3x3():
        yield bytes((*pc, *oc, *pa, *oa))
    for rotacion, inversa, giros in modulo.rotaciones_ejes_3x3():
        yield bytes(valor for partes in (*rotacion, *inversa, giros) for valor in partes)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("generador", type=Path, help="Ruta a scramble_3x3v2.py")
    args = parser.parse_args()
    spec = importlib.util.spec_from_file_location("scramble_3x3v2", args.generador)
    modulo = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = modulo
    spec.loader.exec_module(modulo)
    destino = Path(__file__).resolve().parents[1] / "CuvoTimer/ScrambleEngine/tablas-3x3.bin"
    destino.write_bytes(b"".join(empaquetar(modulo)))


if __name__ == "__main__":
    main()
