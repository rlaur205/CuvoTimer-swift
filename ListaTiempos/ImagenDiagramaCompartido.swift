import UIKit

/// Convierte la captura de WebKit a RGBA sRGB sin perder la transparencia entre las caras.
struct ImagenDiagramaCompartido {
    private let contexto: CGContext
    private let pixeles: UnsafeMutablePointer<UInt8>
    private let alphaMaximo: UInt8
    let ancho: Int
    let alto: Int

    init?(_ original: UIImage) {
        guard let imagen = original.cgImage else { return nil }
        let escala = min(1, 1100.0 / Double(max(imagen.width, imagen.height)))
        let ancho = max(1, Int(Double(imagen.width) * escala))
        let alto = max(1, Int(Double(imagen.height) * escala))
        guard let espacio = CGColorSpace(name: CGColorSpace.sRGB),
              let contexto = CGContext(
                data: nil, width: ancho, height: alto, bitsPerComponent: 8, bytesPerRow: ancho * 4,
                space: espacio,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
              ),
              let pixeles = contexto.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        contexto.draw(imagen, in: CGRect(x: 0, y: 0, width: ancho, height: alto))
        var maximo: UInt8 = 0
        for i in stride(from: 3, to: ancho * alto * 4, by: 4) {
            maximo = max(maximo, pixeles[i])
        }
        guard maximo > 4 else { return nil }
        self.contexto = contexto
        self.pixeles = pixeles
        self.alphaMaximo = maximo
        self.ancho = ancho
        self.alto = alto
    }

    func contieneTinta(x: Int, y: Int) -> Bool {
        pixeles[(y * ancho + x) * 4 + 3] > alphaMaximo / 2
    }

    func color(x: Int, y: Int) -> (Int, Int, Int)? {
        let i = (y * ancho + x) * 4
        let a = Int(pixeles[i + 3])
        guard a > alphaMaximo / 2 else { return nil }
        return (Int(pixeles[i]) * 255 / a, Int(pixeles[i + 1]) * 255 / a, Int(pixeles[i + 2]) * 255 / a)
    }

    /// Unifica las capturas que WebKit entrega con una opacidad global baja.
    func imagen(opacidad: Int) -> UIImage? {
        guard (0...255).contains(opacidad),
              let espacio = contexto.colorSpace,
              let original = contexto.makeImage(),
              let copia = CGContext(
                data: nil, width: ancho, height: alto, bitsPerComponent: 8, bytesPerRow: ancho * 4,
                space: espacio, bitmapInfo: contexto.bitmapInfo.rawValue
              ),
              let salida = copia.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        copia.draw(original, in: CGRect(x: 0, y: 0, width: ancho, height: alto))
        for i in 0..<(ancho * alto * 4) {
            salida[i] = UInt8(min(255, Int(salida[i]) * opacidad / Int(alphaMaximo)))
        }
        return copia.makeImage().map { UIImage(cgImage: $0) }
    }
}
