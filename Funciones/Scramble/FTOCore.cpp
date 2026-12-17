#include "FTOCore.h"
#include "FTOV3Geometria.h"

#include <algorithm>
#include <array>
#include <bit>
#include <cstring>
#include <cstdint>
#include <limits>
#include <optional>
#include <random>
#include <string_view>
#include <stdexcept>
#include <unordered_map>
#include <utility>
#include <vector>

namespace {
// Búsqueda y modelo de bloques del generador propio FTO v3.
struct Cancelada {};

struct Cancelacion {
    bool (*consultar)(void *);
    void *contexto;

    void comprobar() const {
        if (consultar && consultar(contexto)) throw Cancelada{};
    }
};

using U32 = std::uint32_t;
using U64 = std::uint64_t;
using Menor = std::uint16_t;
using Distancias = std::vector<std::uint8_t>;
using Ruta = std::vector<int>;
constexpr int GIROS = 16;
constexpr int PIEZAS = 12;
constexpr int MASCARAS = 220;
constexpr int PARES = 18480;
constexpr int ESQ_TOTAL = 11520;
constexpr int RADIO_1 = 3;
constexpr U64 MASCARA_COLOR = (1ULL << 24) - 1;

constexpr U64 identidad(int bits, int divisor = 1) {
    U64 resultado = 0;
    for (int i = 0; i < PIEZAS; ++i) {
        resultado |= U64(i / divisor) << (bits * i);
    }
    return resultado;
}

constexpr auto PIEZAS_RESUELTAS = identidad(4);
constexpr auto COLORES_RESUELTOS = U32(identidad(2, 3));

template <int bits>
U64 aplicar(U64 estado, const Giro& giro) {
    U64 resultado = 0;
    for (int i = 0; i < PIEZAS; ++i) {
        resultado |= ((estado >> (bits * giro[i])) & ((1U << bits) - 1)) << (bits * i);
    }
    return resultado;
}

template <int bits>
class Permutaciones {
    static constexpr int segmento = 3 * bits;
    static constexpr int entradas = 1 << segmento;
    using Tabla = std::array<std::vector<U64>, 4>;
    std::array<Tabla, GIROS> giros;

public:
    explicit Permutaciones(const Giros& mapas) {
        for (int m = 0; m < GIROS; ++m) {
            for (int grupo = 0; grupo < 4; ++grupo) {
                auto& tabla = giros[m][grupo];
                tabla.resize(entradas);
                for (int unidad = 0; unidad < entradas; ++unidad) {
                    tabla[unidad] = aplicar<bits>(U64(unidad) << (grupo * segmento), mapas[m]);
                }
            }
        }
    }

    U64 operator()(int m, U64 estado) const {
        const auto& tabla = giros[m];
        return tabla[0][estado & (entradas - 1)] |
               tabla[1][(estado >> segmento) & (entradas - 1)] |
               tabla[2][(estado >> (2 * segmento)) & (entradas - 1)] |
               tabla[3][estado >> (3 * segmento)];
    }
};

struct Hexagonos {
    U64 aristas;
    U32 centros;
    bool operator==(const Hexagonos&) const = default;
};

struct HashHexagonos {
    std::size_t operator()(Hexagonos x) const {
        return x.aristas ^ (U64(x.centros) * 0x9E3779B97F4A7C15ULL);
    }
};

struct Estado {
    U64 esquinas = PIEZAS_RESUELTAS;
    U64 aristas = PIEZAS_RESUELTAS;
    U32 centros_a = COLORES_RESUELTOS;
    U32 centros_b = COLORES_RESUELTOS;
};

U64 forma(Hexagonos estado) {
    U64 resultado = estado.centros;
    for (int i = 0; i < PIEZAS; ++i) {
        resultado |= ((estado.aristas >> (4 * i) & 15) / 3) << (24 + 2 * i);
    }
    return resultado;
}

U64 clave_reduccion(Hexagonos estado) {
    U64 resultado = estado.centros;
    std::array<int, 4> primera{-1, -1, -1, -1};
    std::array<int, 4> segunda{-1, -1, -1, -1};
    for (int i = 0; i < PIEZAS; ++i) {
        const int pieza = estado.aristas >> (4 * i) & 15;
        const int color = pieza / 3;
        resultado |= U64(color) << (24 + 2 * i);
        if (primera[color] == -1) {
            primera[color] = pieza;
        } else if (segunda[color] == -1) {
            segunda[color] = pieza;
            if ((primera[color] + 1) % 3 != pieza % 3) {
                resultado |= 1ULL << (48 + color);
            }
        }
    }
    return resultado;
}

std::array<Menor, 4> mascaras(U32 colores) {
    std::array<Menor, 4> resultado{};
    for (int i = 0; i < PIEZAS; ++i) {
        resultado[colores >> (2 * i) & 3] |= 1U << i;
    }
    return resultado;
}

class CoordenadasColor {
    std::array<int, 4096> indices{};
    std::array<int, MASCARAS * MASCARAS> pares{};
    std::vector<Menor> mascaras_id;
public:
    using Transiciones = std::array<std::vector<Menor>, GIROS>;
    using Par = std::array<Menor, 2>;
    std::vector<Par> colores_del_par;
    Transiciones giros_simples, giros_pares;

    explicit CoordenadasColor(const Giros& giros) {
        indices.fill(-1);
        pares.fill(-1);
        for (unsigned mask = 0; mask < 4096; ++mask) {
            if (std::popcount(mask) == 3) {
                indices[mask] = int(mascaras_id.size());
                mascaras_id.push_back(Menor(mask));
            }
        }
        for (int a = 0; a < MASCARAS; ++a) {
            for (int b = 0; b < MASCARAS; ++b) {
                if (!(mascaras_id[a] & mascaras_id[b])) {
                    pares[indice_par(a, b)] = int(colores_del_par.size());
                    colores_del_par.push_back({Menor(a), Menor(b)});
                }
            }
        }
        for (int m = 0; m < GIROS; ++m) {
            auto& simple = giros_simples[m];
            auto& doble = giros_pares[m];
            for (const auto mask : mascaras_id) {
                simple.push_back(Menor(indices[aplicar<1>(mask, giros[m])]));
            }
            for (const auto [a, b] : colores_del_par) {
                doble.push_back(Menor(pares[indice_par(simple[a], simple[b])]));
            }
        }
    }

    Menor mascara(int i) const { return mascaras_id[i]; }
    Menor indice_mascara(Menor m) const { return indices[m]; }

    static int indice_par(int a, int b) { return a * MASCARAS + b; }

    Par coordenadas(U32 colores) const {
        const auto m = mascaras(colores);
        return {Menor(pares[indice_par(indices[m[0]], indices[m[1]])]),
                Menor(pares[indice_par(indices[m[2]], indices[m[3]])])};
    }
};

class Bloques {
    const Permutaciones<4>& mover_aristas;
    const Permutaciones<2>& mover_centros;
    using Terna = std::array<int, 3>;
    std::array<bool, GIROS> libre{};
    std::array<std::vector<Terna>, GIROS> mitades;

    bool conserva(U64 colores, int m) const {
        if (libre[m]) return true;
        for (const auto [a, b, c] : mitades[m]) {
            const auto color = colores >> (2 * a) & 3;
            if ((colores >> (2 * b) & 3) != color ||
                (colores >> (2 * c) & 3) != color) return false;
        }
        return true;
    }

public:
    using Vecinos = std::array<int, GIROS>;
    std::vector<Hexagonos> estados;
    std::unordered_map<Hexagonos, int, HashHexagonos> ids;
    std::vector<Vecinos> giros, giros_forma;
    std::vector<int> id_forma;
    Distancias distancias;

    Bloques(const Permutaciones<4>& aristas, const Permutaciones<2>& centros)
        : mover_aristas(aristas), mover_centros(centros) {
        for (const int m : CARAS_A) libre[m] = true;
        for (int m = 0; m < GIROS; ++m) {
            if (libre[m]) continue;
            for (int color = 0; color < 4; ++color) {
                std::vector<int> dentro, fuera;
                for (int i = color * 3; i < color * 3 + 3; ++i) {
                    (CENTROS_A[m][i] == i ? fuera : dentro).push_back(i);
                    (ARISTAS[m][i] == i ? fuera : dentro).push_back(i + 12);
                }
                if (dentro.empty()) continue;
                if (dentro.size() != 3 || fuera.size() != 3)
                    throw std::logic_error("Partición de un hexágono inválida.");
                mitades[m].push_back({dentro[0], dentro[1], dentro[2]});
                mitades[m].push_back({fuera[0], fuera[1], fuera[2]});
            }
        }

        const Hexagonos meta{PIEZAS_RESUELTAS, COLORES_RESUELTOS};
        ids.emplace(meta, 0);
        estados.push_back(meta);
        distancias.push_back(0);
        std::unordered_map<U64, int> formas;
        for (std::size_t id = 0; id < estados.size(); ++id) {
            const auto actual = estados[id];
            const auto patron = forma(actual);
            const auto [id_patron, nuevo_patron] = formas.emplace(patron, int(formas.size()));
            id_forma.push_back(id_patron->second);
            if (nuevo_patron) {
                Vecinos ausentes;
                ausentes.fill(-1);
                giros_forma.push_back(ausentes);
            }
            Vecinos vecinos;
            vecinos.fill(-1);
            for (int m = 0; m < GIROS; ++m) {
                if (!conserva(patron, m)) continue;
                const auto nuevo = mover(actual, m);
                const auto [vecino, insertado] = ids.emplace(nuevo, int(estados.size()));
                vecinos[m] = vecino->second;
                if (insertado) {
                    estados.push_back(nuevo);
                    distancias.push_back(distancias[id] + 1);
                }
            }
            giros.push_back(vecinos);
        }
        for (std::size_t id = 0; id < estados.size(); ++id) {
            for (int m = 0; m < GIROS; ++m) {
                const int vecino = giros[id][m];
                if (vecino >= 0) giros_forma[id_forma[id]][m] = id_forma[vecino];
            }
        }
        if (estados.size() != 37260 || formas.size() != 460)
            throw std::logic_error("La geometría no produjo los bloques esperados.");
    }

    Hexagonos mover(Hexagonos actual, int m) const {
        return {mover_aristas(m, actual.aristas), U32(mover_centros(m, actual.centros))};
    }
};

using TransicionesEsquinas = std::array<std::vector<Menor>, GIROS>;

struct Esquinas {
    std::unordered_map<U64, int> ids;
    TransicionesEsquinas giros;
    std::vector<U64> estados{PIEZAS_RESUELTAS};

    Esquinas() {
        ids.emplace(PIEZAS_RESUELTAS, 0);
        for (std::size_t id = 0; id < estados.size(); ++id) {
            for (int m = 0; m < GIROS; ++m) {
                const auto nuevo = aplicar<4>(estados[id], ESQUINAS[m]);
                const auto [vecino, insertado] = ids.emplace(nuevo, int(estados.size()));
                if (insertado) estados.push_back(nuevo);
                giros[m].push_back(Menor(vecino->second));
            }
        }
        if (estados.size() != ESQ_TOTAL) throw std::logic_error("Órbita de esquinas incompleta.");
    }
};

struct CaminoCorto {
    U32 bits = 0;
    int largo = 0;

    CaminoCorto anteponer(int giro) const {
        return { (bits << 4) | U32(giro), largo + 1 };
    }
    void guardar(Ruta& ruta) const {
        for (int i = 0; i < largo; ++i) ruta.push_back(bits >> (4 * i) & 15);
    }
};

bool canonico(int anterior, int m) {
    return anterior == GIROS || (anterior / 2 != m / 2 &&
        (OPUESTOS[anterior] != m / 2 || m > anterior));
}

// Reduce las aristas y los centros A al subgrafo de hexágonos formados
// por dos mitades de color uniforme.
class PrimeraFase {
    const Bloques& bloques;
    const CoordenadasColor& centros;
    const CoordenadasColor& aristas;
    std::array<Distancias, 4> tablas;
    std::unordered_map<U64, CaminoCorto> regresos;

    Distancias distancias(int par_indice, int simple_indice, bool par_de_centros) const {
        const auto& modelo_par = par_de_centros ? centros : aristas;
        const auto& modelo_simple = par_de_centros ? aristas : centros;
        Distancias resultado(PARES * MASCARAS, 255);
        std::vector<U32> cola;
        for (const auto estado : bloques.estados) {
            const auto c = modelo_par.coordenadas(
                par_de_centros ? estado.centros : U32(forma(estado) >> 24));
            const auto t = modelo_simple.coordenadas(
                par_de_centros ? U32(forma(estado) >> 24) : estado.centros);
            const auto color = modelo_simple.colores_del_par[t[simple_indice / 2]][simple_indice % 2];
            const int id = c[par_indice] * MASCARAS + color;
            if (resultado[id] == 255) {
                resultado[id] = 0;
                cola.push_back(id);
            }
        }
        for (std::size_t i = 0; i < cola.size(); ++i) {
            const int origen = cola[i];
            const int par = origen / MASCARAS;
            const int color = origen % MASCARAS;
            const int d = resultado[origen] + 1;
            for (int m = 0; m < GIROS; ++m) {
                const int vecino = modelo_par.giros_pares[m][par] * MASCARAS +
                                   modelo_simple.giros_simples[m][color];
                if (resultado[vecino] != 255) continue;
                resultado[vecino] = d;
                cola.push_back(vecino);
            }
        }
        return resultado;
    }

    using Par = CoordenadasColor::Par;
    int cota(Par c, Par e) const {
        return std::max({
            tablas[0][c[0] * MASCARAS + aristas.colores_del_par[e[0]][0]],
            tablas[1][c[1] * MASCARAS + aristas.colores_del_par[e[1]][0]],
            tablas[2][e[0] * MASCARAS + centros.colores_del_par[c[0]][1]],
            tablas[3][e[1] * MASCARAS + centros.colores_del_par[c[1]][1]],
        });
    }

    void buscar(Hexagonos actual, Par c, Par e, int alto, int anterior,
                Ruta& camino, std::vector<Ruta>& rutas, std::size_t objetivo,
                const Cancelacion& cancelacion, U32& nodos) const {
        if ((++nodos & 1023) == 0) cancelacion.comprobar();
        if (rutas.size() >= objetivo || cota(c, e) > alto) return;
        if (alto <= RADIO_1) {
            const auto regreso = regresos.find(clave_reduccion(actual));
            if (regreso == regresos.end() || regreso->second.largo > alto) return;
            Ruta completa = camino;
            regreso->second.guardar(completa);
            if (std::find(rutas.begin(), rutas.end(), completa) == rutas.end())
                rutas.push_back(std::move(completa));
            return;
        }
        for (int m = 0; m < GIROS; ++m) {
            if (!canonico(anterior, m)) continue;
            const auto& gira_c = centros.giros_pares[m];
            const auto& gira_e = aristas.giros_pares[m];
            camino.push_back(m);
            buscar(bloques.mover(actual, m), {gira_c[c[0]], gira_c[c[1]]}, {gira_e[e[0]], gira_e[e[1]]},
                   alto - 1, m, camino, rutas, objetivo, cancelacion, nodos);
            camino.pop_back();
            if (rutas.size() >= objetivo) return;
        }
    }

public:
    PrimeraFase(const Bloques& bloques, const CoordenadasColor& centros,
                const CoordenadasColor& aristas)
        : bloques(bloques), centros(centros), aristas(aristas) {
        tablas[0] = distancias(0, 0, true);
        tablas[1] = distancias(1, 2, true);
        tablas[2] = distancias(0, 1, false);
        tablas[3] = distancias(1, 3, false);
        std::vector<Hexagonos> frontera;
        for (const auto meta : bloques.estados) {
            if (regresos.emplace(clave_reduccion(meta), CaminoCorto{}).second)
                frontera.push_back(meta);
        }
        for (int d = 0; d < RADIO_1; ++d) {
            std::vector<Hexagonos> siguiente;
            for (const auto actual : frontera) {
                const auto regreso = regresos.at(clave_reduccion(actual));
                for (int m = 0; m < GIROS; ++m) {
                    const auto vecino = bloques.mover(actual, m);
                    if (regresos.emplace(clave_reduccion(vecino), regreso.anteponer(m ^ 1)).second)
                        siguiente.push_back(vecino);
                }
            }
            frontera = std::move(siguiente);
        }
    }

    std::vector<Ruta> resolver(Hexagonos actual, int margen, std::size_t cantidad,
                               const Cancelacion& cancelacion) const {
        const auto c = centros.coordenadas(actual.centros);
        const auto e = aristas.coordenadas(U32(forma(actual) >> 24));
        Ruta camino;
        std::vector<Ruta> rutas;
        int ultimo = std::numeric_limits<int>::max();
        U32 nodos = 0;
        for (int d = cota(c, e); d <= ultimo; ++d) {
            cancelacion.comprobar();
            buscar(actual, c, e, d, GIROS, camino, rutas, cantidad, cancelacion, nodos);
            if (rutas.size() >= cantidad) break;
            if (!rutas.empty() && ultimo == std::numeric_limits<int>::max()) ultimo = d + margen;
        }
        return rutas;
    }
};

U32 recolorear(U32 estado, const Giro& mapa) {
    std::array<int, 4> renombrar{};
    for (int i = 0; i < PIEZAS; ++i) renombrar[mapa[i] / 3] = i / 3;
    U32 resultado = 0;
    for (int i = 0; i < PIEZAS; ++i)
        resultado |= U32(renombrar[estado >> (2 * mapa[i]) & 3]) << (2 * i);
    return resultado;
}

Giro inversa(Giro mapa) {
    Giro resultado{};
    for (int i = 0; i < PIEZAS; ++i) resultado[mapa[i]] = i;
    return resultado;
}

U64 conjugar(U64 estado, const Giro& mapa) {
    const auto rev = inversa(mapa);
    U64 resultado = 0;
    for (int i = 0; i < PIEZAS; ++i) {
        resultado |= U64(rev[estado >> (4 * mapa[i]) & 15]) << (4 * i);
    }
    return resultado;
}

// Después de alinear los centros B con las esquinas, comparten la misma
// permutación. Solo se necesita resolver las esquinas y los cuatro anillos.
class Final {
    const Esquinas& esquinas;
    std::vector<int> anillos, indice;
    std::array<std::vector<int>, GIROS> giros;
    Distancias distancias;

public:
    Final(const Bloques& bloques, const Esquinas& esquinas)
        : esquinas(esquinas) {
        for (std::size_t i = 0; i < bloques.estados.size(); ++i) {
            if (bloques.id_forma[i] == 0) {
                indice.push_back(int(anillos.size()));
                anillos.push_back(int(i));
            } else {
                indice.push_back(-1);
            }
        }
        if (anillos.size() != 81) throw std::logic_error("Cantidad incorrecta de anillos.");
        for (const auto m : CARAS_A)
            for (const auto id : anillos)
                giros[m].push_back(indice[bloques.giros[id][m]]);
        distancias.resize(anillos.size() * ESQ_TOTAL, 255);
        distancias[0] = 0;
        std::vector<U32> cola{0};
        for (std::size_t i = 0; i < cola.size(); ++i) {
            const U32 actual = cola[i];
            for (const auto m : CARAS_A) {
                const int siguiente = vecino(actual, m);
                if (distancias[siguiente] == 255) {
                    distancias[siguiente] = distancias[actual] + 1;
                    cola.push_back(siguiente);
                }
            }
        }
        if (cola.size() != distancias.size()) throw std::logic_error("Cierre incompleto.");
    }

    U32 vecino(U32 actual, int m) const {
        return U32(giros[m][actual / ESQ_TOTAL]) * ESQ_TOTAL + esquinas.giros[m][actual % ESQ_TOTAL];
    }

    int costo(int bloque, int esquina) const {
        return distancias[indice[bloque] * ESQ_TOTAL + esquina];
    }

    void cerrar(int bloque, int esquina, Ruta& ruta) const {
        U32 actual = indice[bloque] * ESQ_TOTAL + esquina;
        while (actual) {
            for (const auto m : CARAS_A) {
                const U32 siguiente = vecino(actual, m);
                if (distancias[siguiente] + 1 == distancias[actual]) {
                    ruta.push_back(m);
                    actual = siguiente;
                    break;
                }
            }
        }
    }
};

class Alinear {
    static constexpr int TRIPLES = 960;
    static constexpr int CANT_SIM = 12;
    struct Simetria {
        int clase;
        int giro;
    };
    using Triple = std::array<Menor, 3>;
    using Mascara = std::array<Menor, 4>;
    struct Posicion {
        int bloques;
        Menor esquinas;
        Mascara centros;
    };
    const Bloques& bloques;
    const Esquinas& esquinas;
    const CoordenadasColor& centros;
    const Final& final;
    std::vector<Menor> representantes;
    std::vector<Simetria> canonicas;
    std::vector<std::vector<int>> sim_internas;
    std::array<std::vector<Menor>, GIROS> giros_triplet;
    std::array<std::vector<Menor>, CANT_SIM> rota_triplet;
    std::array<std::vector<Menor>, CANT_SIM> rota_mask;
    std::array<std::vector<Menor>, 4> proyeccion_esquinas;
    std::array<std::vector<Menor>, 4> proyeccion_formas;
    std::array<int, 4> sim_de_color{};
    // Dos cotas por byte. El 15 representa distancia de al menos 15.
    std::vector<unsigned char> tabla;

    unsigned distancia(U32 i) const {
        return tabla[i / 2] >> (4 * (i & 1)) & 15;
    }

    void asignar(U32 i, unsigned d) {
        const auto shift = 4 * (i & 1);
        auto& slot = tabla[i / 2];
        slot = (slot & ~(15 << shift)) | (d << shift);
    }

    U32 clave(int clase, int triple, int mascara) const {
        return (clase * TRIPLES + triple) * MASCARAS + mascara;
    }

    U32 normalizar(int clase, Menor triple, Menor mascara) const {
        U32 id = clave(clase, triple, mascara);
        for (const int s : sim_internas[clase]) {
            id = std::min(id, clave(clase, rota_triplet[s][triple], rota_mask[s][mascara]));
        }
        return id;
    }

    U32 clave_abstracta(int forma, Menor triple, Menor mascara) const {
        const auto [clase, s] = canonicas[forma];
        return normalizar(clase, rota_triplet[s][triple], rota_mask[s][mascara]);
    }

    int cota(Posicion actual, int limite) const {
        const auto forma = bloques.id_forma[actual.bloques];
        int mayor = 0;
        for (int k = 0; k < 4 && mayor <= limite; ++k) {
            mayor = std::max(mayor, int(distancia(clave_abstracta(
                proyeccion_formas[k][forma], proyeccion_esquinas[k][actual.esquinas],
                rota_mask[sim_de_color[k]][actual.centros[k]]))));
        }
        return mayor;
    }

    // Las cuatro proyecciones enlazan los centros B con las posiciones
    // de las tres esquinas correspondientes. Con distancia cero, un giro
    // de clase A conserva esa correspondencia en las dos órbitas.
    int buscar(Posicion actual, int alto, int anterior, Ruta& camino,
               Ruta& mejor, int limite_total, U64& nodos, bool parar_primero,
               const Cancelacion& cancelacion) const {
        if ((nodos & 1023) == 0) cancelacion.comprobar();
        if (!nodos) return limite_total;
        --nodos;
        const int d = cota(actual, alto);
        if (d > alto) return limite_total;
        if (d == 0) {
            if (bloques.id_forma[actual.bloques] != 0) throw std::logic_error("Forma incompleta.");
            const int costo = int(camino.size()) + final.costo(actual.bloques, actual.esquinas);
            if (costo < limite_total) {
                mejor = camino;
                final.cerrar(actual.bloques, actual.esquinas, mejor);
                limite_total = costo;
                if (parar_primero) return limite_total;
            }
        }
        if (!alto) return limite_total;
        const auto& fila = bloques.giros[actual.bloques];
        for (int m = 0; m < GIROS; ++m) {
            if (fila[m] < 0 || (anterior < GIROS && anterior / 2 == m / 2)) continue;
            const auto& aplica = centros.giros_simples[m];
            const auto c = actual.centros;
            const auto anterior_limite = limite_total;
            camino.push_back(m);
            limite_total = buscar(
                {fila[m], esquinas.giros[m][actual.esquinas],
                 {aplica[c[0]], aplica[c[1]], aplica[c[2]], aplica[c[3]]}},
                alto - 1, m, camino, mejor, limite_total, nodos, parar_primero, cancelacion);
            camino.pop_back();
            if (!nodos || (parar_primero && limite_total < anterior_limite)) break;
        }
        return limite_total;
    }

public:
    Alinear(const Bloques& bloques, const Esquinas& esquinas,
            const CoordenadasColor& centros, const Final& final)
        : bloques(bloques), esquinas(esquinas), centros(centros), final(final) {
        const auto de_esquina = inversa(ESQUINA_DE_CENTRO);
        const auto codificar = [](Triple p) { return p[0] * 144 + p[1] * 12 + p[2]; };
        std::vector<Triple> ternas;
        std::array<int, 1728> ids_ternas{};
        ids_ternas.fill(-1);
        for (Menor a = 0; a < 12; ++a)
            for (Menor b = 0; b < 12; ++b)
                for (Menor c = 0; c < 12; ++c)
                    if (a / 2 != b / 2 && a / 2 != c / 2 && b / 2 != c / 2) {
                        const Triple t{a,b,c};
                        ids_ternas[codificar(t)] = int(ternas.size());
                        ternas.push_back(t);
                    }
        for (int m = 0; m < GIROS; ++m) {
            const auto rev = inversa(ESQUINAS[m]);
            for (const auto [a,b,c] : ternas)
                giros_triplet[m].push_back(ids_ternas[codificar({rev[a],rev[b],rev[c]})]);
        }

        for (int s = 0; s < CANT_SIM; ++s) {
            sim_de_color[SIM_B[s][0] / 3] = s;
            const auto rev = inversa(SIM_C[s]);
            const Triple rel{ESQUINA_DE_CENTRO[0], ESQUINA_DE_CENTRO[1], ESQUINA_DE_CENTRO[2]};
            Triple ordenar{};
            if (SIM_B[s][0] / 3 == 0) {
                for (int i = 0; i < 3; ++i) {
                    const auto fuente = SIM_C[s][rel[i]];
                    ordenar[i] = std::find(rel.begin(), rel.end(), fuente) - rel.begin();
                }
                if (std::find(ordenar.begin(), ordenar.end(), 3) == ordenar.end()) {
                    for (const auto& t : ternas) {
                        rota_triplet[s].push_back(ids_ternas[codificar(
                            {rev[t[ordenar[0]]], rev[t[ordenar[1]]], rev[t[ordenar[2]]]})]);
                    }
                } else {
                    // Si la simetría intercambia los dos representantes de
                    // cada esquina, se intercambian también sus posiciones.
                    for (int i = 0; i < 3; ++i) {
                        const auto fuente = SIM_C[s][rel[i]] ^ 1;
                        ordenar[i] = std::find(rel.begin(), rel.end(), fuente) - rel.begin();
                    }
                    if (std::find(ordenar.begin(), ordenar.end(), 3) != ordenar.end())
                        throw std::logic_error("La simetría no conserva la proyección de esquinas.");
                    for (const auto& t : ternas) {
                        rota_triplet[s].push_back(ids_ternas[codificar(
                            {Menor(rev[t[ordenar[0]] ^ 1]), Menor(rev[t[ordenar[1]] ^ 1]),
                             Menor(rev[t[ordenar[2]] ^ 1])})]);
                    }
                }
            }
            for (int m = 0; m < MASCARAS; ++m) {
                rota_mask[s].push_back(centros.indice_mascara(aplicar<1>(centros.mascara(m), SIM_B[s])));
            }
        }

        std::vector<U64> formas(bloques.giros_forma.size());
        std::unordered_map<U64, int> forma_id;
        for (std::size_t i = 0; i < bloques.estados.size(); ++i) {
            const auto p = forma(bloques.estados[i]);
            const int id = bloques.id_forma[i];
            formas[id] = p;
            forma_id[p] = id;
        }
        const auto girar_forma = [&](int s, U64 patron) {
            const U64 a = recolorear(U32(patron & MASCARA_COLOR), SIM_A[s]);
            const U64 e = recolorear(U32(patron >> 24), SIM_E[s]);
            return forma_id.at(a | e << 24);
        };
        for (int k = 0; k < 4; ++k) {
            const auto s = sim_de_color[k];
            for (const U64 patron : formas)
                proyeccion_formas[k].push_back(girar_forma(s, patron));
            for (const auto esquina : esquinas.estados) {
                const U64 nueva = conjugar(esquina, SIM_C[s]);
                Giro huecos{};
                for (int i = 0; i < 12; ++i) huecos[nueva >> (4 * i) & 15] = i;
                proyeccion_esquinas[k].push_back(ids_ternas[codificar(
                    {huecos[ESQUINA_DE_CENTRO[0]], huecos[ESQUINA_DE_CENTRO[1]], huecos[ESQUINA_DE_CENTRO[2]]})]);
            }
        }

        std::unordered_map<int, int> clases;
        for (std::size_t i = 0; i < formas.size(); ++i) {
            int minimo = int(formas.size()), sim = 0;
            for (int s = 0; s < CANT_SIM; ++s) {
                if (SIM_B[s][0] / 3 != 0) continue;
                const int encuentro = girar_forma(s, formas[i]);
                if (encuentro < minimo) {
                    minimo = encuentro;
                    sim = s;
                }
            }
            const auto [id, nuevo] = clases.emplace(minimo, int(clases.size()));
            if (nuevo) {
                representantes.push_back(minimo);
                std::vector<int> estabilizadores;
                for (int s = 0; s < CANT_SIM; ++s) {
                    if (SIM_B[s][0] / 3 == 0 && girar_forma(s, formas[minimo]) == minimo)
                        estabilizadores.push_back(s);
                }
                sim_internas.push_back(std::move(estabilizadores));
            }
            canonicas.push_back({id->second, sim});
        }

        const U32 total = U32(representantes.size()) * TRIPLES * MASCARAS;
        tabla.resize((total + 1) / 2, 255);
        // Dos mapas de bits mantienen acotada la memoria de las fronteras
        // al preparar esta tabla en el teléfono.
        std::vector<U64> frente((total + 63) / 64), siguiente(frente.size());
        for (std::size_t i = 0; i < ternas.size(); ++i) {
            const auto [a,b,c] = ternas[i];
            const int mascara = (1 << de_esquina[a]) | (1 << de_esquina[b]) | (1 << de_esquina[c]);
            const auto id = clave_abstracta(0, i, centros.indice_mascara(mascara));
            asignar(id, 0);
            frente[id / 64] |= 1ULL << (id % 64);
        }
        for (unsigned profundidad = 1; profundidad < 15; ++profundidad) {
            bool encontro = false;
            for (std::size_t grupo = 0; grupo < frente.size(); ++grupo) {
                U64 pendientes = frente[grupo];
                while (pendientes) {
                    const U32 origen = U32(64 * grupo + std::countr_zero(pendientes));
                    pendientes &= pendientes - 1;
                    const auto triple = (origen / MASCARAS) % TRIPLES;
                    const auto mascara = origen % MASCARAS;
                    const auto forma = representantes[origen / (MASCARAS * TRIPLES)];
                    const auto& fila = bloques.giros_forma[forma];
                    for (int m = 0; m < GIROS; ++m) {
                        if (fila[m] < 0) continue;
                        const auto id = clave_abstracta(fila[m], giros_triplet[m][triple],
                                                        centros.giros_simples[m][mascara]);
                        if (distancia(id) != 15) continue;
                        asignar(id, profundidad);
                        siguiente[id / 64] |= 1ULL << (id % 64);
                        encontro = true;
                    }
                }
            }
            if (!encontro) break;
            frente.swap(siguiente);
            std::fill(siguiente.begin(), siguiente.end(), 0);
        }
    }

    bool resolver(Estado actual, int maximo, Ruta& ruta, U64 presupuesto,
                  const Cancelacion& cancelacion) const {
        const auto colores = mascaras(actual.centros_b);
        Posicion inicio{bloques.ids.at({actual.aristas, actual.centros_a}),
                        Menor(esquinas.ids.at(actual.esquinas)), {}};
        for (int k = 0; k < 4; ++k) inicio.centros[k] = centros.indice_mascara(colores[k]);

        Ruta prefijo;
        int mejor = maximo + 1;
        const auto d = cota(inicio, 15);
        for (int pasos = d; pasos < mejor && presupuesto; ++pasos) {
            cancelacion.comprobar();
            mejor = buscar(inicio, pasos, GIROS, prefijo, ruta, mejor, presupuesto, true, cancelacion);
            if (mejor <= maximo) {
                buscar(inicio, std::min(pasos + 1, mejor - 1), GIROS, prefijo, ruta, mejor,
                       presupuesto, false, cancelacion);
                return true;
            }
        }
        return false;
    }
};
class GeneradorFto {
    Permutaciones<4> giros_aristas{ARISTAS};
    Permutaciones<2> giros_a{CENTROS_A}, giros_b{CENTROS_B};
    Bloques bloques{giros_aristas, giros_a};
    CoordenadasColor aristas{ARISTAS}, a{CENTROS_A}, b{CENTROS_B};
    Esquinas esquinas;
    PrimeraFase fase1{bloques, a, aristas};
    Final final{bloques, esquinas};
    Alinear fase2{bloques, esquinas, b, final};

    Estado mover(Estado estado, int m) const {
        return {aplicar<4>(estado.esquinas, ESQUINAS[m]), giros_aristas(m, estado.aristas),
                U32(giros_a(m, estado.centros_a)), U32(giros_b(m, estado.centros_b))};
    }

public:
    Ruta resolver(Estado actual, const Cancelacion& cancelacion) const {
        const Hexagonos inicio{actual.aristas, actual.centros_a};
        std::optional<Ruta> mejor;

        const auto probar = [&](const std::vector<Ruta>& candidatos, U64 nodos, int suficiente) {
            for (const auto& camino : candidatos) {
                if (mejor && int(mejor->size()) <= suficiente) return;
                auto intermedio = actual;
                for (const int giro : camino) intermedio = mover(intermedio, giro);
                Ruta segunda;
                const int alto = mejor ? int(mejor->size()) - int(camino.size()) - 1 : 30;
                if (fase2.resolver(intermedio, alto, segunda, nodos, cancelacion)) {
                    mejor = camino;
                    mejor->insert(mejor->end(), segunda.begin(), segunda.end());
                }
            }
        };

        const auto candidatos = fase1.resolver(inicio, 0, 3, cancelacion);
        probar(candidatos, 1000000, 25);
        if (!mejor || mejor->size() > 31) probar(fase1.resolver(inicio, 1, 12, cancelacion), 1000000, 30);
        if (!mejor) {
            // Amplía la búsqueda de este mismo estado cuando agota el
            // presupuesto normal. El muestreo queda independiente del costo.
            probar(fase1.resolver(inicio, 2, 40, cancelacion), 4000000, 30);
        }
        if (!mejor) {
            auto intermedio = actual;
            const auto& camino = candidatos.front();
            for (const int giro : camino) intermedio = mover(intermedio, giro);
            Ruta segunda;
            if (!fase2.resolver(intermedio, 36, segunda, std::numeric_limits<U64>::max(), cancelacion))
                throw std::runtime_error("No se encontró una ruta completa.");
            mejor = camino;
            mejor->insert(mejor->end(), segunda.begin(), segunda.end());
        }

        auto final = actual;
        for (int giro : *mejor) final = mover(final, giro);
        if (final.esquinas != PIEZAS_RESUELTAS || final.aristas != PIEZAS_RESUELTAS ||
            final.centros_a != COLORES_RESUELTOS || final.centros_b != COLORES_RESUELTOS)
            throw std::logic_error("La solución no llega al FTO resuelto.");
        return std::move(*mejor);
    }

};

using Azar = std::mt19937_64;

template <int bits, typename Piezas>
U64 empaquetar(const Piezas& piezas) {
    U64 resultado = 0;
    for (std::size_t i = 0; i < piezas.size(); ++i) {
        resultado |= U64(piezas[i]) << (bits * i);
    }
    return resultado;
}

template <std::size_t N>
std::array<int, N> permutacionPar(Azar& azar) {
    std::array<int, N> piezas;
    for (std::size_t i = 0; i < N; ++i) piezas[i] = int(i);
    std::shuffle(piezas.begin(), piezas.end(), azar);
    bool impar = false;
    for (std::size_t i = 0; i < N; ++i)
        for (std::size_t j = i + 1; j < N; ++j)
            impar ^= piezas[i] > piezas[j];
    if (impar) std::swap(piezas[0], piezas[1]);
    return piezas;
}

Estado muestrear(Azar& azar) {
    const auto permutacion = permutacionPar<6>(azar);
    std::uniform_int_distribution<int> bit(0, 1);
    std::array<int, 6> orientacion{};
    for (int i = 0; i < 5; ++i) {
        orientacion[i] = bit(azar);
        orientacion[5] ^= orientacion[i];
    }
    Giro esquinas{};
    for (int i = 0; i < 6; ++i) {
        for (int j = 0; j < 2; ++j) {
            esquinas[2 * permutacion[i] + (orientacion[i] ^ j)] = 2 * i + j;
        }
    }
    std::array<int, 12> a{0,0,0,1,1,1,2,2,2,3,3,3}, b = a;
    std::shuffle(a.begin(), a.end(), azar);
    std::shuffle(b.begin(), b.end(), azar);
    return {empaquetar<4>(esquinas), empaquetar<4>(permutacionPar<12>(azar)),
            U32(empaquetar<2>(a)), U32(empaquetar<2>(b))};
}

bool trivial(const Estado& estado) {
    // Se excluyen el estado resuelto y los de un giro en cada
    // orientación que conserva las dos familias de centros.
    static const auto faciles = [] {
        std::vector<Estado> estados;
        for (std::size_t i = 0; i < SIM_C.size(); ++i) {
            Estado rotado{empaquetar<4>(SIM_C[i]), empaquetar<4>(SIM_E[i]),
                          U32(aplicar<2>(COLORES_RESUELTOS, SIM_A[i])),
                          U32(aplicar<2>(COLORES_RESUELTOS, SIM_B[i]))};
            estados.push_back(rotado);
            for (int m = 0; m < GIROS; ++m) {
                estados.push_back({aplicar<4>(rotado.esquinas, ESQUINAS[m]),
                                   aplicar<4>(rotado.aristas, ARISTAS[m]),
                                   U32(aplicar<2>(rotado.centros_a, CENTROS_A[m])),
                                   U32(aplicar<2>(rotado.centros_b, CENTROS_B[m]))});
            }
        }
        return estados;
    }();
    return std::any_of(faciles.begin(), faciles.end(), [&](const Estado& facil) {
        return estado.esquinas == facil.esquinas && estado.aristas == facil.aristas &&
               estado.centros_a == facil.centros_a && estado.centros_b == facil.centros_b;
    });
}

using Patron = std::array<std::uint8_t, 72>;

Patron aplicar(const Patron& estado, const Patron& mapa) {
    Patron destino;
    for (std::size_t i = 0; i < mapa.size(); ++i) destino[i] = estado[mapa[i]];
    return destino;
}

struct HashPatron {
    std::size_t operator()(const Patron& patron) const {
        U64 hash = 0;
        for (std::size_t i = 0; i < patron.size(); i += sizeof(U64)) {
            U64 parte;
            std::memcpy(&parte, patron.data() + i, sizeof(parte));
            hash = std::rotl(hash, 9) ^ parte;
        }
        return std::size_t(hash ^ (hash >> 29));
    }
};

struct MapaCorto {
    Patron mapa;
    Ruta pasos;
};

const auto& mapasCortos() {
    static const auto tabla = [] {
        Patron identidad;
        for (std::size_t i = 0; i < identidad.size(); ++i) identidad[i] = i;
        std::vector<MapaCorto> rutas{{identidad, {}}};
        std::unordered_map<Patron, bool, HashPatron> vistas{{identidad, true}};
        for (std::size_t i = 0; i < rutas.size() && rutas[i].pasos.size() < 3; ++i) {
            for (int m = 0; m < GIROS; ++m) {
                auto mapa = aplicar(rutas[i].mapa, PEGATINAS_FTO[m]);
                if (!vistas.emplace(mapa, true).second) continue;
                auto ruta = rutas[i].pasos;
                ruta.push_back(m);
                rutas.push_back({mapa, std::move(ruta)});
            }
        }
        return rutas;
    }();
    return tabla;
}

Ruta invertir(Ruta ruta) {
    std::reverse(ruta.begin(), ruta.end());
    for (auto& m : ruta) m ^= 1;
    return ruta;
}

struct Atajo {
    std::size_t inicio, fin;
    Ruta pasos;
};

std::optional<Atajo> buscarAtajo(const Ruta& giros, const Cancelacion& cancelacion) {
    Patron resuelto;
    for (std::size_t i = 0; i < resuelto.size(); ++i) resuelto[i] = i / 9;
    std::vector<Patron> prefijos{resuelto};
    std::unordered_map<Patron, std::size_t, HashPatron> vistos{{resuelto, 0}};
    for (std::size_t i = 0; i < giros.size(); ++i) {
        const auto vecino = aplicar(prefijos.back(), PEGATINAS_FTO[giros[i]]);
        const auto [entrada, nuevo] = vistos.emplace(vecino, i + 1);
        if (!nuevo) return Atajo{entrada->second, i + 1, {}};
        prefijos.push_back(vecino);
    }

    const auto& cortos = mapasCortos();
    std::unordered_map<Patron, const Ruta*, HashPatron> destinos;
    destinos.reserve(cortos.size());
    for (std::size_t inicio = 0; inicio + 2 <= giros.size(); ++inicio) {
        cancelacion.comprobar();
        destinos.clear();
        for (const auto& [mapa, ruta] : cortos)
            destinos.emplace(aplicar(prefijos[inicio], mapa), &ruta);
        for (std::size_t fin = inicio + 2; fin <= std::min(inicio + 6, giros.size()); ++fin) {
            const auto largo = fin - inicio;
            const auto destino = destinos.find(prefijos[fin]);
            if (destino != destinos.end() && destino->second->size() < largo)
                return Atajo{inicio, fin, *destino->second};
            if (largo < 5) continue;
            for (const auto& [mapa, ruta] : cortos) {
                if (ruta.size() > 2) break;
                if (ruta.empty()) continue;
                const auto previo = destinos.find(aplicar(prefijos[fin], mapa));
                if (previo == destinos.end() || previo->second->size() + ruta.size() >= largo)
                    continue;
                Ruta reemplazo = *previo->second;
                const Ruta resto = invertir(ruta);
                reemplazo.insert(reemplazo.end(), resto.begin(), resto.end());
                return Atajo{inicio, fin, std::move(reemplazo)};
            }
        }
    }
    return std::nullopt;
}

Ruta acortar(Ruta giros, const Cancelacion& cancelacion) {
    while (const auto atajo = buscarAtajo(giros, cancelacion)) {
        const auto inicio = giros.erase(giros.begin() + atajo->inicio, giros.begin() + atajo->fin);
        giros.insert(inicio, atajo->pasos.begin(), atajo->pasos.end());
    }
    return giros;
}

constexpr std::array<std::string_view, GIROS> NOTACION{
    "U", "U'", "D", "D'", "F", "F'", "B", "B'",
    "R", "R'", "BL", "BL'", "L", "L'", "BR", "BR'"
};

}  // namespace

extern "C" int cuvo_fto_generar(const uint64_t *entropia, bool (*cancelado)(void *),
                                void *contexto, char *salida, size_t capacidad) {
    if (!entropia || !salida || capacidad == 0) return 0;
    salida[0] = '\0';
    try {
        const Cancelacion cancelacion{cancelado, contexto};
        cancelacion.comprobar();
        std::array<U32, 8> semilla;
        for (std::size_t i = 0; i < 4; ++i) {
            semilla[2 * i] = U32(entropia[i]);
            semilla[2 * i + 1] = U32(entropia[i] >> 32);
        }
        std::seed_seq secuencia(semilla.begin(), semilla.end());
        Azar azar(secuencia);
        Estado objetivo;
        do {
            cancelacion.comprobar();
            objetivo = muestrear(azar);
        } while (trivial(objetivo));
        static const GeneradorFto generador;
        cancelacion.comprobar();
        const Ruta giros = acortar(invertir(generador.resolver(objetivo, cancelacion)), cancelacion);
        if (giros.empty()) return 0;
        std::size_t longitud = 0;
        for (int giro : giros) longitud += NOTACION[giro].size() + 1;
        if (longitud > capacidad) return 0;
        std::size_t i = 0;
        for (int giro : giros) {
            if (i > 0) salida[i++] = ' ';
            const auto texto = NOTACION[giro];
            std::copy(texto.begin(), texto.end(), salida + i);
            i += texto.size();
        }
        salida[i] = '\0';
        return 1;
    } catch (const Cancelada&) {
        return -1;
    } catch (...) {
        return 0;
    }
}
