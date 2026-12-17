#!/usr/bin/env python3
"""Exporta las tablas del solucionador de Square-1 v3 de CuvoTimer."""

from argparse import ArgumentParser
from array import array
from pathlib import Path
from struct import pack
from sys import byteorder, path


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("generadores", type=Path, help="Carpeta que contiene scramble_sq1v3.py")
    path.insert(0, str(parser.parse_args().generadores.resolve()))
    import scramble_sq1v3

    base = scramble_sq1v3.v2
    formas, _, giros, cortes, distancias = base.modelo_formas()
    _, giros_e, giros_a, cortes_e, cortes_a, poda_e, poda_a = base.modelo_cuadrado()
    assert len(formas) == 7356 and len(poda_e) == len(poda_a) == 80640
    destino = Path(__file__).resolve().parents[1] / "CuvoTimer/ScrambleEngine/tablas-square1.bin"
    with destino.open("wb") as archivo:
        archivo.write(b"CUVOSQ1\x01")
        for i, (cima, fondo, paridad) in enumerate(formas):
            archivo.write(pack("<HHBBHB", cima, fondo, paridad, distancias[i], cortes[i], len(giros[i])))
            for x, y, destino_giro in giros[i]:
                archivo.write(pack("<BH", 12 * x + y, destino_giro))
        for turnos, tajos, poda in ((giros_e, cortes_e, poda_e), (giros_a, cortes_a, poda_a)):
            for tabla in (turnos[4], turnos[1], *tajos):
                transiciones = array("I", tabla)
                if byteorder != "little":
                    transiciones.byteswap()
                archivo.write(transiciones.tobytes())
            archivo.write(poda)


if __name__ == "__main__":
    main()
