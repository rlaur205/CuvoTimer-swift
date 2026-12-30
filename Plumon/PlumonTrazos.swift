import SwiftUI

// MARK: - Generador determinista para trazos estables

struct SemillaPlumon {
    private var estado: UInt64

    init(_ semilla: Int) {
        let base = UInt64(bitPattern: Int64(semilla))
        self.estado = base ^ 0x9E37_79B9_7F4A_7C15
    }

    mutating func siguienteUInt64() -> UInt64 {
        estado &+= 0x9E37_79B9_7F4A_7C15
        var z = estado
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func unidad() -> CGFloat {
        let bits = siguienteUInt64() >> 11
        return CGFloat(bits) / CGFloat(1 << 53)
    }

    mutating func rango(_ minimo: CGFloat, _ maximo: CGFloat) -> CGFloat {
        minimo + (maximo - minimo) * unidad()
    }
}

// MARK: - Motor de cinta de grosor variable

enum PlumonTrazoMotor {
    /// Construye un trazo abierto de plumón relleno con variación orgánica de grosor y extremos redondeados.
    static func cinta(
        puntos: [CGPoint],
        grosor: CGFloat,
        variacion: CGFloat = 0.22,
        semilla: Int,
        progreso: CGFloat = 1
    ) -> Path {
        let avance = min(max(progreso, 0), 1)
        guard avance > 0.002, puntos.count >= 2, grosor > 0 else { return Path() }

        let recortados = recortarPorLongitud(puntos: puntos, progreso: avance)
        guard recortados.count >= 2 else { return Path() }

        var rng = SemillaPlumon(semilla)
        let faseA = rng.rango(0, .pi * 2)
        let faseB = rng.rango(0, .pi * 2)
        let freqA = rng.rango(1.6, 2.8)
        let freqB = rng.rango(3.3, 5.2)

        let total = recortados.count
        var izquierda: [CGPoint] = []
        var derecha: [CGPoint] = []
        izquierda.reserveCapacity(total)
        derecha.reserveCapacity(total)

        for i in 0..<total {
            let t = CGFloat(i) / CGFloat(max(total - 1, 1))
            let normal = normalSuavizada(en: recortados, indice: i)

            let presionExtremos: CGFloat
            if t < 0.10 {
                presionExtremos = 0.90 + 0.14 * (t / 0.10)
            } else if t > 0.88 {
                presionExtremos = 1.0 - 0.16 * ((t - 0.88) / 0.12)
            } else {
                presionExtremos = 1.0
            }

            let onda = sin(t * .pi * 2 * freqA + faseA) * 0.65
                + cos(t * .pi * 2 * freqB + faseB) * 0.35
            let factor = max(0.62, presionExtremos * (1.0 + onda * variacion))
            let medioAncho = (grosor * factor) * 0.5

            let p = recortados[i]
            izquierda.append(CGPoint(x: p.x + normal.dx * medioAncho, y: p.y + normal.dy * medioAncho))
            derecha.append(CGPoint(x: p.x - normal.dx * medioAncho, y: p.y - normal.dy * medioAncho))
        }

        var path = Path()
        guard let primeroIzq = izquierda.first,
              let primeroDer = derecha.first,
              let ultimoIzq = izquierda.last else {
            return path
        }

        path.move(to: primeroIzq)
        for p in izquierda.dropFirst() {
            path.addLine(to: p)
        }

        let pFin = recortados[total - 1]
        let anguloFin = atan2(ultimoIzq.y - pFin.y, ultimoIzq.x - pFin.x)
        let radioFin = hypot(ultimoIzq.x - pFin.x, ultimoIzq.y - pFin.y)
        path.addArc(
            center: pFin,
            radius: radioFin,
            startAngle: .radians(anguloFin),
            endAngle: .radians(anguloFin - .pi),
            clockwise: true
        )

        for p in derecha.reversed().dropFirst() {
            path.addLine(to: p)
        }

        let pInicio = recortados[0]
        let anguloInicio = atan2(primeroDer.y - pInicio.y, primeroDer.x - pInicio.x)
        let radioInicio = hypot(primeroDer.x - pInicio.x, primeroDer.y - pInicio.y)
        path.addArc(
            center: pInicio,
            radius: radioInicio,
            startAngle: .radians(anguloInicio),
            endAngle: .radians(anguloInicio - .pi),
            clockwise: true
        )

        path.closeSubpath()
        return path
    }

    /// Construye un contorno cerrado continuo (sin uniones ni esquinas puntiagudas) con variación suave de grosor.
    static func cintaCerrada(
        puntos: [CGPoint],
        grosor: CGFloat,
        variacion: CGFloat = 0.18,
        semilla: Int,
        frecuenciaA: CGFloat = 2,
        frecuenciaB: CGFloat = 4
    ) -> Path {
        let total = puntos.count
        guard total >= 6, grosor > 0 else { return Path() }

        var longitudes: [CGFloat] = [0]
        longitudes.reserveCapacity(total + 1)
        var acumulada: CGFloat = 0
        for i in 0..<total {
            let a = puntos[i]
            let b = puntos[(i + 1) % total]
            acumulada += hypot(b.x - a.x, b.y - a.y)
            longitudes.append(acumulada)
        }
        guard acumulada > 0.1 else { return Path() }

        var rng = SemillaPlumon(semilla)
        let psi1 = rng.rango(0, .pi * 2)
        let psi2 = rng.rango(0, .pi * 2)

        var exterior: [CGPoint] = []
        var interior: [CGPoint] = []
        exterior.reserveCapacity(total)
        interior.reserveCapacity(total)

        for i in 0..<total {
            let u = longitudes[i] / acumulada
            let normal = normalSuavizadaCiclica(en: puntos, indice: i)
            let onda = 0.60 * sin(.pi * 2 * frecuenciaA * u + psi1) + 0.40 * cos(.pi * 2 * frecuenciaB * u + psi2)
            let ancho = grosor * max(0.72, 1.0 + variacion * onda)
            let medio = ancho * 0.5
            let p = puntos[i]
            exterior.append(CGPoint(x: p.x + normal.dx * medio, y: p.y + normal.dy * medio))
            interior.append(CGPoint(x: p.x - normal.dx * medio, y: p.y - normal.dy * medio))
        }

        var path = Path()
        if let primeroExt = exterior.first {
            path.move(to: primeroExt)
            for p in exterior.dropFirst() {
                path.addLine(to: p)
            }
            path.closeSubpath()
        }

        let interiorReverso = Array(interior.reversed())
        if let primeroInt = interiorReverso.first {
            path.move(to: primeroInt)
            for p in interiorReverso.dropFirst() {
                path.addLine(to: p)
            }
            path.closeSubpath()
        }

        return path
    }

    private static func recortarPorLongitud(puntos: [CGPoint], progreso: CGFloat) -> [CGPoint] {
        guard progreso < 0.999 else { return puntos }
        var longitudes: [CGFloat] = [0]
        longitudes.reserveCapacity(puntos.count)
        var acumulada: CGFloat = 0

        for i in 1..<puntos.count {
            acumulada += hypot(puntos[i].x - puntos[i - 1].x, puntos[i].y - puntos[i - 1].y)
            longitudes.append(acumulada)
        }
        guard acumulada > 0.01 else { return puntos }

        let objetivo = acumulada * progreso
        var salida: [CGPoint] = [puntos[0]]
        for i in 1..<puntos.count {
            if longitudes[i] <= objetivo {
                salida.append(puntos[i])
            } else {
                let tramo = longitudes[i] - longitudes[i - 1]
                if tramo > 0.0001 {
                    let frac = (objetivo - longitudes[i - 1]) / tramo
                    let a = puntos[i - 1]
                    let b = puntos[i]
                    salida.append(CGPoint(x: a.x + (b.x - a.x) * frac, y: a.y + (b.y - a.y) * frac))
                }
                break
            }
        }
        return salida
    }

    private static func normalSuavizada(en puntos: [CGPoint], indice i: Int) -> CGVector {
        let prev = puntos[max(0, i - 1)]
        let next = puntos[min(puntos.count - 1, i + 1)]
        let dx = next.x - prev.x
        let dy = next.y - prev.y
        let len = hypot(dx, dy)
        guard len > 0.0001 else { return CGVector(dx: 0, dy: -1) }
        return CGVector(dx: -dy / len, dy: dx / len)
    }

    /// Normal exterior para un polígono cerrado en sentido horario (en coordenadas SwiftUI: X derecha, Y abajo).
    fileprivate static func normalSuavizadaCiclica(en puntos: [CGPoint], indice i: Int) -> CGVector {
        let n = puntos.count
        let prev = puntos[(i - 1 + n) % n]
        let next = puntos[(i + 1) % n]
        let dx = next.x - prev.x
        let dy = next.y - prev.y
        let len = hypot(dx, dy)
        guard len > 0.0001 else { return CGVector(dx: 0, dy: -1) }
        return CGVector(dx: dy / len, dy: -dx / len)
    }

    static func muestrearSegmento(
        de inicio: CGPoint,
        a fin: CGPoint,
        curvatura: CGFloat,
        pasos: Int,
        semilla: Int
    ) -> [CGPoint] {
        var salida: [CGPoint] = []
        salida.reserveCapacity(pasos + 1)
        agregarSegmentoMuestreado(
            en: &salida,
            de: inicio,
            a: fin,
            curvatura: curvatura,
            pasos: pasos,
            semilla: semilla,
            omitirPrimero: false
        )
        return salida
    }

    private static let tablaSenoPi6: [CGFloat] = (0...6).map { sin((CGFloat($0) / 6) * .pi) }
    private static let tablaSenoDosPi6: [CGFloat] = (0...6).map { sin((CGFloat($0) / 6) * .pi * 2) }

    static func agregarSegmentoMuestreado(
        en salida: inout [CGPoint],
        de inicio: CGPoint,
        a fin: CGPoint,
        curvatura: CGFloat,
        pasos: Int,
        semilla: Int,
        omitirPrimero: Bool
    ) {
        let dx = fin.x - inicio.x
        let dy = fin.y - inicio.y
        let largo = hypot(dx, dy)
        guard largo > 0.01 else {
            if !omitirPrimero { salida.append(inicio) }
            salida.append(fin)
            return
        }

        let nx = -dy / largo
        let ny = dx / largo
        var rng = SemillaPlumon(semilla)
        let arco = rng.rango(-curvatura, curvatura)
        let micro = rng.rango(-curvatura * 0.35, curvatura * 0.35)

        let pasoInicial = omitirPrimero ? 1 : 0
        if pasos == 6 {
            for paso in pasoInicial...6 {
                let t = CGFloat(paso) / 6
                let desplazamiento = tablaSenoPi6[paso] * arco + tablaSenoDosPi6[paso] * micro
                salida.append(CGPoint(
                    x: inicio.x + dx * t + nx * desplazamiento,
                    y: inicio.y + dy * t + ny * desplazamiento
                ))
            }
            return
        }

        for paso in pasoInicial...pasos {
            let t = CGFloat(paso) / CGFloat(pasos)
            let desplazamiento = sin(t * .pi) * arco + sin(t * .pi * 2) * micro
            salida.append(CGPoint(
                x: inicio.x + dx * t + nx * desplazamiento,
                y: inicio.y + dy * t + ny * desplazamiento
            ))
        }
    }
}

// MARK: - Formas dibujadas a mano con plumón

/// Contorno rectangular redondeado dibujado con plumón grueso continuo, asimétrico y sin cruces.
struct PlumonCajaForma: Shape {
    let semilla: Int
    var grosor: CGFloat = 3.5
    var radio: CGFloat = 16
    var irregularidad: CGFloat = 1.6

    func path(in rect: CGRect) -> Path {
        guard rect.width > 8, rect.height > 8 else { return Path() }

        var rng = SemillaPlumon(semilla)
        let minLado = min(rect.width, rect.height)
        let radioBase = min(max(radio, grosor * 1.4), minLado * 0.48)
        let empujeEsquina = min(irregularidad * 0.85, minLado * 0.055)

        func radioEsquina() -> CGFloat {
            let factor = rng.rango(0.90, 1.10)
            return min(max(radioBase * factor, grosor * 1.3), minLado * 0.48)
        }

        let rTL = radioEsquina()
        let rTR = radioEsquina()
        let rBR = radioEsquina()
        let rBL = radioEsquina()

        let cTL = CGPoint(x: rect.minX + rTL + rng.rango(-empujeEsquina, empujeEsquina),
                          y: rect.minY + rTL + rng.rango(-empujeEsquina, empujeEsquina))
        let cTR = CGPoint(x: rect.maxX - rTR + rng.rango(-empujeEsquina, empujeEsquina),
                          y: rect.minY + rTR + rng.rango(-empujeEsquina, empujeEsquina))
        let cBR = CGPoint(x: rect.maxX - rBR + rng.rango(-empujeEsquina, empujeEsquina),
                          y: rect.maxY - rBR + rng.rango(-empujeEsquina, empujeEsquina))
        let cBL = CGPoint(x: rect.minX + rBL + rng.rango(-empujeEsquina, empujeEsquina),
                          y: rect.maxY - rBL + rng.rango(-empujeEsquina, empujeEsquina))

        var base: [CGPoint] = []
        base.reserveCapacity(104)

        func agregarArco(centro: CGPoint, r: CGFloat, inicio: CGFloat, fin: CGFloat, pasos: Int = 10) {
            for i in 0..<pasos {
                let t = CGFloat(i) / CGFloat(pasos)
                let ang = inicio + (fin - inicio) * t
                base.append(CGPoint(x: centro.x + cos(ang) * r, y: centro.y + sin(ang) * r))
            }
        }

        func agregarLadoOrganico(de a: CGPoint, a b: CGPoint) {
            let dx = b.x - a.x
            let dy = b.y - a.y
            let largo = max(hypot(dx, dy), 0.01)
            // Normal exterior para recorrido horario en coordenadas SwiftUI (X derecha, Y abajo)
            let nx = dy / largo
            let ny = -dx / largo
            let factorCorto = min(largo / 28, 1.0)
            let escalaLargo = min(max(largo / 150, 1.0), 1.35)
            let pasos = max(16, Int(largo / 16))
            let apex = rng.rango(0.30, 0.70)
            let signoA: CGFloat = rng.unidad() > 0.5 ? 1 : -1
            let signoB: CGFloat = rng.unidad() > 0.5 ? 1 : -1
            let deflexion = signoA * rng.rango(irregularidad * 0.42, irregularidad * 0.78) * factorCorto * escalaLargo
            let cambioDir = signoB * rng.rango(irregularidad * 0.21, irregularidad * 0.39) * factorCorto * escalaLargo

            for i in 0..<pasos {
                let t = CGFloat(i) / CGFloat(pasos)
                let campana = t < apex
                    ? sin((t / max(apex, 0.01)) * .pi * 0.5)
                    : sin(((1 - t) / max(1 - apex, 0.01)) * .pi * 0.5)
                let offset = campana * deflexion + sin(t * .pi) * sin(t * .pi * 2) * cambioDir
                base.append(CGPoint(
                    x: a.x + dx * t + nx * offset,
                    y: a.y + dy * t + ny * offset
                ))
            }
        }

        // Recorrido horario continuo con 4 lados asimétricos independientes entre arcos redondeados
        agregarLadoOrganico(
            de: CGPoint(x: cTL.x, y: cTL.y - rTL),
            a: CGPoint(x: cTR.x, y: cTR.y - rTR)
        )
        agregarArco(centro: cTR, r: rTR, inicio: -.pi / 2, fin: 0)
        agregarLadoOrganico(
            de: CGPoint(x: cTR.x + rTR, y: cTR.y),
            a: CGPoint(x: cBR.x + rBR, y: cBR.y)
        )
        agregarArco(centro: cBR, r: rBR, inicio: 0, fin: .pi / 2)
        agregarLadoOrganico(
            de: CGPoint(x: cBR.x, y: cBR.y + rBR),
            a: CGPoint(x: cBL.x, y: cBL.y + rBL)
        )
        agregarArco(centro: cBL, r: rBL, inicio: .pi / 2, fin: .pi)
        agregarLadoOrganico(
            de: CGPoint(x: cBL.x - rBL, y: cBL.y),
            a: CGPoint(x: cTL.x - rTL, y: cTL.y)
        )
        agregarArco(centro: cTL, r: rTL, inicio: .pi, fin: .pi * 1.5)

        return PlumonTrazoMotor.cintaCerrada(
            puntos: base,
            grosor: grosor,
            variacion: 0.25,
            semilla: semilla,
            frecuenciaA: 3,
            frecuenciaB: 7
        )
    }
}

/// Marco rectangular redondeado con curvatura visible e inflexión suave en lados largos.
struct PlumonMarcoSeccionForma: Shape {
    let semilla: Int
    var grosor: CGFloat = 3.4
    var radio: CGFloat = 18
    var intensidad: CGFloat = 0.75
    var relleno = false

    func path(in rect: CGRect) -> Path {
        guard rect.width > 16, rect.height > 16 else { return Path() }
        var rng = SemillaPlumon(semilla)
        let minLado = min(rect.width, rect.height)
        let radioBase = min(max(radio, grosor * 1.4), minLado * 0.48)
        let empujeEsquina = min(1.5, minLado * 0.04) * intensidad

        func radioEsquina() -> CGFloat {
            min(max(radioBase * rng.rango(0.90, 1.10), grosor * 1.3), minLado * 0.48)
        }

        let rTL = radioEsquina()
        let rTR = radioEsquina()
        let rBR = radioEsquina()
        let rBL = radioEsquina()

        let cTL = CGPoint(x: rect.minX + rTL + rng.rango(-empujeEsquina, empujeEsquina),
                          y: rect.minY + rTL + rng.rango(-empujeEsquina, empujeEsquina))
        let cTR = CGPoint(x: rect.maxX - rTR + rng.rango(-empujeEsquina, empujeEsquina),
                          y: rect.minY + rTR + rng.rango(-empujeEsquina, empujeEsquina))
        let cBR = CGPoint(x: rect.maxX - rBR + rng.rango(-empujeEsquina, empujeEsquina),
                          y: rect.maxY - rBR + rng.rango(-empujeEsquina, empujeEsquina))
        let cBL = CGPoint(x: rect.minX + rBL + rng.rango(-empujeEsquina, empujeEsquina),
                          y: rect.maxY - rBL + rng.rango(-empujeEsquina, empujeEsquina))

        var base: [CGPoint] = []
        base.reserveCapacity(160)

        func agregarArco(centro: CGPoint, r: CGFloat, inicio: CGFloat, fin: CGFloat, pasos: Int = 10) {
            for i in 0..<pasos {
                let t = CGFloat(i) / CGFloat(pasos)
                let ang = inicio + (fin - inicio) * t
                base.append(CGPoint(x: centro.x + cos(ang) * r, y: centro.y + sin(ang) * r))
            }
        }

        func agregarLadoLargo(de a: CGPoint, a b: CGPoint) {
            let dx = b.x - a.x
            let dy = b.y - a.y
            let largo = max(hypot(dx, dy), 0.01)
            let nx = dy / largo
            let ny = -dx / largo
            let pasos = max(20, Int(largo / 14))

            let factorCorto = min(largo / 24, 1.0)
            let escala = min(max(largo / 140, 1.0), 2.6)
            let apex = rng.rango(0.28, 0.72)
            let signoA: CGFloat = rng.unidad() > 0.5 ? 1 : -1
            let signoB: CGFloat = rng.unidad() > 0.5 ? 1 : -1
            let arco = signoA * rng.rango(1.6, 2.2) * escala * factorCorto * intensidad
            let cambioDir = signoB * rng.rango(0.9, 1.4) * escala * factorCorto * intensidad
            let micro = rng.rango(-0.6, 0.6) * escala * factorCorto * intensidad

            for i in 0..<pasos {
                let t = CGFloat(i) / CGFloat(pasos)
                let campana = t < apex
                    ? sin((t / max(apex, 0.01)) * .pi * 0.5)
                    : sin(((1 - t) / max(1 - apex, 0.01)) * .pi * 0.5)
                let envolvente = sin(t * .pi)
                let desplazamiento = campana * arco
                    + envolvente * (sin(t * .pi * 2) * cambioDir + sin(t * .pi * 3) * micro)
                base.append(CGPoint(
                    x: a.x + dx * t + nx * desplazamiento,
                    y: a.y + dy * t + ny * desplazamiento
                ))
            }
        }

        agregarLadoLargo(de: CGPoint(x: cTL.x, y: cTL.y - rTL), a: CGPoint(x: cTR.x, y: cTR.y - rTR))
        agregarArco(centro: cTR, r: rTR, inicio: -.pi / 2, fin: 0)
        agregarLadoLargo(de: CGPoint(x: cTR.x + rTR, y: cTR.y), a: CGPoint(x: cBR.x + rBR, y: cBR.y))
        agregarArco(centro: cBR, r: rBR, inicio: 0, fin: .pi / 2)
        agregarLadoLargo(de: CGPoint(x: cBR.x, y: cBR.y + rBR), a: CGPoint(x: cBL.x, y: cBL.y + rBL))
        agregarArco(centro: cBL, r: rBL, inicio: .pi / 2, fin: .pi)
        agregarLadoLargo(de: CGPoint(x: cBL.x - rBL, y: cBL.y), a: CGPoint(x: cTL.x - rTL, y: cTL.y))
        agregarArco(centro: cTL, r: rTL, inicio: .pi, fin: .pi * 1.5)

        if relleno {
            return Path { perfil in
                perfil.addLines(base)
                perfil.closeSubpath()
            }
        }

        return PlumonTrazoMotor.cintaCerrada(
            puntos: base,
            grosor: grosor,
            variacion: 0.28,
            semilla: semilla,
            frecuenciaA: 5,
            frecuenciaB: 9
        )
    }
}

/// El mismo perfil y la misma presión que los marcos del cronómetro en Android.
private struct PlumonMarcoCronometroForma: Shape {
    let grosor: CGFloat
    let radio: CGFloat

    func path(in rect: CGRect) -> Path {
        let trazo = min(grosor, min(rect.width, rect.height) / 5)
        guard trazo > 0 else { return Path() }

        let caja = rect.insetBy(dx: trazo * 0.9, dy: trazo * 0.9)
        let r = min(radio, caja.width * 0.46, caja.height * 0.46)
        let horizontal = caja.width - 2 * r
        let vertical = caja.height - 2 * r
        let ondaX = min(trazo * 1.65, r / 3, horizontal / 3)
        let ondaY = min(trazo * 1.2, r / 3, vertical / 3)
        let izquierda = caja.minX
        let derecha = caja.maxX
        let arriba = caja.minY
        let abajo = caja.maxY
        let inicioX = izquierda + r
        let finX = derecha - r
        let inicioY = arriba + r
        let finY = abajo - r
        let inicio = CGPoint(x: inicioX, y: arriba + ondaX * 0.4)

        let eje = Path { p in
            p.move(to: inicio)
            p.addCurve(to: CGPoint(x: finX, y: arriba),
                       control1: CGPoint(x: inicioX + horizontal * 0.28, y: arriba + ondaX),
                       control2: CGPoint(x: finX - horizontal * 0.34, y: arriba - ondaX))
            p.addQuadCurve(to: CGPoint(x: derecha, y: inicioY), control: CGPoint(x: derecha, y: arriba))
            p.addCurve(to: CGPoint(x: derecha, y: finY),
                       control1: CGPoint(x: derecha - ondaY, y: inicioY + vertical * 0.36),
                       control2: CGPoint(x: derecha + ondaY, y: finY - vertical * 0.36))
            p.addQuadCurve(to: CGPoint(x: finX, y: abajo), control: CGPoint(x: derecha, y: abajo))
            p.addCurve(to: CGPoint(x: inicioX, y: abajo - ondaX * 0.2),
                       control1: CGPoint(x: finX - horizontal * 0.34, y: abajo - ondaX),
                       control2: CGPoint(x: inicioX + horizontal * 0.38, y: abajo + ondaX))
            p.addQuadCurve(to: CGPoint(x: izquierda, y: finY), control: CGPoint(x: izquierda, y: abajo - ondaX * 0.2))
            p.addCurve(to: CGPoint(x: izquierda, y: inicioY),
                       control1: CGPoint(x: izquierda + ondaY, y: finY - vertical * 0.36),
                       control2: CGPoint(x: izquierda - ondaY, y: inicioY + vertical * 0.36))
            p.addQuadCurve(to: inicio, control: CGPoint(x: izquierda, y: inicio.y))
            p.closeSubpath()
        }
        return contorno(eje, grosor: trazo)
    }

    private func contorno(_ eje: Path, grosor: CGFloat) -> Path {
        var puntos: [CGPoint] = []
        var longitudes: [CGFloat] = []
        var longitud: CGFloat = 0
        Path(eje.cgPath.flattened(threshold: 0.025)).forEach { elemento in
            switch elemento {
            case .move(to: let punto):
                puntos.append(punto)
                longitudes.append(0)
            case .line(to: let punto):
                if let ultimo = puntos.last, ultimo != punto {
                    longitud += hypot(punto.x - ultimo.x, punto.y - ultimo.y)
                    puntos.append(punto)
                    longitudes.append(longitud)
                }
            default:
                break
            }
        }
        guard longitud > 0 else { return Path() }

        let muestras = min(max(Int(longitud / grosor), 48), 192)
        var interior: [CGPoint] = []
        var exterior: [CGPoint] = []
        var tramo = 1
        for i in 0..<muestras {
            let t = CGFloat(i) / CGFloat(muestras)
            let distancia = t * longitud
            while distancia > longitudes[tramo] { tramo += 1 }
            let desde = puntos[tramo - 1]
            let hasta = puntos[tramo]
            let largo = longitudes[tramo] - longitudes[tramo - 1]
            let dx = (hasta.x - desde.x) / largo
            let dy = (hasta.y - desde.y) / largo
            let avance = distancia - longitudes[tramo - 1]
            let x = desde.x + dx * avance
            let y = desde.y + dy * avance
            let presion = 1 + 0.16 * sin(t * .pi * 6 + 0.6) + 0.09 * sin(t * .pi * 10)
            let medio = grosor * 0.5 * presion
            interior.append(CGPoint(x: x - dy * medio, y: y + dx * medio))
            exterior.append(CGPoint(x: x + dy * medio, y: y - dx * medio))
        }

        return Path { tinta in
            tinta.addLines(exterior)
            tinta.closeSubpath()
            tinta.addLines(Array(interior.reversed()))
            tinta.closeSubpath()
        }
    }
}

extension View {
    func marcoCronometroPlumon(color: Color, grosor: CGFloat, radio: CGFloat) -> some View {
        overlay {
            PlumonMarcoCronometroForma(grosor: grosor, radio: radio)
                .fill(color)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// Subrayado hecho en un solo trazo con leve inclinación y curvatura natural.
struct PlumonSubrayadoForma: Shape, Animatable {
    let semilla: Int
    var grosor: CGFloat = 2.8
    var progreso: CGFloat = 1

    var animatableData: CGFloat {
        get { progreso }
        set { progreso = newValue }
    }

    func path(in rect: CGRect) -> Path {
        guard rect.width > 4 else { return Path() }
        var rng = SemillaPlumon(semilla)
        let yBase = rect.midY
        let inicio = CGPoint(x: rect.minX, y: yBase + rng.rango(0.3, 1.2))
        let fin = CGPoint(x: rect.maxX, y: yBase - rng.rango(0.4, 1.5))
        let puntos = PlumonTrazoMotor.muestrearSegmento(
            de: inicio,
            a: fin,
            curvatura: min(1.5, rect.height * 0.35 + 0.9),
            pasos: 18,
            semilla: semilla &+ 7
        )
        return PlumonTrazoMotor.cinta(
            puntos: puntos,
            grosor: grosor,
            variacion: 0.22,
            semilla: semilla,
            progreso: progreso
        )
    }
}

/// Óvalo irregular dibujado en un único trazo continuo, con solapamiento natural al cerrar.
struct PlumonCirculoForma: Shape, Animatable {
    let semilla: Int
    var grosor: CGFloat = 2.8
    var vueltasExtra: CGFloat = 0.08
    var progreso: CGFloat = 1

    var animatableData: CGFloat {
        get { progreso }
        set { progreso = newValue }
    }

    func path(in rect: CGRect) -> Path {
        guard rect.width > 8, rect.height > 8 else { return Path() }
        var rng = SemillaPlumon(semilla)

        let rx = rect.width * 0.5
        let ry = rect.height * 0.5
        let cx = rect.midX + rng.rango(-0.8, 0.8)
        let cy = rect.midY + rng.rango(-0.6, 0.6)
        let inclinacion = rng.rango(-0.045, 0.045)
        let fase1 = rng.rango(0, .pi * 2)
        let fase2 = rng.rango(0, .pi * 2)
        let inicioAngulo: CGFloat = -.pi * 0.70
        let barridoTotal: CGFloat = .pi * 2 * (1.0 + vueltasExtra)

        let pasos = 56
        var puntos: [CGPoint] = []
        puntos.reserveCapacity(pasos + 1)

        for i in 0...pasos {
            let t = CGFloat(i) / CGFloat(pasos)
            let angulo = inicioAngulo + barridoTotal * t
            let wobble = 1.0
                + 0.030 * sin(angulo * 2 + fase1)
                + 0.022 * cos(angulo * 3 + fase2)
            let aperturaCierre = t > 0.90 ? 1.0 + 0.025 * ((t - 0.90) / 0.10) : 1.0
            let lx = cos(angulo) * rx * wobble * aperturaCierre
            let ly = sin(angulo) * ry * wobble * aperturaCierre

            let rotX = lx * cos(inclinacion) - ly * sin(inclinacion)
            let rotY = lx * sin(inclinacion) + ly * cos(inclinacion)
            puntos.append(CGPoint(x: cx + rotX, y: cy + rotY))
        }

        return PlumonTrazoMotor.cinta(
            puntos: puntos,
            grosor: grosor,
            variacion: 0.22,
            semilla: semilla,
            progreso: progreso
        )
    }
}

/// Divisor horizontal o vertical con curvatura garantizada y leve inflexión manual.
struct PlumonLineaForma: Shape {
    let semilla: Int
    var grosor: CGFloat = 1.6
    var vertical: Bool = false
    var curvatura: CGFloat = 1.0

    func path(in rect: CGRect) -> Path {
        let inicio = vertical ? CGPoint(x: rect.midX, y: rect.minY) : CGPoint(x: rect.minX, y: rect.midY)
        let fin = vertical ? CGPoint(x: rect.midX, y: rect.maxY) : CGPoint(x: rect.maxX, y: rect.midY)
        let dx = fin.x - inicio.x
        let dy = fin.y - inicio.y
        let largo = max(hypot(dx, dy), 0.01)
        let nx = -dy / largo
        let ny = dx / largo

        var rng = SemillaPlumon(semilla)
        let signoA: CGFloat = rng.unidad() > 0.5 ? 1 : -1
        let signoB: CGFloat = rng.unidad() > 0.5 ? 1 : -1
        let apex = rng.rango(0.32, 0.68)
        let arco = signoA * rng.rango(curvatura * 0.70, curvatura * 1.15)
        let inflexion = signoB * rng.rango(curvatura * 0.28, curvatura * 0.55)
        let deriva = rng.rango(-curvatura * 0.35, curvatura * 0.35)

        let pasos = 22
        var puntos: [CGPoint] = []
        puntos.reserveCapacity(pasos + 1)

        for i in 0...pasos {
            let t = CGFloat(i) / CGFloat(pasos)
            let campana = t < apex
                ? sin((t / max(apex, 0.01)) * .pi * 0.5)
                : sin(((1 - t) / max(1 - apex, 0.01)) * .pi * 0.5)
            let desplazamiento = campana * arco + sin(t * .pi) * sin(t * .pi * 2) * inflexion + (t - 0.5) * deriva
            puntos.append(CGPoint(
                x: inicio.x + dx * t + nx * desplazamiento,
                y: inicio.y + dy * t + ny * desplazamiento
            ))
        }

        return PlumonTrazoMotor.cinta(puntos: puntos, grosor: grosor, variacion: 0.28, semilla: semilla)
    }
}

/// Divisor corto e irregular con puntas redondeadas para hojas de registro.
struct PlumonDivisorCorto: View {
    let semilla: Int
    var grosor: CGFloat = 2.0

    var body: some View {
        PlumonDivisorTrazo(semilla: semilla, grosor: grosor, corto: true)
    }
}

/// Separador trazado a mano con ligera curva o cambio de dirección, puntas redondeadas y variación orgánica de grosor.
struct PlumonDivisorTrazo: View {
    @Environment(\.plumon) private var paleta
    let semilla: Int
    var grosor: CGFloat = 2.0
    var corto: Bool = false

    var body: some View {
        PlumonDivisorTrazoForma(semilla: semilla, grosor: grosor, corto: corto)
            .fill(paleta.trazoMedio)
            .frame(height: 13)
            .accessibilityHidden(true)
    }
}

private struct PlumonDivisorTrazoForma: Shape {
    let semilla: Int
    var grosor: CGFloat = 2.0
    var corto: Bool = false

    func path(in rect: CGRect) -> Path {
        guard rect.width > 24 else { return Path() }
        var rng = SemillaPlumon(semilla)

        let margenIzq = corto ? rect.width * rng.rango(0.07, 0.14) : rng.rango(5, 11)
        let margenDer = corto ? rect.width * rng.rango(0.11, 0.22) : rng.rango(6, 13)
        let x0 = rect.minX + margenIzq
        let x1 = max(x0 + 16, rect.maxX - margenDer)
        let yMid = rect.midY
        let variante = Int(rng.siguienteUInt64() % 3)

        let pasos = 26
        var puntos: [CGPoint] = []
        puntos.reserveCapacity(pasos + 1)

        switch variante {
        case 0:
            // Arco asimétrico con ápice desplazado y leve deriva en los extremos
            let apex = rng.rango(0.30, 0.70)
            let signo: CGFloat = rng.unidad() > 0.5 ? 1 : -1
            let arco = signo * rng.rango(3.0, 4.1)
            let deriva = (rng.unidad() > 0.5 ? 1 : -1) * rng.rango(1.0, 1.8)
            for i in 0...pasos {
                let t = CGFloat(i) / CGFloat(pasos)
                let campana = t < apex
                    ? sin((t / apex) * .pi * 0.5)
                    : sin(((1 - t) / (1 - apex)) * .pi * 0.5)
                let y = yMid + campana * arco + (t - 0.5) * deriva
                puntos.append(CGPoint(x: x0 + (x1 - x0) * t, y: y))
            }
        case 1:
            // Cambio sutil de dirección (inflexión suave en S)
            let pivote = rng.rango(0.35, 0.65)
            let signo: CGFloat = rng.unidad() > 0.5 ? 1 : -1
            let amplitud = signo * rng.rango(3.0, 4.0)
            for i in 0...pasos {
                let t = CGFloat(i) / CGFloat(pasos)
                let fase = t < pivote
                    ? sin((t / pivote) * .pi) * amplitud * 0.72
                    : -sin(((t - pivote) / (1 - pivote)) * .pi) * amplitud * 0.90
                let y = yMid + fase + (t - 0.5) * (signo * 1.3)
                puntos.append(CGPoint(x: x0 + (x1 - x0) * t, y: y))
            }
        default:
            // Trazo libre ligeramente inclinado con curvatura orgánica garantizada
            let signo: CGFloat = rng.unidad() > 0.5 ? 1 : -1
            let yIni = yMid - signo * rng.rango(1.6, 2.4)
            let yFin = yMid + signo * rng.rango(1.6, 2.4)
            let arco = -signo * rng.rango(2.6, 3.6)
            let micro = signo * rng.rango(0.9, 1.5)
            for i in 0...pasos {
                let t = CGFloat(i) / CGFloat(pasos)
                let y = yIni + (yFin - yIni) * t + sin(t * .pi) * arco + sin(t * .pi * 2) * micro
                puntos.append(CGPoint(x: x0 + (x1 - x0) * t, y: y))
            }
        }

        return PlumonTrazoMotor.cinta(puntos: puntos, grosor: grosor, variacion: 0.30, semilla: semilla)
    }
}

/// Marca de verificación trazada con plumón con pulso manual asimétrico.
struct PlumonCheckForma: Shape {
    let semilla: Int
    var grosor: CGFloat = 2.8

    func path(in rect: CGRect) -> Path {
        var rng = SemillaPlumon(semilla)
        let p0 = CGPoint(x: rect.minX + rect.width * rng.rango(0.10, 0.18),
                         y: rect.minY + rect.height * rng.rango(0.50, 0.60))
        let p1 = CGPoint(x: rect.minX + rect.width * rng.rango(0.39, 0.46),
                         y: rect.minY + rect.height * rng.rango(0.80, 0.88))
        let p2 = CGPoint(x: rect.minX + rect.width * rng.rango(0.84, 0.93),
                         y: rect.minY + rect.height * rng.rango(0.14, 0.23))

        let tramo1 = PlumonTrazoMotor.muestrearSegmento(de: p0, a: p1, curvatura: 1.1, pasos: 10, semilla: semilla &+ 3)
        let tramo2 = PlumonTrazoMotor.muestrearSegmento(de: p1, a: p2, curvatura: 1.6, pasos: 14, semilla: semilla &+ 9)
        return PlumonTrazoMotor.cinta(puntos: tramo1 + tramo2.dropFirst(), grosor: grosor, variacion: 0.26, semilla: semilla)
    }
}

/// Estrella de 5 puntas trazada a mano con ligera inclinación, brazos curvos y rebase natural al cerrar.
struct PlumonEstrellaForma: Shape {
    let semilla: Int
    var grosor: CGFloat = 2.0

    func path(in rect: CGRect) -> Path {
        let lado = min(rect.width, rect.height)
        guard lado > 4 else { return Path() }
        var rng = SemillaPlumon(semilla)
        let cx = rect.midX
        let cy = rect.midY
        let r = lado * 0.46
        let inclinacion = rng.rango(-0.14, 0.14)
        let orden = [0, 2, 4, 1, 3, 0]

        let vertices: [CGPoint] = (0..<5).map { i in
            let ang = -.pi / 2 + inclinacion + CGFloat(i) * (.pi * 2 / 5) + rng.rango(-0.07, 0.07)
            let rad = r * rng.rango(0.84, 1.12)
            return CGPoint(x: cx + cos(ang) * rad, y: cy + sin(ang) * rad)
        }

        var puntos: [CGPoint] = []
        for idx in 0..<(orden.count - 1) {
            let a = vertices[orden[idx]]
            var b = vertices[orden[idx + 1]]
            if idx == orden.count - 2 {
                let dx = b.x - a.x
                let dy = b.y - a.y
                let len = max(hypot(dx, dy), 0.01)
                b = CGPoint(x: b.x + (dx / len) * (lado * 0.08), y: b.y + (dy / len) * (lado * 0.08))
            }
            let seg = PlumonTrazoMotor.muestrearSegmento(
                de: a,
                a: b,
                curvatura: 0.9,
                pasos: 7,
                semilla: semilla &+ idx * 17
            )
            if idx == 0 {
                puntos.append(contentsOf: seg)
            } else {
                puntos.append(contentsOf: seg.dropFirst())
            }
        }
        return PlumonTrazoMotor.cinta(puntos: puntos, grosor: grosor, variacion: 0.22, semilla: semilla)
    }
}

/// Punto de tinta de marcador ligeramente irregular para gráficas.
struct PlumonPuntoTinta: Shape {
    let semilla: Int

    private static let tablaVertices: [(cosAng: CGFloat, sinAng: CGFloat, sin3Ang: CGFloat, cos3Ang: CGFloat)] = {
        let pasos = 16
        return (0..<pasos).map { i in
            let ang = CGFloat(i) / CGFloat(pasos) * .pi * 2
            return (cos(ang), sin(ang), sin(ang * 3), cos(ang * 3))
        }
    }()

    func path(in rect: CGRect) -> Path {
        var path = Path()
        Self.agregar(en: &path, en: rect, semilla: semilla)
        return path
    }

    static func agregar(en path: inout Path, en rect: CGRect, semilla: Int) {
        guard rect.width > 2, rect.height > 2 else { return }
        var rng = SemillaPlumon(semilla)
        let cx = rect.midX
        let cy = rect.midY
        let rx = rect.width * 0.5
        let ry = rect.height * 0.5
        let fase = rng.rango(0, .pi * 2)
        let cosFase = cos(fase)
        let sinFase = sin(fase)
        for (i, v) in tablaVertices.enumerated() {
            let sin3 = v.sin3Ang * cosFase + v.cos3Ang * sinFase
            let factor = 1.0 + 0.07 * sin3
            let p = CGPoint(x: cx + v.cosAng * rx * factor, y: cy + v.sinAng * ry * factor)
            if i == 0 {
                path.move(to: p)
            } else {
                path.addLine(to: p)
            }
        }
        path.closeSubpath()
    }
}

/// Serie continua dibujada con plumón manteniendo exactamente las coordenadas de cada dato.
struct PlumonCurvaGraficaForma: Shape {
    let puntos: [CGPoint]
    let semilla: Int
    var grosor: CGFloat = 3.1

    func path(in rect: CGRect) -> Path {
        guard puntos.count >= 2 else { return Path() }
        var muestreados: [CGPoint] = []
        muestreados.reserveCapacity((puntos.count - 1) * 6 + 1)

        for i in 0..<(puntos.count - 1) {
            PlumonTrazoMotor.agregarSegmentoMuestreado(
                en: &muestreados,
                de: puntos[i],
                a: puntos[i + 1],
                curvatura: 1.35,
                pasos: 6,
                semilla: semilla &+ i * 19,
                omitirPrimero: i > 0
            )
        }
        return PlumonTrazoMotor.cinta(
            puntos: muestreados,
            grosor: grosor,
            variacion: 0.18,
            semilla: semilla
        )
    }
}

/// Pequeña marca en cruz (tache) hecha a mano para DNF o estados negativos.
struct PlumonTacheForma: Shape {
    let semilla: Int
    var grosor: CGFloat = 2.0

    func path(in rect: CGRect) -> Path {
        let a1 = CGPoint(x: rect.minX + rect.width * 0.18, y: rect.minY + rect.height * 0.18)
        let b1 = CGPoint(x: rect.maxX - rect.width * 0.18, y: rect.maxY - rect.height * 0.18)
        let a2 = CGPoint(x: rect.maxX - rect.width * 0.18, y: rect.minY + rect.height * 0.18)
        let b2 = CGPoint(x: rect.minX + rect.width * 0.18, y: rect.maxY - rect.height * 0.18)

        var path = Path()
        let t1 = PlumonTrazoMotor.muestrearSegmento(de: a1, a: b1, curvatura: 0.6, pasos: 8, semilla: semilla &+ 5)
        let t2 = PlumonTrazoMotor.muestrearSegmento(de: a2, a: b2, curvatura: 0.6, pasos: 8, semilla: semilla &+ 17)
        path.addPath(PlumonTrazoMotor.cinta(puntos: t1, grosor: grosor, variacion: 0.18, semilla: semilla &+ 5))
        path.addPath(PlumonTrazoMotor.cinta(puntos: t2, grosor: grosor, variacion: 0.18, semilla: semilla &+ 17))
        return path
    }
}

// MARK: - Modificadores y botones de Plumón

extension View {
    func bordePlumon(
        color: Color? = nil,
        semilla: Int,
        grosor: CGFloat = 3.5,
        radio: CGFloat = 16,
        irregularidad: CGFloat = 1.6
    ) -> some View {
        modifier(BordePlumonModifier(
            color: color,
            semilla: semilla,
            grosor: grosor,
            radio: radio,
            irregularidad: irregularidad
        ))
    }
    func marcoPlumon(
        color: Color? = nil,
        semilla: Int = 11,
        grosor: CGFloat = 3.4,
        radio: CGFloat = 18,
        intensidad: CGFloat = 0.75
    ) -> some View {
        modifier(MarcoPlumonModifier(
            color: color,
            semilla: semilla,
            grosor: grosor,
            radio: radio,
            intensidad: intensidad
        ))
    }
}

private struct MarcoPlumonModifier: ViewModifier {
    @Environment(\.plumon) private var paleta
    let color: Color?
    let semilla: Int
    let grosor: CGFloat
    let radio: CGFloat
    let intensidad: CGFloat

    func body(content: Content) -> some View {
        content
            .overlay {
                PlumonMarcoSeccionForma(
                    semilla: semilla,
                    grosor: grosor,
                    radio: radio,
                    intensidad: intensidad
                )
                .fill(color ?? paleta.tinta)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
    }
}

private struct BordePlumonModifier: ViewModifier {
    @Environment(\.plumon) private var paleta
    let color: Color?
    let semilla: Int
    let grosor: CGFloat
    let radio: CGFloat
    let irregularidad: CGFloat

    func body(content: Content) -> some View {
        content
            .overlay {
                PlumonCajaForma(
                    semilla: semilla,
                    grosor: grosor,
                    radio: radio,
                    irregularidad: irregularidad
                )
                .fill(color ?? paleta.tinta)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
    }
}

struct IconoBotonPlumon: View {
    @Environment(\.plumon) private var paleta
    @Environment(\.isEnabled) private var habilitado

    let titulo: LocalizedStringKey
    let icono: String
    var colorAcento: Color? = nil
    var semilla: Int = 11
    let accion: () -> Void

    var body: some View {
        let colorTrazo = habilitado ? (colorAcento ?? paleta.tinta) : paleta.terciario

        Button(action: accion) {
            Image(systemName: icono)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(colorTrazo)
                .frame(width: 42, height: 42)
                .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay {
                    PlumonCajaForma(semilla: semilla, grosor: 3.1, radio: 11, irregularidad: 1.7)
                        .fill(colorTrazo)
                        .allowsHitTesting(false)
                }
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(habilitado ? 1 : 0.45)
        .accessibilityLabel(titulo)
    }
}

private struct EscalaPanelAjustesKey: EnvironmentKey { static let defaultValue: CGFloat = 1 }
extension EnvironmentValues {
    var escalaPanelAjustes: CGFloat {
        get { self[EscalaPanelAjustesKey.self] }
        set { self[EscalaPanelAjustesKey.self] = newValue }
    }
}

struct BotonPlumon: ButtonStyle {
    @Environment(\.escalaPanelAjustes) private var escalaTexto
    @ScaledMetric(relativeTo: .subheadline) private var tamanoTexto: CGFloat = 15
    @Environment(\.plumon) private var paleta
    @Environment(\.isEnabled) private var habilitado
    var color: Color? = nil
    var semilla: Int = 31

    func makeBody(configuration: Configuration) -> some View {
        let trazo = habilitado ? (color ?? paleta.tinta) : paleta.trazoMedio
        let texto = habilitado ? (color ?? paleta.tinta) : paleta.secundario

        configuration.label
            .font(.system(size: tamanoTexto * escalaTexto, weight: .bold))
            .foregroundStyle(texto)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                PlumonCajaForma(semilla: semilla, grosor: 3.1, radio: 12, irregularidad: 2.0)
                    .fill(trazo)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
            .opacity(habilitado && configuration.isPressed ? 0.68 : 1)
            .animarMovimiento(configuration.isPressed ? .pulsacion : .liberacion, valor: configuration.isPressed)
    }
}

// MARK: - Semilla estable por UUID y contenedores compartidos

func semillaPlumonEstable(_ id: UUID, salto: Int = 0) -> Int {
    var hash: UInt64 = 0xCBF2_9CE4_8422_2325
    withUnsafeBytes(of: id.uuid) { bytes in
        for b in bytes {
            hash ^= UInt64(b)
            hash &*= 0x0100_0000_01B3
        }
    }
    hash ^= UInt64(bitPattern: Int64(salto)) &* 0x9E37_79B9_7F4A_7C15
    return Int(truncatingIfNeeded: hash)
}

func semillaPlumonEstable(_ texto: String, salto: Int = 0) -> Int {
    var hash: UInt64 = 0xCBF2_9CE4_8422_2325
    for b in texto.utf8 {
        hash ^= UInt64(b)
        hash &*= 0x0100_0000_01B3
    }
    hash ^= UInt64(bitPattern: Int64(salto)) &* 0x9E37_79B9_7F4A_7C15
    return Int(truncatingIfNeeded: hash)
}

struct PlumonPantalla<Contenido: View>: View {
    @Environment(\.plumon) private var paleta
    var margenSuperior: CGFloat = 8
    var separacion: CGFloat = 18
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: separacion, content: contenido)
                .padding(.horizontal, 18)
                .padding(.top, margenSuperior)
                .padding(.bottom, 24)
        }
        .background(paleta.fondo.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
    }
}

struct PlumonPanel<Accesorios: View, Contenido: View>: View {
    @Environment(\.escalaPanelAjustes) private var escalaTexto
    @ScaledMetric(relativeTo: .title2) private var tamanoTitulo: CGFloat = 22
    @Environment(\.plumon) private var paleta
    @Environment(\.dismiss) private var cerrar

    let titulo: LocalizedStringKey?
    var alturaContenido: Binding<CGFloat>? = nil
    var margenSuperior: CGFloat = 18
    var margenInferior: CGFloat = 24
    var muestraCerrar = true
    @ViewBuilder var accesorios: () -> Accesorios
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let titulo {
                    HStack(alignment: .center, spacing: 10) {
                        Text(titulo)
                            .font(.system(size: tamanoTitulo * escalaTexto, weight: .bold, design: .rounded))
                            .foregroundStyle(paleta.tinta)
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 4)
                        accesorios()
                        if muestraCerrar {
                            IconoBotonPlumon(titulo: "Cerrar", icono: "xmark", semilla: 99) { cerrar() }
                        }
                    }
                }
                contenido()
            }
            .padding(.horizontal, 18)
            .padding(.top, margenSuperior)
            .padding(.bottom, margenInferior)
            .background {
                if let alturaContenido {
                    Color.clear.onGeometryChange(for: CGFloat.self) { geo in
                        geo.size.height.rounded(.up)
                    } action: { altura in
                        alturaContenido.wrappedValue = altura
                    }
                }
            }
        }
        .background(paleta.fondo.ignoresSafeArea())
        .foregroundStyle(paleta.tinta)
        .tint(paleta.azul)
        .entradaPanelMovimiento()
        .presentationBackground(paleta.fondo)
    }
}

extension PlumonPanel where Accesorios == EmptyView {
    init(
        titulo: LocalizedStringKey?,
        alturaContenido: Binding<CGFloat>? = nil,
        margenSuperior: CGFloat = 18,
        margenInferior: CGFloat = 24,
        @ViewBuilder contenido: @escaping () -> Contenido
    ) {
        self.init(
            titulo: titulo,
            alturaContenido: alturaContenido,
            margenSuperior: margenSuperior,
            margenInferior: margenInferior,
            accesorios: { EmptyView() },
            contenido: contenido
        )
    }
}

struct PlumonEncabezado<Acciones: View>: View {
    @Environment(\.plumon) private var paleta
    let titulo: LocalizedStringKey
    var contador: Int? = nil
    @ViewBuilder var acciones: () -> Acciones

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                PlumonLineaForma(semilla: 17, grosor: 3.4, vertical: true)
                    .fill(paleta.azul)
                    .frame(width: 6, height: 28)
                    .accessibilityHidden(true)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(titulo)
                        .font(PlumonTipografia.titulo(.largeTitle, peso: .bold))
                        .foregroundStyle(paleta.tinta)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .accessibilityAddTraits(.isHeader)

                    if let contador {
                        Text(contador, format: .number)
                            .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                            .monospacedDigit()
                            .foregroundStyle(paleta.azul)
                            .accessibilityLabel("Total: \(contador)")
                    }
                }
            }

            Spacer(minLength: 4)
            acciones()
        }
    }
}

struct PlumonSeccion<Contenido: View>: View {
    @Environment(\.plumon) private var paleta
    let titulo: LocalizedStringKey?
    var semilla: Int = 101
    var paddingInterno: CGFloat = 14
    var conEstrella: Bool = false
    var intensidadMarco: CGFloat = 0.75
    var tamanoTitulo: CGFloat? = nil
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let titulo {
                HStack(spacing: 6) {
                    if conEstrella {
                        PlumonEstrellaForma(semilla: semilla &+ 5, grosor: 1.5)
                            .fill(paleta.amarillo)
                            .frame(width: 12, height: 12)
                            .accessibilityHidden(true)
                    }
                    Text(titulo)
                        .font(tamanoTitulo.map { .system(size: $0, weight: .bold) } ?? PlumonTipografia.etiqueta(.subheadline, peso: .bold))
                        .foregroundStyle(paleta.tinta)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.horizontal, 2)
            }

            VStack(alignment: .leading, spacing: paddingInterno == 0 ? 0 : 12, content: contenido)
                .padding(paddingInterno)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .marcoPlumon(color: paleta.tinta, semilla: semilla, grosor: 3.4, radio: 18, intensidad: intensidadMarco)
        }
    }
}

struct InsigniaPenalizacionPlumon: View {
    let penalizacion: PenalizacionTiempo
    @Environment(\.plumon) private var paleta

    var body: some View {
        switch penalizacion {
        case .ninguna:
            EmptyView()
        case .masDos:
            VStack(spacing: 1) {
                Text("+2")
                    .font(PlumonTipografia.etiqueta(.caption2, peso: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(paleta.amarilloTexto)
                PlumonSubrayadoForma(semilla: 601, grosor: 2.0)
                    .fill(paleta.amarillo)
                    .frame(width: 18, height: 3)
            }
            .lineLimit(1)
            .fixedSize()
            .accessibilityLabel(LocalizedStringKey(penalizacion.titulo))
        case .dnf:
            HStack(spacing: 3) {
                PlumonTacheForma(semilla: 603, grosor: 1.7)
                    .fill(paleta.rojo)
                    .frame(width: 9, height: 9)
                Text("DNF")
                    .font(PlumonTipografia.etiqueta(.caption2, peso: .heavy))
                    .foregroundStyle(paleta.rojo)
            }
            .lineLimit(1)
            .fixedSize()
            .accessibilityLabel(LocalizedStringKey(penalizacion.titulo))
        }
    }
}

struct VacioPlumon: View {
    @Environment(\.plumon) private var paleta
    let icono: String
    let titulo: LocalizedStringKey
    let mensaje: LocalizedStringKey
    var semilla: Int = 811

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icono)
                .font(.title2.weight(.semibold))
                .foregroundStyle(paleta.azul)
                .accessibilityHidden(true)
            Text(titulo)
                .font(PlumonTipografia.titulo(.title3, peso: .bold))
                .foregroundStyle(paleta.tinta)
            Text(mensaje)
                .font(PlumonTipografia.etiqueta(.subheadline, peso: .regular))
                .foregroundStyle(paleta.secundario)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .bordePlumon(color: paleta.tinta, semilla: semilla, grosor: 3.4, radio: 18, irregularidad: 1.5)
    }
}

struct PlumonConfirmacion: View {
    @Environment(\.plumon) private var paleta
    @Environment(\.dismiss) private var cerrar

    let titulo: LocalizedStringKey
    let mensaje: LocalizedStringKey
    let accionTitulo: LocalizedStringKey
    let accion: () -> Void

    var body: some View {
        PlumonPanel(titulo: titulo) {
            Text(mensaje)
                .font(PlumonTipografia.etiqueta(.body, peso: .regular))
                .foregroundStyle(paleta.secundario)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                Button("Cancelar") { cerrar() }
                    .buttonStyle(BotonPlumon(color: paleta.tinta, semilla: 881))
                    .frame(maxWidth: .infinity)

                Button(accionTitulo, role: .destructive) {
                    accion()
                    cerrar()
                }
                .buttonStyle(BotonPlumon(color: paleta.rojo, semilla: 883))
                .frame(maxWidth: .infinity)
            }
        }
        .presentationDetents([.height(230), .medium])
        .presentationDragIndicator(.visible)
    }
}

struct InterruptorPlumon: ToggleStyle {
    var tamanoTexto: CGFloat? = nil
    @Environment(\.plumon) private var paleta

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 10) {
                configuration.label
                    .font(tamanoTexto.map { .system(size: $0, weight: .semibold) } ?? PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                    .foregroundStyle(paleta.tinta)
                Spacer(minLength: 8)
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    PlumonCajaForma(semilla: 861, grosor: 2.3, radio: 13, irregularidad: 1.5)
                        .fill(configuration.isOn ? paleta.azul : paleta.tinta)

                    PlumonPuntoTinta(semilla: 863)
                        .fill(configuration.isOn ? paleta.azul : paleta.secundario)
                        .frame(width: 14, height: 14)
                        .padding(.horizontal, 6)
                }
                .frame(width: 48, height: 26)
                .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(.switch)
        }
    }
}
