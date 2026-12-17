#include "SquareOneCore.h"

#include <algorithm>
#include <array>
#include <atomic>
#include <cstring>
#include <numeric>
#include <random>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <vector>

namespace {

constexpr int cantidadFormas = 7356;
constexpr int cantidadPermutaciones = 80640; // 8! por los dos estados del ecuador.
constexpr uint8_t barra = 144;
constexpr int radioLocal = 3;
constexpr uint64_t mediaCapa = (uint64_t{1} << 24) - 1;
constexpr uint64_t capa = (uint64_t{1} << 48) - 1;
constexpr uint64_t ecuador = uint64_t{1} << 48;
using Camino = std::vector<uint8_t>;

struct Estado {
    uint64_t cima;
    uint64_t fondo; // El bit 48 guarda el ecuador.

    bool operator==(const Estado &) const = default;
};

struct HashEstado {
    size_t operator()(const Estado &estado) const {
        uint64_t clave = estado.cima * 0x9e3779b97f4a7c15ULL ^ estado.fondo;
        clave ^= clave >> 30;
        clave *= 0xbf58476d1ce4e5b9ULL;
        return static_cast<size_t>(clave ^ (clave >> 27));
    }
};

uint8_t par(int cima, int fondo) {
    return static_cast<uint8_t>(12 * cima + fondo);
}

int sector(uint64_t piso, int i) {
    return static_cast<int>((piso >> (4 * i)) & 15);
}

uint64_t rotar(uint64_t piso, int pasos) {
    const int bits = 4 * pasos;
    return ((piso << bits) | (piso >> (48 - bits))) & capa;
}

Estado aplicar(Estado estado, uint8_t paso) {
    if (paso == barra) {
        return {(estado.cima & mediaCapa) | ((estado.fondo & mediaCapa) << 24),
                ((estado.cima >> 24) | (estado.fondo & ~mediaCapa)) ^ ecuador};
    }
    return {rotar(estado.cima, paso / 12),
            rotar(estado.fondo & capa, paso % 12) | (estado.fondo & ecuador)};
}

uint8_t inverso(uint8_t paso) {
    return paso == barra ? barra : par((12 - paso / 12) % 12, (12 - paso % 12) % 12);
}

bool cortable(Estado estado) {
    for (auto piso : {estado.cima, estado.fondo}) {
        if (sector(piso, 0) == sector(piso, 11) || sector(piso, 5) == sector(piso, 6))
            return false;
    }
    return true;
}

Estado resuelto() {
    Estado estado{0, 0};
    for (int i = 0; i < 12; ++i) {
        estado.cima |= uint64_t(2 * (i / 3) + (i % 3 == 2)) << (4 * i);
        estado.fondo |= uint64_t(8 + 2 * (i / 3) + (i % 3 != 0)) << (4 * i);
    }
    return estado;
}

void agregar(Camino &camino, uint8_t paso) {
    if (paso == 0) return;
    if (!camino.empty() && (camino.back() == barra) == (paso == barra)) {
        const uint8_t anterior = camino.back();
        camino.pop_back();
        if (paso == barra) return;
        paso = par((anterior / 12 + paso / 12) % 12, (anterior % 12 + paso % 12) % 12);
    }
    if (paso != 0) camino.push_back(paso);
}

struct Giro {
    uint8_t paso;
    uint16_t destino;
};

struct Forma {
    uint16_t cima;
    uint16_t fondo;
    uint8_t paridad;
    uint8_t distancia;
    uint16_t corte;
    std::vector<Giro> giros;
};

struct Lector {
    const uint8_t *actual;
    const uint8_t *fin;

    uint32_t leer(unsigned n) {
        if (fin - actual < n) throw std::runtime_error("Tablas de Square-1 truncadas");
        uint32_t resultado = 0;
        for (unsigned i = 0; i < n; ++i) resultado |= uint32_t(*actual++) << (8 * i);
        return resultado;
    }
};

struct Permutaciones {
    // Filas para cuatro potencias de U, cuatro de D y dos cortes.
    std::array<std::vector<uint32_t>, 4> cima, fondo;
    std::array<std::vector<uint32_t>, 2> cortes;
    std::vector<uint8_t> poda;

    explicit Permutaciones(Lector &lector) {
        for (auto *tabla : {&cima[1], &fondo[1], &cortes[0], &cortes[1]}) {
            tabla->resize(cantidadPermutaciones);
            for (auto &valor : *tabla) {
                valor = lector.leer(4);
                if (valor >= cantidadPermutaciones) throw std::runtime_error("Permutación inválida");
            }
        }
        poda.resize(cantidadPermutaciones);
        for (auto &valor : poda) valor = static_cast<uint8_t>(lector.leer(1));
        for (auto *eje : {&cima, &fondo}) {
            for (int giro = 0; giro < 4; giro++) (*eje)[giro].resize(cantidadPermutaciones);
            for (uint32_t i = 0; i < cantidadPermutaciones; i++) {
                (*eje)[0][i] = i;
                (*eje)[2][i] = (*eje)[1][(*eje)[1][i]];
                (*eje)[3][i] = (*eje)[1][(*eje)[2][i]];
            }
        }
    }

    uint32_t girar(uint32_t estado, int giro) const {
        return fondo[giro % 4][cima[giro / 4][estado]];
    }
};

struct Ruta {
    uint64_t pasos;
    int longitud;
};

using Radio = std::unordered_map<Estado, Ruta, HashEstado>;

struct Rotaciones {
    std::array<int, 12> pasos;
    int cantidad = 0;
};

using RotacionesPorForma = std::array<Rotaciones, 4096>;

RotacionesPorForma prepararRotaciones() {
    RotacionesPorForma resultado{};
    for (unsigned mascara = 0; mascara < resultado.size(); ++mascara) {
        auto &lista = resultado[mascara];
        for (int paso = 0; paso < 12; ++paso) {
            unsigned rotada = (mascara << paso) | (mascara >> (12 - paso));
            if ((rotada & 65) == 0) lista.pasos[lista.cantidad++] = paso;
        }
    }
    return resultado;
}

const auto rotaciones = prepararRotaciones();

int mascara(uint64_t piso) {
    int bits = 0;
    for (int i = 0; i < 12; ++i)
        bits |= int(sector(piso, i) == sector(piso, (i + 11) % 12)) << i;
    return bits;
}

template<class Visitar>
void vecinos(Estado estado, int ultimo, Visitar visitar) {
    if (ultimo != barra && !visitar(aplicar(estado, barra), barra)) return;
    if (ultimo == barra || ultimo < 0) {
        const auto &cima = rotaciones[mascara(estado.cima)];
        const auto &fondo = rotaciones[mascara(estado.fondo)];
        std::array<uint64_t, 12> fondos;
        for (int j = 0; j < fondo.cantidad; ++j)
            fondos[j] = rotar(estado.fondo & capa, fondo.pasos[j]) | (estado.fondo & ecuador);
        for (int i = 0; i < cima.cantidad; ++i) {
            const auto arriba = rotar(estado.cima, cima.pasos[i]);
            for (int j = 0; j < fondo.cantidad; ++j) {
                const auto paso = par(cima.pasos[i], fondo.pasos[j]);
                if (paso && !visitar(Estado{arriba, fondos[j]}, paso)) return;
            }
        }
    }
}

Radio radio(Estado inicio, int distancia) {
    Radio rutas{{inicio, {0, 0}}};
    std::vector<Estado> frontera{inicio};
    for (int nivel = 0; nivel < distancia; ++nivel) {
        std::vector<Estado> siguiente;
        for (auto estado : frontera) {
            const auto ruta = rutas.at(estado);
            const int ultimo = nivel ? static_cast<uint8_t>(ruta.pasos >> (8 * (nivel - 1))) : -1;
            vecinos(estado, ultimo, [&](Estado otro, uint8_t paso) {
                if (rutas.try_emplace(otro, Ruta{ruta.pasos | (uint64_t(paso) << (8 * nivel)),
                                                nivel + 1}).second)
                    siguiente.push_back(otro);
                return true;
            });
        }
        frontera = std::move(siguiente);
    }
    return rutas;
}

struct Modelo {
    std::vector<Forma> formas;
    Permutaciones esquinas;
    Permutaciones aristas;
    Radio cercanos;

    explicit Modelo(Lector lector)
        : formas(leerFormas(lector)),
          esquinas(lector), aristas(lector), cercanos(radio(resuelto(), 5)) {
        if (lector.actual != lector.fin) throw std::runtime_error("Tamaño de tablas inválido");
    }

    static std::vector<Forma> leerFormas(Lector &lector) {
        std::vector<Forma> formas;
        formas.reserve(cantidadFormas);
        for (int i = 0; i < cantidadFormas; ++i) {
            Forma forma{static_cast<uint16_t>(lector.leer(2)), static_cast<uint16_t>(lector.leer(2)),
                        static_cast<uint8_t>(lector.leer(1)), static_cast<uint8_t>(lector.leer(1)),
                        static_cast<uint16_t>(lector.leer(2)), {}};
            if (forma.cima >= 4096 || forma.fondo >= 4096 || forma.paridad > 1 ||
                forma.corte >= cantidadFormas || forma.distancia > 40)
                throw std::runtime_error("Forma inválida");
            const auto n = lector.leer(1);
            if (n == 0 || n > 144) throw std::runtime_error("Cantidad de giros inválida");
            for (unsigned j = 0; j < n; ++j) {
                auto paso = lector.leer(1);
                auto destino = lector.leer(2);
                if (paso >= barra || destino >= cantidadFormas)
                    throw std::runtime_error("Giro inválido");
                forma.giros.push_back({static_cast<uint8_t>(paso), static_cast<uint16_t>(destino)});
            }
            formas.push_back(std::move(forma));
        }
        return formas;
    }
};

using Azar = std::mt19937_64;

Estado muestrear(const Forma &forma, Azar &azar) {
    std::array<int, 8> esquinas{0, 2, 4, 6, 9, 11, 13, 15};
    std::array<int, 8> aristas{1, 3, 5, 7, 8, 10, 12, 14};
    std::shuffle(esquinas.begin(), esquinas.end(), azar);
    std::shuffle(aristas.begin(), aristas.end(), azar);

    auto asignar = [&](int &paridad) {
        Estado resultado{};
        std::array<int, 16> piezas{};
        int e = 0, a = 0, cantidad = 0;
        for (auto [piso, formaPiso] : {std::pair{&resultado.cima, forma.cima},
                                      std::pair{&resultado.fondo, forma.fondo}}) {
            for (int i = 0; i < 12; ++i) {
                if ((formaPiso >> i) & 1) continue;
                const bool esEsquina = (formaPiso >> (i + 1)) & 1;
                const int pieza = esEsquina ? esquinas.at(e++) : aristas.at(a++);
                *piso |= uint64_t(pieza) << (4 * i);
                if (esEsquina) *piso |= uint64_t(pieza) << (4 * (i + 1));
                for (int j = 0; j < cantidad; ++j) paridad ^= int(piezas[j] > pieza);
                piezas.at(cantidad++) = pieza;
            }
        }
        return resultado;
    };

    int paridad = 0;
    auto estado = asignar(paridad);
    if (paridad != forma.paridad) {
        std::swap(esquinas[0], esquinas[1]);
        estado = asignar(paridad);
    }
    if (std::uniform_int_distribution<int>(0, 1)(azar)) estado.fondo |= ecuador;
    return estado;
}

bool demasiadoFacil(const Radio &cercanos, Estado estado, int restantes, int previo = -1) {
    if (cercanos.contains(estado)) return true;
    if (restantes == 0) return false;
    bool conecta = false;
    vecinos(estado, previo, [&](Estado siguiente, uint8_t paso) {
        conecta = demasiadoFacil(cercanos, siguiente, restantes - 1, paso);
        return !conecta;
    });
    return conecta;
}

uint32_t rango(const std::array<int, 8> &piezas) {
    uint32_t resultado = 0;
    for (unsigned i = 0; i < piezas.size(); ++i) {
        uint32_t menores = 0;
        for (unsigned j = i + 1; j < piezas.size(); ++j) menores += piezas[j] < piezas[i];
        resultado = resultado * (8 - i) + menores;
    }
    return resultado;
}

struct Cancelacion {
    bool (*consultar)(void *);
    void *contexto;
    unsigned visitas = 0;
    bool cancelado = false;

    bool comprobar() {
        if (consultar && consultar(contexto)) cancelado = true;
        return cancelado;
    }

    bool alVisitar() {
        return (++visitas % 1024 == 0) && comprobar();
    }
};

// La búsqueda conserva las dos fases, límites y podas del solucionador Python.
class Busqueda {
public:
    Busqueda(const Modelo &modelo, Azar &azar, Cancelacion &cancelacion)
        : modelo(modelo), azar(azar), cancelacion(cancelacion) {}

    Camino resolver(Estado estado, int forma) {
        const int minimo = modelo.formas[forma].distancia;
        for (int limite = std::max(1, minimo); limite < 40; ++limite) {
            if (cancelacion.comprobar()) return {};
            int presupuesto = limite <= 16 ? 300 : -1;
            for (int profundidad = minimo; profundidad <= limite; ++profundidad) {
                if (buscarForma(estado, forma, profundidad, true, limite - profundidad,
                                limite <= 16, presupuesto)) return camino;
                if (presupuesto == -2 || cancelacion.cancelado) break;
            }
        }
        return {};
    }

private:
    const Modelo &modelo;
    Azar &azar;
    Cancelacion &cancelacion;
    Camino camino;
    std::vector<int> segundaFase;
    std::array<int, 32> ordenCuadrado;

    static bool visitar(int &presupuesto) {
        if (presupuesto == -1) return true;
        if (presupuesto > 0) {
            --presupuesto;
            return true;
        }
        presupuesto = -2;
        return false;
    }

    bool buscarForma(Estado estado, int indice, int restantes, bool primero,
                     int restantesCuadrado, bool acotado, int &presupuesto) {
        const auto &forma = modelo.formas[indice];
        if (restantes == 0) return forma.distancia == 0 &&
            resolverCuadrado(estado, forma, restantesCuadrado, acotado ? 150 : -1);
        if ((forma.distancia == 0 && !primero) || !visitar(presupuesto) ||
            cancelacion.alVisitar()) return false;
        std::array<int, 144> orden;
        const auto fin = orden.begin() + forma.giros.size();
        std::iota(orden.begin(), fin, 0);
        std::shuffle(orden.begin(), fin, azar);
        for (auto i = orden.begin(); i != fin; ++i) {
            const auto giro = forma.giros[*i];
            if (giro.paso == 0 && !primero) continue;
            const auto siguiente = modelo.formas[giro.destino].corte;
            if (modelo.formas[siguiente].distancia >= restantes) continue;
            camino.push_back(giro.paso);
            camino.push_back(barra);
            if (buscarForma(aplicar(aplicar(estado, giro.paso), barra), siguiente, restantes - 1,
                            false, restantesCuadrado, acotado, presupuesto)) return true;
            camino.pop_back();
            camino.pop_back();
            if (presupuesto == -2 || cancelacion.cancelado) return false;
        }
        return false;
    }

    bool resolverCuadrado(Estado estado, const Forma &forma, int limite, int presupuesto) {
        const auto final = std::find_if(forma.giros.begin(), forma.giros.end(),
                                       [](Giro giro) { return giro.destino == 0; });
        if (final == forma.giros.end()) return false;
        estado = aplicar(estado, final->paso);

        const auto cuadrado = aplicar(resuelto(), par(0, 11));
        std::array<int, 16> indices{};
        std::array<int, 8> esquinas{}, aristas{};
        int i = 0;
        for (const auto piso : {cuadrado.cima, cuadrado.fondo}) {
            for (int j = 0; j < 12; j += 3, ++i) {
                indices[sector(piso, j)] = i;
                indices[sector(piso, j + 2)] = i;
            }
        }
        i = 0;
        for (const auto piso : {estado.cima, estado.fondo}) {
            for (int j = 0; j < 12; j += 3, ++i) {
                esquinas[i] = indices[sector(piso, j)];
                aristas[i] = indices[sector(piso, j + 2)];
            }
        }
        const uint32_t medio = (estado.fondo & ecuador) != 0;
        const auto e = 2 * rango(esquinas) + medio, a = 2 * rango(aristas) + medio;
        const int minimo = std::max(modelo.esquinas.poda[e], modelo.aristas.poda[a]);
        if (minimo > limite) return false;
        std::iota(ordenCuadrado.begin(), ordenCuadrado.end(), 0);
        std::shuffle(ordenCuadrado.begin(), ordenCuadrado.end(), azar);
        for (int profundidad = minimo; profundidad <= limite; ++profundidad) {
            if (buscarCuadrado(e, a, profundidad, -1, presupuesto)) {
                camino.push_back(final->paso);
                for (const int paso : segundaFase) {
                    const int giro = paso / 2;
                    camino.push_back(par(3 * (giro / 4), 3 * (giro % 4)));
                    if (paso % 2) camino.push_back(par(1, 1));
                    camino.push_back(barra);
                    if (paso % 2) camino.push_back(par(11, 11));
                }
                camino.push_back(par(3 * (giroFinal / 4), 3 * (giroFinal % 4)));
                camino.push_back(par(0, 1));
                return true;
            }
            if (presupuesto == -2 || cancelacion.cancelado) return false;
        }
        return false;
    }

    int giroFinal = 0;

    bool buscarCuadrado(uint32_t e, uint32_t a, int restantes, int ultimo, int &presupuesto) {
        const auto &esquinas = modelo.esquinas;
        const auto &aristas = modelo.aristas;
        if (restantes == 0) {
            for (int t = 0; t < 16; ++t) {
                if (esquinas.girar(e, t) == 0 && aristas.girar(a, t) == 0) {
                    giroFinal = t;
                    return true;
                }
            }
            return false;
        }
        if (!visitar(presupuesto) || cancelacion.alVisitar()) return false;
        for (const int paso : ordenCuadrado) {
            const int giro = paso / 2, corte = paso % 2;
            if (giro == 0 && corte == ultimo) continue;
            const auto e2 = esquinas.cortes[corte][esquinas.girar(e, giro)];
            if (esquinas.poda[e2] >= restantes) continue;
            const auto a2 = aristas.cortes[corte][aristas.girar(a, giro)];
            if (aristas.poda[a2] >= restantes) continue;
            segundaFase.push_back(paso);
            if (buscarCuadrado(e2, a2, restantes - 1, corte, presupuesto)) return true;
            segundaFase.pop_back();
            if (presupuesto == -2 || cancelacion.cancelado) return false;
        }
        return false;
    }
};

struct Atajo {
    size_t inicio = 0, fin = 0;
    Camino reemplazo;
};

Atajo buscarAtajo(const Camino &camino, Cancelacion &cancelacion) {
    std::vector<Estado> prefijos{resuelto()};
    std::unordered_map<Estado, size_t, HashEstado> posiciones{{prefijos.front(), 0}};
    for (auto paso : camino) {
        const auto siguiente = aplicar(prefijos.back(), paso);
        auto [anterior, nuevo] = posiciones.try_emplace(siguiente, prefijos.size());
        if (!nuevo) return {anterior->second, prefijos.size(), {}};
        prefijos.push_back(siguiente);
    }

    // Dos radios de 3 cubren todo reemplazo de hasta 6 movimientos.
    std::vector<Radio> rutas;
    rutas.reserve(prefijos.size());
    for (auto estado : prefijos) {
        if (cancelacion.comprobar()) return {};
        rutas.push_back(radio(estado, radioLocal));
    }

    Atajo mejor;
    int ahorro = 0;
    for (size_t i = 0; i < rutas.size(); ++i) {
        for (size_t j = i + 2; j < std::min(rutas.size(), i + 2 * radioLocal + 2); ++j) {
            const bool desdeInicio = rutas[i].size() <= rutas[j].size();
            const auto &menor = rutas[desdeInicio ? i : j];
            const auto &mayor = rutas[desdeInicio ? j : i];
            for (const auto &[estado, ruta] : menor) {
                const auto encuentro = mayor.find(estado);
                if (encuentro == mayor.end()) continue;
                const auto &otra = encuentro->second;
                const int diferencia = static_cast<int>(j - i) - ruta.longitud - otra.longitud;
                if (diferencia <= ahorro) continue;
                ahorro = diferencia;
                mejor = {i, j, {}};
                const auto &ida = desdeInicio ? ruta : otra;
                const auto &vuelta = desdeInicio ? otra : ruta;
                for (int k = 0; k < ida.longitud; ++k)
                    mejor.reemplazo.push_back(static_cast<uint8_t>(ida.pasos >> (8 * k)));
                for (int k = vuelta.longitud - 1; k >= 0; --k)
                    mejor.reemplazo.push_back(inverso(static_cast<uint8_t>(vuelta.pasos >> (8 * k))));
            }
        }
    }
    return mejor;
}

Camino acortar(const Camino &solucion, Cancelacion &cancelacion) {
    Camino camino;
    for (auto i = solucion.rbegin(); i != solucion.rend(); ++i) agregar(camino, inverso(*i));
    for (auto atajo = buscarAtajo(camino, cancelacion); atajo.fin != 0;
         atajo = buscarAtajo(camino, cancelacion)) {
        Camino nuevo;
        for (size_t i = 0; i < atajo.inicio; ++i) agregar(nuevo, camino[i]);
        for (auto paso : atajo.reemplazo) agregar(nuevo, paso);
        for (size_t i = atajo.fin; i < camino.size(); ++i) agregar(nuevo, camino[i]);
        camino = std::move(nuevo);
    }
    return camino;
}

std::atomic<const Modelo *> modeloCargado{nullptr};

} // namespace

bool cuvo_sq1_cargar(const uint8_t *datos, size_t cantidad) {
    const char cabecera[] = "CUVOSQ1\x01";
    if (!datos || cantidad < 8 || std::memcmp(datos, cabecera, 8) != 0) return false;
    try {
        static const Modelo tablas(Lector{datos + 8, datos + cantidad});
        modeloCargado.store(&tablas, std::memory_order_release);
        return true;
    } catch (const std::exception &) {
        return false;
    }
}

int cuvo_sq1_generar(uint64_t semilla, bool (*cancelado)(void *), void *contexto,
                     char *salida, size_t capacidad) {
    const auto *modelo = modeloCargado.load(std::memory_order_acquire);
    if (!modelo || !salida) return 0;
    try {
        Cancelacion cancelacion{cancelado, contexto};
        Azar azar(semilla);
        std::uniform_int_distribution<int> elegir(0, cantidadFormas - 1);
        int forma;
        Estado objetivo;
        do {
            if (cancelacion.comprobar()) return -1;
            forma = elegir(azar);
            objetivo = muestrear(modelo->formas[forma], azar);
        } while (demasiadoFacil(modelo->cercanos, objetivo, 5));

        const auto solucion = Busqueda(*modelo, azar, cancelacion).resolver(objetivo, forma);
        if (cancelacion.cancelado) return -1;
        if (solucion.empty()) return 0;
        const auto camino = acortar(solucion, cancelacion);
        if (cancelacion.comprobar()) return -1;

        Estado actual = resuelto();
        std::string texto;
        const auto angulo = [](int i) { return i <= 6 ? i : i - 12; };
        for (auto paso : camino) {
            if (!texto.empty()) texto += ' ';
            if (paso == barra && !cortable(actual)) return 0;
            actual = aplicar(actual, paso);
            if (paso == barra) texto += '/';
            else texto += '(' + std::to_string(angulo(paso / 12)) + ',' +
                          std::to_string(angulo(paso % 12)) + ')';
        }
        if (actual != objetivo || !cortable(actual) || texto.size() >= capacidad) return 0;
        std::memcpy(salida, texto.c_str(), texto.size() + 1);
        return 1;
    } catch (const std::exception &) {
        return 0;
    }
}
