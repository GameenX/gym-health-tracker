import SwiftUI

/// Figuras animadas de las máquinas de pierna, dibujadas a mano en un lienzo de 320 × 190.
/// `phase` va de 0 (inicio de la repetición) a 1 (final).
struct MachineFigure: View {
    let motion: MotionStyle
    let phase: Double
    /// Posición lineal en el ciclo (0…1), para movimientos alternados.
    var cycle: Double = 0

    var body: some View {
        Canvas { context, size in
            var ctx = context
            let s = min(size.width / 320, size.height / 190)
            ctx.translateBy(x: (size.width - 320 * s) / 2, y: (size.height - 190 * s) / 2)
            ctx.scaleBy(x: s, y: s)
            let pen = Pen(ctx: ctx)
            let p = CGFloat(phase)
            switch motion {
            case .legPress45: Self.legPress(pen, p)
            case .legExtension: Self.legExtension(pen, p)
            case .legCurl: Self.legCurl(pen, p)
            case .hackSquat: Self.hackSquat(pen, p)
            default: Self.upperBody(pen, motion, p, CGFloat(cycle))
            }
        }
    }

    // MARK: - Prensa 45°

    private static func legPress(_ pen: Pen, _ p: CGFloat) {
        let d = CGPoint(x: 0.7071, y: -0.7071)   // hacia donde empuja el carro
        let n = CGPoint(x: 0.7071, y: 0.7071)    // perpendicular
        pen.floor()
        // Riel a 45° por debajo del carro, con su pata.
        let hip = CGPoint(x: 116, y: 150)
        let railBase = hip + n * 26
        let railStart = railBase + d * 30
        pen.line([railStart, railBase + d * 180], pen.machine, 6)
        pen.line([railStart, CGPoint(x: railStart.x, y: 178)], pen.machine, 6)
        // Asiento y respaldo reclinado.
        pen.line([CGPoint(x: 96, y: 164), CGPoint(x: 136, y: 164)], pen.machine, 10)
        pen.line([CGPoint(x: 116, y: 164), CGPoint(x: 116, y: 178)], pen.machine, 6)
        pen.line([CGPoint(x: 110, y: 156), CGPoint(x: 62, y: 108)], pen.machine, 10)

        let shoulder = CGPoint(x: 76, y: 112)
        let foot = hip + d * (70 + 48 * p)
        let knee = Self.knee(hip: hip, foot: foot, thigh: 62, shin: 62) { $0.y < $1.y ? $0 : $1 }
        // Carro: plataforma, soporte y discos.
        let plate = foot + d * 6
        pen.line([plate + d * 4, plate + d * 32], pen.machine, 5)
        pen.dot(plate + d * 24, 14, pen.accent)
        pen.line([plate - n * 22, plate + n * 22], pen.machine, 8)
        // Persona.
        pen.line([hip, knee, foot], pen.ink, 8)
        pen.line([hip, shoulder], pen.ink, 8)
        pen.dot(CGPoint(x: 66, y: 96), 12, pen.ink)
        pen.line([shoulder, CGPoint(x: 98, y: 134), CGPoint(x: 120, y: 142)], pen.ink, 8)
        pen.dot(CGPoint(x: 122, y: 143), 4, pen.machine)
    }

    // MARK: - Sillón (extensión y curl)

    private static func chair(_ pen: Pen, _ p: CGFloat) {
        pen.floor()
        // Torre de pesas: los discos suben con el esfuerzo.
        pen.line([CGPoint(x: 44, y: 40), CGPoint(x: 44, y: 178)], pen.machine, 5)
        pen.line([CGPoint(x: 84, y: 40), CGPoint(x: 84, y: 178)], pen.machine, 5)
        pen.line([CGPoint(x: 44, y: 40), CGPoint(x: 84, y: 40)], pen.machine, 5)
        let top = 148 - 34 * p
        pen.line([CGPoint(x: 64, y: 40), CGPoint(x: 64, y: top)], pen.machine, 2)
        pen.rect(CGRect(x: 50, y: top, width: 28, height: 22), pen.accent)
        // Asiento y respaldo.
        pen.line([CGPoint(x: 128, y: 134), CGPoint(x: 206, y: 134)], pen.machine, 10)
        pen.line([CGPoint(x: 168, y: 134), CGPoint(x: 168, y: 178)], pen.machine, 6)
        pen.line([CGPoint(x: 130, y: 134), CGPoint(x: 118, y: 60)], pen.machine, 10)
    }

    private static func seatedBody(_ pen: Pen) {
        let shoulder = CGPoint(x: 132, y: 68)
        pen.line([CGPoint(x: 142, y: 122), shoulder], pen.ink, 8)
        pen.dot(CGPoint(x: 128, y: 52), 12, pen.ink)
        pen.line([shoulder, CGPoint(x: 150, y: 100), CGPoint(x: 160, y: 128)], pen.ink, 8)
        pen.dot(CGPoint(x: 162, y: 130), 4, pen.machine)
    }

    /// Pierna con el rodillo de la máquina. `rollerSide` 1 = delante del tobillo, −1 = detrás.
    private static func shin(_ pen: Pen, angle degrees: CGFloat, rollerSide: CGFloat) {
        let hip = CGPoint(x: 142, y: 122)
        let knee = CGPoint(x: 202, y: 122)
        let t = degrees * .pi / 180
        let dir = CGPoint(x: cos(t), y: sin(t))
        let footDir = CGPoint(x: cos(t - .pi / 2), y: sin(t - .pi / 2))
        let ankle = knee + dir * 56
        let roller = knee + dir * 48 + footDir * (10 * rollerSide)
        pen.line([knee, roller], pen.machine, 5)
        pen.line([hip, knee, ankle], pen.ink, 8)
        pen.line([ankle, ankle + footDir * 12], pen.ink, 7)
        pen.dot(roller, 9, pen.machine)
        pen.dot(knee, 5, pen.machine)
    }

    private static func legExtension(_ pen: Pen, _ p: CGFloat) {
        chair(pen, p)
        shin(pen, angle: 90 - 82 * p, rollerSide: 1)
        seatedBody(pen)
    }

    private static func legCurl(_ pen: Pen, _ p: CGFloat) {
        chair(pen, p)
        shin(pen, angle: 4 + 96 * p, rollerSide: -1)
        // Almohadilla que sujeta el muslo.
        pen.rect(CGRect(x: 166, y: 103, width: 38, height: 9), pen.machine, radius: 4)
        seatedBody(pen)
    }

    // MARK: - Sentadilla hack

    private static func hackSquat(_ pen: Pen, _ p: CGFloat) {
        let down = CGPoint(x: 0.5, y: 0.866)     // a lo largo del riel, hacia abajo
        let up = CGPoint(x: -0.5, y: -0.866)
        let back = CGPoint(x: -0.866, y: 0.5)    // hacia el respaldo
        pen.floor()
        let top = CGPoint(x: 144, y: 79)
        let railBase = top + back * 18
        let toFloor = (176 - railBase.y) / down.y
        pen.line([railBase - down * 40, railBase + down * toFloor], pen.machine, 6)
        // Plataforma de los pies, inclinada.
        pen.line([CGPoint(x: 180, y: 173), CGPoint(x: 234, y: 168)], pen.machine, 8)
        pen.line([CGPoint(x: 206, y: 172), CGPoint(x: 206, y: 178)], pen.machine, 6)

        let hip = top + down * (44 * p)
        let foot = CGPoint(x: 196, y: 164)
        let shoulder = hip + up * 50
        // Carro: discos y respaldo que bajan con la persona.
        pen.line([hip + back * 18, hip + back * 18 + down * 12], pen.machine, 5)
        pen.dot(hip + back * 26 + down * 16, 12, pen.accent)
        pen.line([hip + back * 9 + down * 6, shoulder + back * 9], pen.machine, 10)
        // Persona.
        let knee = Self.knee(hip: hip, foot: foot, thigh: 52, shin: 52) { $0.x > $1.x ? $0 : $1 }
        pen.line([hip, knee, foot], pen.ink, 8)
        pen.line([CGPoint(x: 190, y: 166), CGPoint(x: 214, y: 166)], pen.ink, 7)
        pen.line([hip, shoulder], pen.ink, 8)
        pen.dot(CGPoint(x: shoulder.x - 5.6, y: shoulder.y - 15), 12, pen.ink)
        // Almohadilla de hombros y brazos tomando las manijas.
        pen.line([shoulder + CGPoint(x: -4, y: -6), shoulder + CGPoint(x: 12, y: 0)], pen.machine, 8)
        pen.line([shoulder, shoulder + CGPoint(x: 14, y: 16), shoulder + CGPoint(x: 18, y: -2)], pen.ink, 8)
    }

    // MARK: - Geometría

    /// Rodilla a partir de cadera y pie (dos segmentos). `pick` elige entre las dos soluciones.
    static func knee(hip: CGPoint, foot: CGPoint, thigh: CGFloat, shin: CGFloat,
                             pick: (CGPoint, CGPoint) -> CGPoint) -> CGPoint {
        let dx = foot.x - hip.x, dy = foot.y - hip.y
        let dist = max(1, min(hypot(dx, dy), thigh + shin - 0.01))
        let a = atan2(dy, dx)
        let cosB = (thigh * thigh + dist * dist - shin * shin) / (2 * thigh * dist)
        let b = acos(max(-1, min(1, cosB)))
        let k1 = CGPoint(x: hip.x + thigh * cos(a - b), y: hip.y + thigh * sin(a - b))
        let k2 = CGPoint(x: hip.x + thigh * cos(a + b), y: hip.y + thigh * sin(a + b))
        return pick(k1, k2)
    }

    struct Pen {
        let ctx: GraphicsContext
        let ink = Theme.ink
        let machine = Theme.mutedLight
        let floorColor = Theme.idle
        let accent = Theme.accent

        func line(_ points: [CGPoint], _ color: Color, _ width: CGFloat) {
            var path = Path()
            path.addLines(points)
            ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func dot(_ center: CGPoint, _ r: CGFloat, _ color: Color) {
            ctx.fill(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)), with: .color(color))
        }

        func rect(_ r: CGRect, _ color: Color, radius: CGFloat = 3) {
            ctx.fill(Path(roundedRect: r, cornerRadius: radius), with: .color(color))
        }

        func floor() {
            line([CGPoint(x: 30, y: 178), CGPoint(x: 300, y: 178)], floorColor, 4)
        }
    }
}

func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
func * (a: CGPoint, k: CGFloat) -> CGPoint { CGPoint(x: a.x * k, y: a.y * k) }
