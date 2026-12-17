#!/usr/bin/env python3
"""Exporta los modelos de pegatinas de los generadores originales de CuvoTimer."""
from argparse import ArgumentParser
from pathlib import Path
from runpy import run_path


def empaquetar(cubo, megaminx):
    giros = tuple(cubo["giros_de_caras"]())
    _, mapas = cubo["modelo_cubo"]()
    patrones, distancias = cubo["distancias_eje"](giros)

    def codigo(firma):
        return sum(valor << (2 * indice) for indice, valor in enumerate(firma))

    yield b"CUVO5MX\x01"
    yield bytes(codigo(firma) for _, firma in patrones)
    tabla = bytearray(256)
    for firma, distancia in distancias.items():
        tabla[codigo(firma)] = distancia
    yield tabla
    for giro in giros:
        yield bytes(mapas[giro])

    _, giros, simples = megaminx["modelo_megaminx"]()
    for nombre in ("R++", "R--", "D++", "D--", "U", "U'"):
        yield bytes(giros[nombre])
    for mapa in simples:
        yield bytes(mapa)


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("generadores", type=Path, help="Directorio con scramble_5x5v2.py y scramble_megaminx.py")
    base = parser.parse_args().generadores
    destino = Path(__file__).resolve().parents[1] / "CuvoTimer/ScrambleEngine/tablas-5x5-megaminx.bin"
    modulos = [run_path(str(base / nombre)) for nombre in ("scramble_5x5v2.py", "scramble_megaminx.py")]
    destino.write_bytes(b"".join(empaquetar(*modulos)))


if __name__ == "__main__":
    main()
