#include "MezclasCiegasCore.h"

#include <algorithm>
#include <array>
#include <cstdint>
#include <cstring>
#include <numeric>
#include <sstream>
#include <stdexcept>
#include <string>
#include <tuple>
#include <unordered_map>
#include <vector>

namespace {

// El orden de caras y sufijos coincide con los índices de 3x3v2.
constexpr char caras[] = "RLUDFB";
constexpr const char *sufijos[]{"", "2", "'"};
using Giro = uint8_t;
using Camino = std::vector<Giro>;
using Vector = std::array<int, 3>;

struct Pegatina {
    Vector punto;
    Vector normal;
    bool operator==(const Pegatina &) const = default;
};

Vector rotar(Vector v, int eje, int cuartos) {
    const int a = (eje + 1) % 3, b = (eje + 2) % 3;
    for (int i = 0; i < cuartos; ++i) {
        const auto previo = v[a];
        v[a] = v[b];
        v[b] = -previo;
    }
    return v;
}

template<int N>
struct Modelo {
    static constexpr int cantidad = 6 * N * N;
    using Estado = std::array<uint8_t, cantidad>;

    struct Hash {
        size_t operator()(const Estado &estado) const {
            uint64_t hash = 0x9e3779b97f4a7c15ULL;
            for (size_t i = 0; i < estado.size(); i += sizeof(uint64_t)) {
                uint64_t trozo = 0;
                std::memcpy(&trozo, estado.data() + i, std::min(sizeof(trozo), estado.size() - i));
                hash ^= (trozo ^ (trozo >> 31)) * 0xbf58476d1ce4e5b9ULL;
                hash = (hash << 17) | (hash >> 47);
            }
            return static_cast<size_t>(hash ^ (hash >> 33));
        }
    };

    Estado identidad{};
    std::vector<std::string> nombres;
    std::vector<Estado> mapas;
    std::array<Estado, 18> rotaciones;
    std::array<Camino, 24> sufijo;

    Modelo() {
        std::iota(identidad.begin(), identidad.end(), uint8_t{0});
        std::vector<Pegatina> pegatinas;
        for (int cara = 0; cara < 6; ++cara) {
            const int eje = cara / 2, lado = cara % 2 ? -1 : 1;
            for (int fila = 1-N; fila < N; fila += 2) {
                for (int columna = 1-N; columna < N; columna += 2) {
                    Pegatina pegatina{};
                    pegatina.normal[eje] = lado;
                    pegatina.punto[eje] = lado * (N-1);
                    pegatina.punto[(eje+1)%3] = fila;
                    pegatina.punto[(eje+2)%3] = columna;
                    pegatinas.push_back(pegatina);
                }
            }
        }
        auto mapa = [&](int cara, int ancho, int cuartos) {
            Estado resultado = identidad;
            const int eje = cara / 2, lado = cara % 2 ? -1 : 1;
            const int vueltas = (4 + lado * cuartos) % 4;
            for (int origen = 0; origen < cantidad; ++origen) {
                const auto &p = pegatinas[origen];
                if (p.punto[eje] * lado < N+1-2*ancho) continue;
                const Pegatina destino{rotar(p.punto, eje, vueltas), rotar(p.normal, eje, vueltas)};
                resultado[std::find(pegatinas.begin(), pegatinas.end(), destino) - pegatinas.begin()] =
                    static_cast<uint8_t>(origen);
            }
            return resultado;
        };
        for (int ancho = 1; ancho < N; ++ancho) {
            for (int cara = 0; cara < 6; ++cara) {
                for (int q = 1; q <= 3; ++q) {
                    std::string nombre;
                    if (ancho > 2) nombre += std::to_string(ancho);
                    nombre += caras[cara];
                    if (ancho > 1) nombre += 'w';
                    nombre += sufijos[q-1];
                    nombres.push_back(std::move(nombre));
                    mapas.push_back(mapa(cara, ancho, q));
                    if (ancho == 1) rotaciones[3*cara+q-1] = mapa(cara, N, q);
                }
            }
        }
        constexpr int desplazamiento = 18 * (N / 2);
        const std::array<int, 6> a{-1, 0, 1, 2, 12, 14};
        for (int i = 0; i < 24; ++i) {
            if (i / 4) sufijo[i].push_back(static_cast<Giro>(desplazamiento + a[i/4]));
            if (i % 4) sufijo[i].push_back(static_cast<Giro>(desplazamiento + 5 + i%4));
        }
    }

    static Estado seguido(const Estado &primero, const Estado &segundo) {
        Estado destino;
        for (size_t i = 0; i < destino.size(); ++i) destino[i] = primero[segundo[i]];
        return destino;
    }

    static Giro inverso(Giro giro) { return static_cast<Giro>(3*(giro/3) + 2 - giro%3); }

    bool valido(const Camino &camino, int orientacion) const {
        Estado estado = identidad;
        for (auto giro : camino) estado = seguido(estado, mapas[giro]);
        if constexpr (N == 5) {
            for (auto i = sufijo[orientacion].rbegin(); i != sufijo[orientacion].rend(); ++i)
                estado = seguido(estado, rotaciones[inverso(*i % 18)]);
            auto resuelto = [](const Estado &patron) {
                for (int i = 0; i < cantidad; i += N*N)
                    for (int j = 1; j < N*N; ++j)
                        if (patron[i] / (N*N) != patron[i+j] / (N*N)) return false;
                return true;
            };
            if (resuelto(estado)) return false;
            return std::none_of(mapas.begin(), mapas.end(),
                                [&](const Estado &mov) { return resuelto(seguido(estado, mov)); });
        }
        return true;
    }

    Camino mezclar(const char *cuerpo, int orientacion) const {
        Camino camino;
        std::istringstream entrada(cuerpo);
        for (std::string giro; entrada >> giro;) {
            const auto i = std::find(nombres.begin(), nombres.end(), giro);
            if (i == nombres.end()) throw std::invalid_argument("Giro desconocido");
            camino.push_back(static_cast<Giro>(i-nombres.begin()));
        }
        camino.insert(camino.end(), sufijo[orientacion].begin(), sufijo[orientacion].end());
        return camino;
    }
};

struct Ruta {
    std::array<Giro, 3> giros{};
    uint8_t longitud = 0;
    uint8_t anchos = 0;
    uint8_t cuatro = 0;

    void agregar(Giro giro) {
        giros[longitud++] = giro;
        anchos += giro >= 36;
        cuatro += giro >= 54;
    }

    bool operator<(const Ruta &otra) const {
        return std::tie(longitud, cuatro, anchos) < std::tie(otra.longitud, otra.cuatro, otra.anchos);
    }
};

template<int N>
class Reductor {
    using Cubo = Modelo<N>;
    using Estado = typename Cubo::Estado;
    const Cubo &modelo;

    std::unordered_map<Estado, Ruta, typename Cubo::Hash> caminos;
    std::vector<std::pair<Estado, Ruta>> cierres;

    struct Atajo {
        size_t inicio = 0, fin = 0;
        Camino reemplazo;
    };

    static void agregar(Camino &camino, const Ruta &ruta) {
        camino.insert(camino.end(), ruta.giros.begin(), ruta.giros.begin() + ruta.longitud);
    }

    Atajo buscar(const Camino &camino) const {
        auto estado = modelo.identidad;
        std::unordered_map<Estado, size_t, typename Cubo::Hash> prefijos{{estado, 0}};
        for (size_t i = 0; i < camino.size(); ++i) {
            estado = Cubo::seguido(estado, modelo.mapas[camino[i]]);
            const auto [anterior, nuevo] = prefijos.try_emplace(estado, i+1);
            if (!nuevo) return {anterior->second, i+1, {}};
        }

        for (size_t i = 0; i < camino.size(); ++i) {
            estado = modelo.identidad;
            for (size_t j = i; j < std::min(i+6, camino.size()); ++j) {
                estado = Cubo::seguido(estado, modelo.mapas[camino[j]]);
                const size_t longitud = j-i+1;
                const auto directa = caminos.find(estado);
                if (directa != caminos.end() && directa->second.longitud < longitud) {
                    Atajo atajo{i,j+1,{}};
                    agregar(atajo.reemplazo, directa->second);
                    return atajo;
                }
                if (longitud <= 4) continue;
                const Ruta *primera = nullptr, *segunda = nullptr;
                auto mejor = std::tuple{longitud, 0, 0};
                // Radio 3 desde el inicio y hasta 2 giros desde el final.
                for (const auto &[inversa, cierre] : cierres) {
                    if (cierre.longitud >= longitud-3) continue;
                    const auto prefijo = caminos.find(Cubo::seguido(estado, inversa));
                    if (prefijo == caminos.end()) continue;
                    const auto &p = prefijo->second;
                    const auto coste = std::tuple{size_t(p.longitud+cierre.longitud),
                                                  p.cuatro+cierre.cuatro, p.anchos+cierre.anchos};
                    if (coste < mejor) {
                        mejor = coste;
                        primera = &p;
                        segunda = &cierre;
                    }
                }
                if (primera) {
                    Atajo atajo{i,j+1,{}};
                    agregar(atajo.reemplazo, *primera);
                    agregar(atajo.reemplazo, *segunda);
                    return atajo;
                }
            }
        }
        return {};
    }

public:
    explicit Reductor(const Cubo &modelo) : modelo(modelo), caminos{{modelo.identidad, {}}} {
        std::vector<Estado> frontera{modelo.identidad};
        for (int distancia = 1; distancia <= 3; ++distancia) {
            std::vector<Estado> siguiente;
            for (const auto &estado : frontera) {
                const auto anterior = caminos.at(estado);
                for (Giro giro = 0; giro < modelo.mapas.size(); ++giro) {
                    const auto vecino = Cubo::seguido(estado, modelo.mapas[giro]);
                    auto propuesta = anterior;
                    propuesta.agregar(giro);
                    auto [ruta, nuevo] = caminos.try_emplace(vecino, propuesta);
                    if (nuevo) siguiente.push_back(vecino);
                    else if (propuesta < ruta->second) ruta->second = propuesta;
                }
            }
            if (distancia <= 2) {
                for (const auto &estado : siguiente) {
                    const auto ruta = caminos.at(estado);
                    auto inversa = modelo.identidad;
                    for (int i = ruta.longitud-1; i >= 0; --i)
                        inversa = Cubo::seguido(inversa, modelo.mapas[Cubo::inverso(ruta.giros[i])]);
                    cierres.emplace_back(inversa, ruta);
                }
            }
            frontera = std::move(siguiente);
        }
    }

    Camino reducir(Camino camino) const {
        for (auto atajo = buscar(camino); atajo.fin; atajo = buscar(camino)) {
            auto donde = camino.erase(camino.begin() + atajo.inicio, camino.begin() + atajo.fin);
            camino.insert(donde, atajo.reemplazo.begin(), atajo.reemplazo.end());
        }
        return camino;
    }
};

template<int N>
const Modelo<N> &cubo() {
    static const Modelo<N> modelo;
    return modelo;
}

template<int N>
int formatear(int orientacion, const char *cuerpo, char *salida, size_t capacidad) {
    const auto &modelo = cubo<N>();
    auto camino = modelo.mezclar(cuerpo, orientacion);
    if (!modelo.valido(camino, orientacion)) return 2;
    static const Reductor<N> reductor(modelo);
    camino = reductor.reducir(std::move(camino));
    std::string texto;
    for (auto giro : camino) {
        if (!texto.empty()) texto += ' ';
        texto += modelo.nombres[giro];
    }
    if (texto.empty() || texto.size() >= capacidad) return 0;
    std::memcpy(salida, texto.c_str(), texto.size()+1);
    return 1;
}

std::array<Camino, 24> prepararAjustes() {
    const auto &modelo = cubo<3>();
    std::array<Camino, 24> ajustes;
    for (size_t i = 0; i < ajustes.size(); ++i) {
        auto estado = modelo.identidad;
        const auto &sufijo = modelo.sufijo[i];
        for (auto paso : sufijo) estado = Modelo<3>::seguido(estado, modelo.rotaciones[paso % 18]);
        for (auto j = sufijo.rbegin(); j != sufijo.rend(); ++j)
            estado = Modelo<3>::seguido(estado, modelo.mapas[Modelo<3>::inverso(*j)]);
        if (estado == modelo.identidad) continue;
        for (Giro a = 0; a < 18 && ajustes[i].empty(); ++a) {
            if (modelo.mapas[a] == estado) { ajustes[i] = {a}; break; }
            for (Giro b = 0; b < 18; ++b) {
                if (Modelo<3>::seguido(modelo.mapas[a], modelo.mapas[b]) == estado) {
                    ajustes[i] = {a,b};
                    break;
                }
            }
        }
        if (ajustes[i].empty()) throw std::logic_error("Orientación de 3x3 inválida");
    }
    return ajustes;
}

} // namespace

int cuvo_bld_ajuste3(int orientacion, int *giros) {
    if (orientacion < 0 || orientacion >= 24 || !giros) return -1;
    try {
        static const auto ajustes = prepararAjustes();
        const auto &ajuste = ajustes[orientacion];
        std::copy(ajuste.begin(), ajuste.end(), giros);
        return static_cast<int>(ajuste.size());
    } catch (const std::exception &) {
        return -1;
    }
}

int cuvo_bld_formatear(int tamano, int orientacion, const char *cuerpo,
                       char *salida, size_t capacidad) {
    if (orientacion < 0 || orientacion >= 24 || !cuerpo || !salida) return 0;
    try {
        if (tamano == 3) return formatear<3>(orientacion, cuerpo, salida, capacidad);
        if (tamano == 5) return formatear<5>(orientacion, cuerpo, salida, capacidad);
    } catch (const std::exception &) {
        return 0;
    }
    return 0;
}
