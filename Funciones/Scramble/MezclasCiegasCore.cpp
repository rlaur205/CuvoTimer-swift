#include "MezclasCiegasCore.h"

#include <algorithm>
#include <array>
#include <cstdint>
#include <cstring>
#include <numeric>
#include <random>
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

    bool esFacil(const Estado &estado) const {
        auto resuelto = [](const Estado &patron) {
            for (int i = 0; i < cantidad; i += N*N)
                for (int j = 1; j < N*N; ++j)
                    if (patron[i] / (N*N) != patron[i+j] / (N*N)) return false;
            return true;
        };
        if (resuelto(estado)) return true;
        return std::any_of(mapas.begin(), mapas.end(),
                           [&](const Estado &giro) { return resuelto(seguido(estado, giro)); });
    }

    bool valido(const Camino &camino, int orientacion) const {
        Estado estado = identidad;
        for (auto giro : camino) estado = seguido(estado, mapas[giro]);
        if constexpr (N == 5) {
            for (auto i = sufijo[orientacion].rbegin(); i != sufijo[orientacion].rend(); ++i)
                estado = seguido(estado, rotaciones[inverso(*i % 18)]);
            return !esFacil(estado);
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

using Cubo4 = Modelo<4>;
using Estado4 = Cubo4::Estado;
using Azar = std::mt19937_64;

Estado4 invertir(const Estado4 &estado) {
    Estado4 inversa;
    for (size_t i = 0; i < estado.size(); ++i)
        inversa[estado[i]] = static_cast<uint8_t>(i);
    return inversa;
}

struct Cancelacion {
    bool (*consultar)(void *);
    void *contexto;

    bool activa() const { return consultar && consultar(contexto); }
};

struct Giro4 {
    Giro codigo;
    int eje;
    int capa;
    int firma;
    bool ancho;
};

int sumarFirmas(int a, int b) {
    int resultado = 0;
    for (int i = 0; i < 6; i += 2)
        resultado |= (((a >> i) + (b >> i)) & 3) << i;
    return resultado;
}

class Generador4x4 {
    struct Orientacion {
        Estado4 directa;
        Estado4 inversa;
        std::string texto;
    };

    struct Trayecto {
        Camino camino;
        Estado4 estado;
    };

    struct Atajo {
        size_t inicio = 0, fin = 0;
        Camino camino, cierre;
        Estado4 ajuste{};
    };

    const Cubo4 &modelo;
    std::vector<Giro4> giros;
    std::array<Orientacion, 24> orientaciones;
    std::array<int, Cubo4::cantidad> marcos{};
    std::array<int, 64> distancias;
    std::unordered_map<Estado4, Giro, Cubo4::Hash> nombres;
    std::unordered_map<Estado4, Trayecto, Cubo4::Hash> rutas;
    std::vector<std::pair<Estado4, Camino>> cierres;

public:
    explicit Generador4x4(const Cubo4 &modelo) : modelo(modelo) {
        for (Giro g = 0; g < 36; ++g) {
            nombres.emplace(modelo.mapas[g], g);
            const int cara = g % 18 / 3;
            const bool ancho = g >= 18;
            if (ancho && cara % 2) continue;
            const int capa = cara % 2 ? 2 : int(ancho);
            const int q = g % 3 + 1;
            // Coordenadas [-3, -1, 1, 3] relativas a la capa negativa externa.
            const int firma = capa == 2 ? q * 21 : capa == 1 ? q * 20 : q * 16;
            giros.push_back({g, cara/2, capa, firma, ancho});
        }
        prepararDistancias();
        prepararOrientaciones();
        prepararRutas();
    }

    int generar(uint64_t semilla, bool ciegas, Cancelacion cancelacion, char *salida, size_t capacidad) const {
        Azar azar(semilla);
        while (!cancelacion.activa()) {
            auto camino = cuerpo(azar);
            auto marco = modelo.identidad;
            for (auto atajo = buscarAtajo(camino, cancelacion); atajo.fin;
                 atajo = buscarAtajo(camino, cancelacion)) {
                Camino resultado(camino.begin(), camino.begin() + atajo.inicio);
                resultado.insert(resultado.end(), atajo.camino.begin(), atajo.camino.end());
                const auto inversa = invertir(atajo.ajuste);
                auto conjugar = [&](Giro g) {
                    resultado.push_back(conjugado(g, atajo.ajuste, inversa));
                };
                std::for_each(atajo.cierre.begin(), atajo.cierre.end(), conjugar);
                std::for_each(camino.begin() + atajo.fin, camino.end(), conjugar);
                marco = Cubo4::seguido(atajo.ajuste, marco);
                camino = std::move(resultado);
            }
            if (cancelacion.activa()) return -1;
            normalizarAnchos(camino, marco);
            int anchos = 0;
            int primero = -1;
            bool perfil = true;
            auto estado = modelo.identidad;
            for (size_t i = 0; i < camino.size(); ++i) {
                const auto giro = camino[i];
                estado = Cubo4::seguido(estado, modelo.mapas[giro]);
                if (giro < 18) continue;
                if (++anchos == 1) primero = static_cast<int>(i);
                if (anchos <= 3 && giro % 3 != 1) perfil = false;
            }
            if (!perfil || anchos < 3 || primero < 18 || primero > 21 || modelo.esFacil(estado)) continue;

            std::string texto;
            for (const auto giro : camino) {
                if (!texto.empty()) texto += ' ';
                texto += modelo.nombres[giro];
            }
            if (ciegas) {
                const auto &orientacion = orientaciones[elegir(azar, 0, 23)];
                const auto final = Cubo4::seguido(marco, orientacion.directa);
                const auto &rotacion = marcoDe(final);
                if (rotacion.directa != final) return 0;
                if (!rotacion.texto.empty()) texto += ' ' + rotacion.texto;
            }
            if (texto.size() >= capacidad) return 0;
            std::memcpy(salida, texto.c_str(), texto.size() + 1);
            return 1;
        }
        return -1;
    }

private:
    static int elegir(Azar &azar, int min, int max) {
        return std::uniform_int_distribution<int>(min, max)(azar);
    }

    void prepararDistancias() {
        distancias.fill(-1);
        distancias[0] = 0;
        std::vector<int> pendientes{0};
        for (size_t i = 0; i < pendientes.size(); ++i) {
            const int firma = pendientes[i];
            for (const auto &giro : giros) {
                if (giro.eje != 0) continue;
                const int destino = sumarFirmas(firma, giro.firma);
                if (distancias[destino] >= 0) continue;
                distancias[destino] = distancias[firma] + 1;
                pendientes.push_back(destino);
            }
        }
    }

    void prepararOrientaciones() {
        const std::array<int, 6> inclinaciones{-1, 0, 1, 2, 12, 14};
        for (int i = 0; i < 24; ++i) {
            auto estado = modelo.identidad;
            std::string texto;
            if (const int inclinacion = inclinaciones[i/4]; inclinacion >= 0) {
                estado = modelo.rotaciones[inclinacion];
                texto += inclinacion < 3 ? 'x' : 'z';
                texto += sufijos[inclinacion%3];
            }
            if (i%4) {
                estado = Cubo4::seguido(estado, modelo.rotaciones[5+i%4]);
                if (!texto.empty()) texto += ' ';
                texto += 'y';
                texto += sufijos[i%4-1];
            }
            orientaciones[i] = {estado, invertir(estado), std::move(texto)};
            const auto ancla = std::find(estado.begin(), estado.end(), 0) - estado.begin();
            marcos[ancla] = i;
        }
    }

    const Orientacion &marcoDe(const Estado4 &estado) const {
        const auto ancla = std::find(estado.begin(), estado.end(), 0) - estado.begin();
        return orientaciones[marcos[ancla]];
    }

    Estado4 normalizar(const Estado4 &estado) const {
        return Cubo4::seguido(estado, marcoDe(estado).inversa);
    }

    void prepararRutas() {
        rutas.emplace(modelo.identidad, Trayecto{{}, modelo.identidad});
        std::vector<Estado4> frontera{modelo.identidad};
        for (int nivel = 0; nivel < 3; ++nivel) {
            std::vector<Estado4> siguiente;
            for (const auto &clave : frontera) {
                const auto ruta = rutas.at(clave);
                for (const auto &giro : giros) {
                    auto estado = Cubo4::seguido(ruta.estado, modelo.mapas[giro.codigo]);
                    const auto canonico = normalizar(estado);
                    if (rutas.contains(canonico)) continue;
                    auto camino = ruta.camino;
                    camino.push_back(giro.codigo);
                    rutas.emplace(canonico, Trayecto{std::move(camino), estado});
                    siguiente.push_back(canonico);
                }
            }
            frontera = std::move(siguiente);
        }
        std::unordered_map<Estado4, Camino, Cubo4::Hash> candidatos;
        for (const auto &a : giros) candidatos.emplace(modelo.mapas[a.codigo], Camino{a.codigo});
        for (const auto &a : giros)
            for (const auto &b : giros)
                candidatos.try_emplace(Cubo4::seguido(modelo.mapas[a.codigo], modelo.mapas[b.codigo]),
                                       Camino{a.codigo, b.codigo});
        candidatos.erase(modelo.identidad);
        for (const auto &[estado, camino] : candidatos) cierres.emplace_back(invertir(estado), camino);
    }

    Camino cuerpo(Azar &azar) const {
        constexpr int longitud = 45;
        constexpr std::array<double, 11> perfil{1, 1, 1, 0.86, 0.55, 0.36, 0.24, 0.24, 0.23, 0.21, 0.22};
        std::array<bool, longitud> ancho{};
        const int primero = elegir(azar, 18, 21);
        std::array<int, longitud> lugares{};
        std::iota(lugares.begin(), lugares.end(), 0);
        ancho[primero] = true;
        std::shuffle(lugares.begin()+primero+1, lugares.end(), azar);
        const int extras = elegir(azar, 8, 10);
        for (int i = primero+1; i <= primero+extras; ++i) ancho[lugares[i]] = true;

        Camino camino;
        int eje = -1, capa = -1, sentido = 1, firma = 0, ordinal = 0;
        std::array<const Giro4 *, 27> opciones;
        for (int i = 0; i < longitud; ++i) {
            const bool doble = ancho[i] && std::bernoulli_distribution(perfil[ordinal++])(azar);
            int cantidad = 0;
            for (const auto &giro : giros) {
                if (giro.ancho != ancho[i] || (ancho[i] && (giro.codigo%3 == 1) != doble)) continue;
                if (giro.eje == eje &&
                    ((giro.capa-capa)*sentido <= 0 ||
                     distancias[sumarFirmas(firma, giro.firma)] != distancias[firma]+1)) continue;
                opciones[cantidad++] = &giro;
            }
            const auto elegido = opciones[elegir(azar, 0, cantidad-1)];
            if (elegido->eje == eje) {
                firma = sumarFirmas(firma, elegido->firma);
            } else {
                eje = elegido->eje;
                firma = elegido->firma;
                sentido = elegir(azar, 0, 1) ? 1 : -1;
            }
            capa = elegido->capa;
            camino.push_back(elegido->codigo);
        }
        return camino;
    }

    Giro conjugado(Giro giro, const Estado4 &marco, const Estado4 &inversa) const {
        return nombres.at(Cubo4::seguido(Cubo4::seguido(marco, modelo.mapas[giro]), inversa));
    }

    void normalizarAnchos(Camino &camino, Estado4 &rotacion) const {
        // Rw/Uw/Fw representan ambas mitades. Su diferencia es una rotación
        // completa que se propaga por la secuencia y llega al final.
        auto temporal = modelo.identidad;
        auto inversa = modelo.identidad;
        for (auto &giro : camino) {
            giro = conjugado(giro, temporal, inversa);
            if (giro >= 18 && (giro / 3) % 2) {
                const auto original = giro;
                giro -= 3;
                const auto ajuste = Cubo4::seguido(invertir(modelo.mapas[giro]), modelo.mapas[original]);
                temporal = Cubo4::seguido(ajuste, temporal);
                inversa = invertir(temporal);
            }
        }
        rotacion = Cubo4::seguido(temporal, rotacion);
    }

    Estado4 cambio(const Estado4 &origen, const Estado4 &destino) const {
        // Los dos estados ya coinciden salvo la orientación.
        return Cubo4::seguido(marcoDe(origen).inversa, marcoDe(destino).directa);
    }

    Atajo buscarAtajo(const Camino &camino, Cancelacion cancelacion) const {
        auto estado = modelo.identidad;
        std::unordered_map<Estado4, size_t, Cubo4::Hash> prefijos{{estado, 0}};
        std::vector<Estado4> estados{estado};
        for (size_t i = 0; i < camino.size(); ++i) {
            estado = Cubo4::seguido(estado, modelo.mapas[camino[i]]);
            const auto [previo, nuevo] = prefijos.try_emplace(normalizar(estado), i+1);
            if (!nuevo) return {previo->second, i+1, {}, {}, cambio(estados[previo->second], estado)};
            estados.push_back(estado);
        }
        for (size_t i = 0; i < camino.size(); ++i) {
            if (i % 8 == 0 && cancelacion.activa()) return {};
            estado = modelo.identidad;
            for (size_t j = i; j < std::min(i+6, camino.size()); ++j) {
                estado = Cubo4::seguido(estado, modelo.mapas[camino[j]]);
                const size_t longitud = j-i+1;
                const auto directa = rutas.find(normalizar(estado));
                if (directa != rutas.end() && directa->second.camino.size() < longitud) {
                    const auto &ruta = directa->second;
                    return {i, j+1, ruta.camino, {}, cambio(ruta.estado, estado)};
                }
                if (longitud <= 4) continue;
                for (const auto &[inversa, cierre] : cierres) {
                    const auto antes = Cubo4::seguido(estado, inversa);
                    const auto prefijo = rutas.find(normalizar(antes));
                    if (prefijo == rutas.end()) continue;
                    const auto &ruta = prefijo->second;
                    if (ruta.camino.size() + cierre.size() < longitud)
                        return {i, j+1, ruta.camino, cierre, cambio(ruta.estado, antes)};
                }
            }
        }
        return {};
    }
};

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

int cuvo_444_generar(uint64_t semilla, bool ciegas, bool (*cancelado)(void *),
                    void *contexto, char *salida, size_t capacidad) {
    if (!salida) return 0;
    try {
        const Cancelacion cancelacion{cancelado, contexto};
        if (cancelacion.activa()) return -1;
        static const Generador4x4 generador(cubo<4>());
        return generador.generar(semilla, ciegas, cancelacion, salida, capacidad);
    } catch (const std::exception &) {
        return 0;
    }
}
