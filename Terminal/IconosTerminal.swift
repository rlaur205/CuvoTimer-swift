import SwiftUI

/// Trazos del catálogo AppIcons de CuvoTimer para Android.
enum IconoTerminal: String, CaseIterable {
    case stopwatch
    case navigationTray
    case chartBar
    case navigationArchive
    case ajustesSala
    case navigationSettings
    case trophy
    case trash
    case cubeDiagram
    case sortArrows
    case back
    case chevronRight
    case plus
    case check
    case close
    case listBullets
    case grid
    case folder
    case share
    case user
    case users
    case globe
    case flagCheckered
    case clockHistory
    case sun
    case moon
    case systemAppearance
    case arrowUpRight
    case eyeOff
    case document

    init?(sistema: String) {
        switch sistema {
        case "stopwatch": self = .stopwatch
        case "tray": self = .navigationTray
        case "chart.bar.xaxis", "chart.bar": self = .chartBar
        case "archivebox": self = .navigationArchive
        case "gearshape": self = .navigationSettings
        case "slider.horizontal.3": self = .ajustesSala
        case "trophy", "trophy.fill": self = .trophy
        case "trash": self = .trash
        case "cube.transparent": self = .cubeDiagram
        case "arrow.up.arrow.down": self = .sortArrows
        case "chevron.left": self = .back
        case "chevron.right": self = .chevronRight
        case "plus": self = .plus
        case "checkmark": self = .check
        case "xmark": self = .close
        case "list.bullet": self = .listBullets
        case "square.grid.2x2": self = .grid
        case "folder": self = .folder
        case "square.and.arrow.up": self = .share
        case "person.crop.circle": self = .user
        case "person.2", "person.2.fill": self = .users
        case "globe": self = .globe
        case "flag.checkered": self = .flagCheckered
        case "clock.arrow.circlepath": self = .clockHistory
        case "sun.horizon.fill": self = .sun
        case "moon.stars.fill": self = .moon
        case "circle.lefthalf.filled": self = .systemAppearance
        case "arrow.up.right": self = .arrowUpRight
        case "eye.slash": self = .eyeOff
        case "doc.text": self = .document
        default: return nil
        }
    }

    var ancho: CGFloat {
        switch self {
        case .navigationTray, .navigationArchive, .back, .chevronRight: 2
        case .navigationSettings: 1.8
        case .plus, .check, .listBullets: 2.1
        case .close: 2.3
        case .user, .grid: 1.9
        case .folder: 2
        case .arrowUpRight: 2.2
        default: 1.85
        }
    }

    var trayectoria: Path {
        var p = Path()
        switch self {
        case .stopwatch:
            p.move(to: CGPoint(x: 9.5, y: 2.5))
            p.addLine(to: CGPoint(x: 14.5, y: 2.5))
            p.move(to: CGPoint(x: 12, y: 2.5))
            p.addLine(to: CGPoint(x: 12, y: 5.5))
            p.move(to: CGPoint(x: 18.5, y: 6.5))
            p.addLine(to: CGPoint(x: 20, y: 5))
            p.move(to: CGPoint(x: 12, y: 5.5))
            arco(&p, radio: 8, largo: true, positivo: true, hasta: CGPoint(x: 11.99, y: 5.5))
            p.closeSubpath()
            p.move(to: CGPoint(x: 12, y: 13.5))
            p.addLine(to: CGPoint(x: 15.2, y: 10.3))
        case .navigationTray:
            p.move(to: CGPoint(x: 4, y: 6))
            p.addLine(to: CGPoint(x: 20, y: 6))
            p.addLine(to: CGPoint(x: 21, y: 16))
            p.addLine(to: CGPoint(x: 19, y: 19))
            p.addLine(to: CGPoint(x: 5, y: 19))
            p.addLine(to: CGPoint(x: 3, y: 16))
            p.closeSubpath()
            p.move(to: CGPoint(x: 3.5, y: 14))
            p.addLine(to: CGPoint(x: 8, y: 14))
            p.addLine(to: CGPoint(x: 9.5, y: 16))
            p.addLine(to: CGPoint(x: 14.5, y: 16))
            p.addLine(to: CGPoint(x: 16, y: 14))
            p.addLine(to: CGPoint(x: 20.5, y: 14))
        case .chartBar:
            p.move(to: CGPoint(x: 4, y: 20))
            p.addLine(to: CGPoint(x: 20, y: 20))
            p.move(to: CGPoint(x: 6.5, y: 20))
            p.addLine(to: CGPoint(x: 6.5, y: 13.5))
            p.move(to: CGPoint(x: 12, y: 20))
            p.addLine(to: CGPoint(x: 12, y: 6))
            p.move(to: CGPoint(x: 17.5, y: 20))
            p.addLine(to: CGPoint(x: 17.5, y: 10))
        case .navigationArchive:
            p.move(to: CGPoint(x: 4, y: 4))
            p.addLine(to: CGPoint(x: 20, y: 4))
            p.addLine(to: CGPoint(x: 20, y: 8))
            p.addLine(to: CGPoint(x: 4, y: 8))
            p.closeSubpath()
            p.move(to: CGPoint(x: 6, y: 8))
            p.addLine(to: CGPoint(x: 6, y: 20))
            p.addLine(to: CGPoint(x: 18, y: 20))
            p.addLine(to: CGPoint(x: 18, y: 8))
            p.move(to: CGPoint(x: 10, y: 12))
            p.addLine(to: CGPoint(x: 14, y: 12))
        case .ajustesSala:
            for y in [7.0, 12.0, 17.0] {
                p.move(to: CGPoint(x: 4, y: y))
                p.addLine(to: CGPoint(x: 20, y: y))
            }
            for (x, y) in [(9.0, 7.0), (15.5, 12.0), (10.5, 17.0)] {
                p.move(to: CGPoint(x: x, y: y - 2))
                p.addLine(to: CGPoint(x: x, y: y + 2))
            }
        case .navigationSettings:
            p.move(to: CGPoint(x: 10, y: 3))
            p.addLine(to: CGPoint(x: 14, y: 3))
            p.addLine(to: CGPoint(x: 14.6, y: 5.3))
            p.addLine(to: CGPoint(x: 16.3, y: 6.3))
            p.addLine(to: CGPoint(x: 18.6, y: 5.7))
            p.addLine(to: CGPoint(x: 20.6, y: 9.2))
            p.addLine(to: CGPoint(x: 18.9, y: 10.9))
            p.addLine(to: CGPoint(x: 18.9, y: 13.1))
            p.addLine(to: CGPoint(x: 20.6, y: 14.8))
            p.addLine(to: CGPoint(x: 18.6, y: 18.3))
            p.addLine(to: CGPoint(x: 16.3, y: 17.7))
            p.addLine(to: CGPoint(x: 14.6, y: 18.7))
            p.addLine(to: CGPoint(x: 14, y: 21))
            p.addLine(to: CGPoint(x: 10, y: 21))
            p.addLine(to: CGPoint(x: 9.4, y: 18.7))
            p.addLine(to: CGPoint(x: 7.7, y: 17.7))
            p.addLine(to: CGPoint(x: 5.4, y: 18.3))
            p.addLine(to: CGPoint(x: 3.4, y: 14.8))
            p.addLine(to: CGPoint(x: 5.1, y: 13.1))
            p.addLine(to: CGPoint(x: 5.1, y: 10.9))
            p.addLine(to: CGPoint(x: 3.4, y: 9.2))
            p.addLine(to: CGPoint(x: 5.4, y: 5.7))
            p.addLine(to: CGPoint(x: 7.7, y: 6.3))
            p.addLine(to: CGPoint(x: 9.4, y: 5.3))
            p.closeSubpath()
            p.move(to: CGPoint(x: 12, y: 9))
            arco(&p, radio: 3, largo: true, positivo: true, hasta: CGPoint(x: 11.99, y: 9))
            p.closeSubpath()
        case .trophy:
            p.move(to: CGPoint(x: 7, y: 4.5))
            p.addLine(to: CGPoint(x: 17, y: 4.5))
            p.addLine(to: CGPoint(x: 16, y: 11))
            p.addQuadCurve(to: CGPoint(x: 12, y: 14.5), control: CGPoint(x: 15.5, y: 14.5))
            p.addQuadCurve(to: CGPoint(x: 8, y: 11), control: CGPoint(x: 8.5, y: 14.5))
            p.closeSubpath()
            p.move(to: CGPoint(x: 12, y: 14.5))
            p.addLine(to: CGPoint(x: 12, y: 19.5))
            p.move(to: CGPoint(x: 8.5, y: 19.5))
            p.addLine(to: CGPoint(x: 15.5, y: 19.5))
            p.move(to: CGPoint(x: 7, y: 6.5))
            p.addLine(to: CGPoint(x: 4.2, y: 6.5))
            p.addLine(to: CGPoint(x: 4.2, y: 9))
            p.addQuadCurve(to: CGPoint(x: 7.6, y: 11.2), control: CGPoint(x: 4.2, y: 11.2))
            p.move(to: CGPoint(x: 17, y: 6.5))
            p.addLine(to: CGPoint(x: 19.8, y: 6.5))
            p.addLine(to: CGPoint(x: 19.8, y: 9))
            p.addQuadCurve(to: CGPoint(x: 16.4, y: 11.2), control: CGPoint(x: 19.8, y: 11.2))
        case .users:
            p.addEllipse(in: CGRect(x: 5.5, y: 4.5, width: 7, height: 7))
            p.move(to: CGPoint(x: 2.5, y: 19))
            p.addLine(to: CGPoint(x: 2.5, y: 17.5))
            p.addCurve(to: CGPoint(x: 9, y: 13), control1: CGPoint(x: 2.5, y: 14.2), control2: CGPoint(x: 5.2, y: 13))
            p.addCurve(to: CGPoint(x: 15.5, y: 17.5), control1: CGPoint(x: 12.8, y: 13), control2: CGPoint(x: 15.5, y: 14.2))
            p.addLine(to: CGPoint(x: 15.5, y: 19))
            p.move(to: CGPoint(x: 15.5, y: 5.2))
            p.addCurve(to: CGPoint(x: 16.2, y: 11.2), control1: CGPoint(x: 19.5, y: 5.2), control2: CGPoint(x: 19.5, y: 10.7))
            p.move(to: CGPoint(x: 18, y: 13.8))
            p.addCurve(to: CGPoint(x: 21.5, y: 18.5), control1: CGPoint(x: 20.5, y: 14.3), control2: CGPoint(x: 21.5, y: 16))
        case .globe:
            p.addEllipse(in: CGRect(x: 3.5, y: 3.5, width: 17, height: 17))
            p.addEllipse(in: CGRect(x: 8.2, y: 3.5, width: 7.6, height: 17))
            p.move(to: CGPoint(x: 4, y: 12))
            p.addLine(to: CGPoint(x: 20, y: 12))
            p.move(to: CGPoint(x: 5.4, y: 8))
            p.addLine(to: CGPoint(x: 18.6, y: 8))
            p.move(to: CGPoint(x: 5.4, y: 16))
            p.addLine(to: CGPoint(x: 18.6, y: 16))
        case .flagCheckered:
            p.move(to: CGPoint(x: 5.5, y: 20))
            p.addLine(to: CGPoint(x: 5.5, y: 4.5))
            p.addRect(CGRect(x: 5.5, y: 4.5, width: 13.5, height: 9.5))
            p.move(to: CGPoint(x: 10, y: 4.5))
            p.addLine(to: CGPoint(x: 10, y: 14))
            p.move(to: CGPoint(x: 14.5, y: 4.5))
            p.addLine(to: CGPoint(x: 14.5, y: 14))
            p.move(to: CGPoint(x: 5.5, y: 9.25))
            p.addLine(to: CGPoint(x: 19, y: 9.25))
        case .trash:
            p.move(to: CGPoint(x: 4.5, y: 6.5))
            p.addLine(to: CGPoint(x: 19.5, y: 6.5))
            p.move(to: CGPoint(x: 9.5, y: 6.5))
            p.addLine(to: CGPoint(x: 9.5, y: 4.3))
            p.addLine(to: CGPoint(x: 14.5, y: 4.3))
            p.addLine(to: CGPoint(x: 14.5, y: 6.5))
            p.move(to: CGPoint(x: 6.5, y: 6.5))
            p.addLine(to: CGPoint(x: 7.4, y: 19.2))
            p.addQuadCurve(to: CGPoint(x: 8.8, y: 20.5), control: CGPoint(x: 7.5, y: 20.5))
            p.addLine(to: CGPoint(x: 15.2, y: 20.5))
            p.addQuadCurve(to: CGPoint(x: 16.6, y: 19.2), control: CGPoint(x: 16.5, y: 20.5))
            p.addLine(to: CGPoint(x: 17.5, y: 6.5))
            p.move(to: CGPoint(x: 10.2, y: 10.5))
            p.addLine(to: CGPoint(x: 10.2, y: 16.5))
            p.move(to: CGPoint(x: 13.8, y: 10.5))
            p.addLine(to: CGPoint(x: 13.8, y: 16.5))
        case .cubeDiagram:
            p.move(to: CGPoint(x: 12, y: 3))
            p.addLine(to: CGPoint(x: 20, y: 7.5))
            p.addLine(to: CGPoint(x: 20, y: 16.5))
            p.addLine(to: CGPoint(x: 12, y: 21))
            p.addLine(to: CGPoint(x: 4, y: 16.5))
            p.addLine(to: CGPoint(x: 4, y: 7.5))
            p.closeSubpath()
            p.move(to: CGPoint(x: 4, y: 7.5))
            p.addLine(to: CGPoint(x: 12, y: 12))
            p.addLine(to: CGPoint(x: 20, y: 7.5))
            p.move(to: CGPoint(x: 12, y: 12))
            p.addLine(to: CGPoint(x: 12, y: 21))
        case .sortArrows:
            p.move(to: CGPoint(x: 8, y: 5))
            p.addLine(to: CGPoint(x: 8, y: 19))
            p.move(to: CGPoint(x: 4.5, y: 8.5))
            p.addLine(to: CGPoint(x: 8, y: 5))
            p.addLine(to: CGPoint(x: 11.5, y: 8.5))
            p.move(to: CGPoint(x: 16, y: 19))
            p.addLine(to: CGPoint(x: 16, y: 5))
            p.move(to: CGPoint(x: 12.5, y: 15.5))
            p.addLine(to: CGPoint(x: 16, y: 19))
            p.addLine(to: CGPoint(x: 19.5, y: 15.5))
        case .back:
            p.move(to: CGPoint(x: 15, y: 5.5))
            p.addLine(to: CGPoint(x: 8.5, y: 12))
            p.addLine(to: CGPoint(x: 15, y: 18.5))
        case .chevronRight:
            p.move(to: CGPoint(x: 9.5, y: 6.5))
            p.addLine(to: CGPoint(x: 15, y: 12))
            p.addLine(to: CGPoint(x: 9.5, y: 17.5))
        case .plus:
            p.move(to: CGPoint(x: 12, y: 5))
            p.addLine(to: CGPoint(x: 12, y: 19))
            p.move(to: CGPoint(x: 5, y: 12))
            p.addLine(to: CGPoint(x: 19, y: 12))
        case .check:
            p.move(to: CGPoint(x: 5, y: 12.5))
            p.addLine(to: CGPoint(x: 9.8, y: 17.3))
            p.addLine(to: CGPoint(x: 19, y: 7.2))
        case .close:
            p.move(to: CGPoint(x: 6.5, y: 6.5))
            p.addLine(to: CGPoint(x: 17.5, y: 17.5))
            p.move(to: CGPoint(x: 17.5, y: 6.5))
            p.addLine(to: CGPoint(x: 6.5, y: 17.5))
        case .listBullets:
            p.move(to: CGPoint(x: 5, y: 7))
            p.addLine(to: CGPoint(x: 5.6, y: 7))
            p.move(to: CGPoint(x: 9.5, y: 7))
            p.addLine(to: CGPoint(x: 19.5, y: 7))
            p.move(to: CGPoint(x: 5, y: 12))
            p.addLine(to: CGPoint(x: 5.6, y: 12))
            p.move(to: CGPoint(x: 9.5, y: 12))
            p.addLine(to: CGPoint(x: 19.5, y: 12))
            p.move(to: CGPoint(x: 5, y: 17))
            p.addLine(to: CGPoint(x: 5.6, y: 17))
            p.move(to: CGPoint(x: 9.5, y: 17))
            p.addLine(to: CGPoint(x: 19.5, y: 17))
        case .grid:
            let posiciones: [CGFloat] = [4.5, 13.5]
            for y in posiciones {
                for x in posiciones {
                    p.addRect(CGRect(x: x, y: y, width: 6, height: 6))
                }
            }
        case .folder:
            p.move(to: CGPoint(x: 3.5, y: 6.5))
            p.addQuadCurve(to: CGPoint(x: 5, y: 5), control: CGPoint(x: 3.5, y: 5))
            p.addLine(to: CGPoint(x: 9.5, y: 5))
            p.addLine(to: CGPoint(x: 11.5, y: 7.5))
            p.addLine(to: CGPoint(x: 19, y: 7.5))
            p.addQuadCurve(to: CGPoint(x: 20.5, y: 9), control: CGPoint(x: 20.5, y: 7.5))
            p.addLine(to: CGPoint(x: 20.5, y: 17.5))
            p.addQuadCurve(to: CGPoint(x: 19, y: 19), control: CGPoint(x: 20.5, y: 19))
            p.addLine(to: CGPoint(x: 5, y: 19))
            p.addQuadCurve(to: CGPoint(x: 3.5, y: 17.5), control: CGPoint(x: 3.5, y: 19))
            p.closeSubpath()
        case .share:
            p.move(to: CGPoint(x: 12, y: 16))
            p.addLine(to: CGPoint(x: 12, y: 3))
            p.move(to: CGPoint(x: 8, y: 7))
            p.addLine(to: CGPoint(x: 12, y: 3))
            p.addLine(to: CGPoint(x: 16, y: 7))
            p.move(to: CGPoint(x: 7, y: 10))
            p.addLine(to: CGPoint(x: 5, y: 10))
            p.addLine(to: CGPoint(x: 5, y: 20))
            p.addLine(to: CGPoint(x: 19, y: 20))
            p.addLine(to: CGPoint(x: 19, y: 10))
            p.addLine(to: CGPoint(x: 17, y: 10))
        case .user:
            p.move(to: CGPoint(x: 12, y: 3))
            arco(&p, radio: 9, largo: true, positivo: true, hasta: CGPoint(x: 11.99, y: 3))
            p.closeSubpath()
            p.move(to: CGPoint(x: 12, y: 7))
            arco(&p, radio: 2.5, largo: true, positivo: true, hasta: CGPoint(x: 11.99, y: 7))
            p.closeSubpath()
            p.move(to: CGPoint(x: 6.5, y: 18.5))
            p.addCurve(to: CGPoint(x: 12, y: 14.5), control1: CGPoint(x: 7.2, y: 15.8), control2: CGPoint(x: 9.2, y: 14.5))
            p.addCurve(to: CGPoint(x: 17.5, y: 18.5), control1: CGPoint(x: 14.8, y: 14.5), control2: CGPoint(x: 16.8, y: 15.8))
        case .clockHistory:
            p.move(to: CGPoint(x: 4.5, y: 10))
            p.addCurve(to: CGPoint(x: 12, y: 4), control1: CGPoint(x: 5.4, y: 6.5), control2: CGPoint(x: 8.4, y: 4))
            p.addCurve(to: CGPoint(x: 20, y: 12), control1: CGPoint(x: 16.4, y: 4), control2: CGPoint(x: 20, y: 7.6))
            p.addCurve(to: CGPoint(x: 12, y: 20), control1: CGPoint(x: 20, y: 16.4), control2: CGPoint(x: 16.4, y: 20))
            p.addCurve(to: CGPoint(x: 4.5, y: 14.8), control1: CGPoint(x: 8.5, y: 20), control2: CGPoint(x: 5.6, y: 17.9))
            p.move(to: CGPoint(x: 4.5, y: 5.8))
            p.addLine(to: CGPoint(x: 4.5, y: 10))
            p.addLine(to: CGPoint(x: 8.7, y: 10))
            p.move(to: CGPoint(x: 12, y: 7.5))
            p.addLine(to: CGPoint(x: 12, y: 12))
            p.addLine(to: CGPoint(x: 15, y: 14))
        case .sun:
            p.move(to: CGPoint(x: 17, y: 12))
            arco(&p, radio: 5, largo: false, positivo: true, hasta: CGPoint(x: 7, y: 12))
            arco(&p, radio: 5, largo: false, positivo: true, hasta: CGPoint(x: 17, y: 12))
            p.move(to: CGPoint(x: 12, y: 2))
            p.addLine(to: CGPoint(x: 12, y: 4))
            p.move(to: CGPoint(x: 12, y: 20))
            p.addLine(to: CGPoint(x: 12, y: 22))
            p.move(to: CGPoint(x: 2, y: 12))
            p.addLine(to: CGPoint(x: 4, y: 12))
            p.move(to: CGPoint(x: 20, y: 12))
            p.addLine(to: CGPoint(x: 22, y: 12))
            p.move(to: CGPoint(x: 5, y: 5))
            p.addLine(to: CGPoint(x: 6.5, y: 6.5))
            p.move(to: CGPoint(x: 17.5, y: 17.5))
            p.addLine(to: CGPoint(x: 19, y: 19))
            p.move(to: CGPoint(x: 5, y: 19))
            p.addLine(to: CGPoint(x: 6.5, y: 17.5))
            p.move(to: CGPoint(x: 17.5, y: 6.5))
            p.addLine(to: CGPoint(x: 19, y: 5))
        case .moon:
            p.move(to: CGPoint(x: 20.7, y: 14.6))
            p.addCurve(to: CGPoint(x: 9.5, y: 3.4), control1: CGPoint(x: 14.2, y: 16.6), control2: CGPoint(x: 7.6, y: 10.3))
            p.addCurve(to: CGPoint(x: 4.4, y: 16.2), control1: CGPoint(x: 4, y: 5), control2: CGPoint(x: 1.8, y: 11.1))
            p.addCurve(to: CGPoint(x: 20.7, y: 14.6), control1: CGPoint(x: 7.6, y: 22.6), control2: CGPoint(x: 17.6, y: 22.6))
            p.closeSubpath()
        case .systemAppearance:
            p.move(to: CGPoint(x: 20, y: 12))
            arco(&p, radio: 8, largo: false, positivo: true, hasta: CGPoint(x: 4, y: 12))
            arco(&p, radio: 8, largo: false, positivo: true, hasta: CGPoint(x: 20, y: 12))
            p.move(to: CGPoint(x: 12, y: 4))
            p.addLine(to: CGPoint(x: 12, y: 20))
            p.move(to: CGPoint(x: 12.5, y: 7))
            p.addLine(to: CGPoint(x: 16, y: 7))
            p.move(to: CGPoint(x: 12.5, y: 10))
            p.addLine(to: CGPoint(x: 18, y: 10))
            p.move(to: CGPoint(x: 12.5, y: 13))
            p.addLine(to: CGPoint(x: 18, y: 13))
            p.move(to: CGPoint(x: 12.5, y: 16))
            p.addLine(to: CGPoint(x: 16, y: 16))
        case .arrowUpRight:
            p.move(to: CGPoint(x: 7, y: 17))
            p.addLine(to: CGPoint(x: 17, y: 7))
            p.move(to: CGPoint(x: 9, y: 7))
            p.addLine(to: CGPoint(x: 17, y: 7))
            p.addLine(to: CGPoint(x: 17, y: 15))
        case .eyeOff:
            p.move(to: CGPoint(x: 3, y: 12))
            p.addQuadCurve(to: CGPoint(x: 21, y: 12), control: CGPoint(x: 12, y: 4.5))
            p.addQuadCurve(to: CGPoint(x: 3, y: 12), control: CGPoint(x: 12, y: 19.5))
            p.closeSubpath()
            p.move(to: CGPoint(x: 4.5, y: 4.5))
            p.addLine(to: CGPoint(x: 19.5, y: 19.5))
        case .document:
            p.move(to: CGPoint(x: 6, y: 3.5))
            p.addLine(to: CGPoint(x: 14.5, y: 3.5))
            p.addLine(to: CGPoint(x: 18.5, y: 7.5))
            p.addLine(to: CGPoint(x: 18.5, y: 20.5))
            p.addLine(to: CGPoint(x: 6, y: 20.5))
            p.closeSubpath()
            p.move(to: CGPoint(x: 14.5, y: 3.5))
            p.addLine(to: CGPoint(x: 14.5, y: 7.5))
            p.addLine(to: CGPoint(x: 18.5, y: 7.5))
            p.move(to: CGPoint(x: 9, y: 11.5))
            p.addLine(to: CGPoint(x: 15.5, y: 11.5))
            p.move(to: CGPoint(x: 9, y: 15.5))
            p.addLine(to: CGPoint(x: 13.5, y: 15.5))
        }
        return p
    }


    private func arco(_ trazado: inout Path, radio: CGFloat, largo: Bool, positivo: Bool, hasta fin: CGPoint) {
        guard let inicio = trazado.currentPoint else { return }
        let x = (inicio.x - fin.x) / 2
        let y = (inicio.y - fin.y) / 2
        let mitadCuerda = hypot(x, y)
        guard mitadCuerda > 0 else { return }
        let r = max(radio, mitadCuerda)
        let signo: CGFloat = largo == positivo ? -1 : 1
        let factor = signo * sqrt(max(0, r * r - mitadCuerda * mitadCuerda)) / mitadCuerda
        let centro = CGPoint(x: (inicio.x + fin.x) / 2 + factor * y,
                             y: (inicio.y + fin.y) / 2 - factor * x)
        let anguloInicial = atan2(inicio.y - centro.y, inicio.x - centro.x)
        let anguloFinal = atan2(fin.y - centro.y, fin.x - centro.x)
        var arco = anguloFinal - anguloInicial
        if positivo && arco < 0 { arco += 2 * .pi }
        if !positivo && arco > 0 { arco -= 2 * .pi }
        trazado.addRelativeArc(center: centro, radius: r, startAngle: .radians(anguloInicial),
                               delta: .radians(arco))
    }

    private static let cacheTrayectorias: [IconoTerminal: Path] = Dictionary(
        uniqueKeysWithValues: Self.allCases.map { ($0, $0.trayectoria) }
    )

    var trayectoriaCacheada: Path {
        Self.cacheTrayectorias[self] ?? trayectoria
    }
}

struct GlifoTerminal: View {
    let sistema: String
    let tamano: CGFloat

    var body: some View {
        if let icono = IconoTerminal(sistema: sistema) {
            Forma(icono: icono)
                .stroke(style: StrokeStyle(lineWidth: icono.ancho * tamano / 24, lineCap: .round, lineJoin: .round))
                .frame(width: tamano, height: tamano)
                .accessibilityHidden(true)
        } else {
            Image(systemName: sistema)
                .font(.system(size: tamano))
                .frame(width: tamano, height: tamano)
                .accessibilityHidden(true)
        }
    }

    private struct Forma: Shape {
        let icono: IconoTerminal
        func path(in rect: CGRect) -> Path {
            icono.trayectoriaCacheada.applying(CGAffineTransform(scaleX: rect.width / 24, y: rect.height / 24))
        }
    }
}
