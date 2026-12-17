#!/usr/bin/env python3
"""Exporta las coordenadas y distancias exactas del Pyraminx v1 de CuvoTimer."""
from argparse import ArgumentParser
from array import array
from pathlib import Path
from runpy import run_path
from sys import byteorder


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("generador", type=Path, help="Ruta a scramble_pyra.py")
    modulo = run_path(str(parser.parse_args().generador))
    aristas, vertices, distancias = modulo["modelo_pyraminx"]()
    assert (len(aristas), len(vertices), len(distancias)) == (11_520, 81, 933_120)
    assert max(distancias) < 16

    transiciones_aristas = array("H", (indice // len(vertices) for fila in aristas for indice in fila))
    if byteorder != "little":
        transiciones_aristas.byteswap()
    transiciones_vertices = bytes(indice for fila in vertices for indice in fila)
    distancias_empaquetadas = bytes(a | (b << 4) for a, b in zip(distancias[::2], distancias[1::2]))
    destino = Path(__file__).resolve().parents[1] / "CuvoTimer/ScrambleEngine/tablas-pyraminx.bin"
    destino.write_bytes(b"CUVOPYR\x01" + transiciones_aristas.tobytes() +
                        transiciones_vertices + distancias_empaquetadas)


if __name__ == "__main__":
    main()
