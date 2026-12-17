#!/usr/bin/env python3
"""Empaqueta las tablas de los generadores originales de 6×6 y 7×7 de CuvoTimer."""
from argparse import ArgumentParser
from array import array
from collections import deque
from pathlib import Path
from runpy import run_path
from sys import byteorder


def palabras(valores):
    datos = array("H", valores)
    if byteorder != "little":
        datos.byteswap()
    return datos.tobytes()


def empaquetar(modulo):
    giros = tuple(modulo["giros_de_caras"]())
    avances, mapas, patrones = modulo["modelo_cubo"]()
    indices = {giro: i for i, giro in enumerate(giros)}
    disponibles = bytes(indices[giro] for giro, _ in patrones)
    yield bytes([len(disponibles)])
    yield disponibles

    def codigo(firma):
        return sum(valor << (2 * indice) for indice, valor in enumerate(firma))

    yield palabras(codigo(modulo["firma_del_giro"](giro)) for giro in giros)
    # Recorre el mismo grafo de avances mínimos que utiliza el prototipo.
    distancias = bytearray([255]) * (1 << (2 * (modulo["TAMANO"] - 1)))
    inicio = modulo["EJE_RESUELTO"]
    distancias[0] = 0
    pendientes = deque([inicio])
    while pendientes:
        firma = pendientes.popleft()
        for siguiente in avances[firma].values():
            indice = codigo(siguiente)
            if distancias[indice] == 255:
                distancias[indice] = distancias[codigo(firma)] + 1
                pendientes.append(siguiente)
    if 255 in distancias:
        raise ValueError("El modelo no cubre todas las firmas de giro.")
    yield distancias
    for giro in giros:
        yield palabras(mapas[giro])


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("generadores", type=Path, help="Directorio con scramble_6x6.py y scramble_7x7.py")
    base = parser.parse_args().generadores
    destino = Path(__file__).resolve().parents[1] / "CuvoTimer/ScrambleEngine/tablas-6x6-7x7.bin"
    modulos = [run_path(str(base / f"scramble_{n}x{n}.py")) for n in (6, 7)]
    destino.write_bytes(b"CUVO67X\x01" + b"".join(bloque for modulo in modulos for bloque in empaquetar(modulo)))


if __name__ == "__main__":
    main()
