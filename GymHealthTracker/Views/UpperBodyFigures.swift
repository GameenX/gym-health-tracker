import SwiftUI

/// Figuras de tren superior: máquinas de pecho, hombros y espalda, curls y tríceps en polea.
/// Mismo lienzo de 320 × 190 y misma convención de `phase` (0 inicio → 1 final) que las de pierna.
extension MachineFigure {
    static func upperBody(_ pen: Pen, _ motion: MotionStyle, _ p: CGFloat, _ cycle: CGFloat) {
        switch motion {
        case .chestPressMachine: chestPress(pen, p)
        case .pecDeck: pecDeck(pen, p)
        case .shoulderPressMachine: shoulderPress(pen, p)
        case .lateralRaiseMachine: lateralRaise(pen, p)
        case .latPulldown: latPulldown(pen, p)
        case .seatedRow: seatedRow(pen, p)
        case .barbellCurl: barbellCurl(pen, p)
        case .alternatingCurl: alternatingCurl(pen, cycle)
        case .tricepsPushdown: pushdown(pen, p, rope: false)
        case .ropePushdown: pushdown(pen, p, rope: true)
        default: break
        }
    }

    // MARK: - Piezas comunes

    private static func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    private static func polar(_ degrees: CGFloat, _ length: CGFloat) -> CGPoint {
        let t = degrees * .pi / 180
        return CGPoint(x: length * cos(t), y: length * sin(t))
    }

    /// Torre de pesas con cable; los discos (azules) suben con el esfuerzo.
    private static func stack(_ pen: Pen, x: CGFloat, top: CGFloat, _ p: CGFloat) {
        pen.line([pt(x, top), pt(x, 178)], pen.machine, 5)
        pen.line([pt(x + 40, top), pt(x + 40, 178)], pen.machine, 5)
        pen.line([pt(x, top), pt(x + 40, top)], pen.machine, 5)
        let y = 148 - 34 * p
        pen.line([pt(x + 20, top), pt(x + 20, y)], pen.machine, 2)
        pen.rect(CGRect(x: x + 6, y: y, width: 28, height: 22), pen.accent)
    }

    /// Brazo de dos segmentos hasta la mano; devuelve el codo.
    @discardableResult
    private static func arm(_ pen: Pen, _ shoulder: CGPoint, _ hand: CGPoint, _ upper: CGFloat, _ fore: CGFloat,
                            pick: (CGPoint, CGPoint) -> CGPoint) -> CGPoint {
        let elbow = knee(hip: shoulder, foot: hand, thigh: upper, shin: fore, pick: pick)
        pen.line([shoulder, elbow, hand], pen.ink, 8)
        return elbow
    }

    /// Asiento visto de costado, mirando a la derecha.
    private static func sideSeat(_ pen: Pen, back: Bool = true) {
        pen.line([pt(132, 134), pt(194, 134)], pen.machine, 10)
        pen.line([pt(164, 134), pt(164, 178)], pen.machine, 6)
        if back { pen.line([pt(134, 134), pt(126, 46)], pen.machine, 10) }
    }

    private static func sideBody(_ pen: Pen, hip: CGPoint, knee: CGPoint, foot: CGPoint, shoulder: CGPoint, head: CGPoint) {
        pen.line([hip, knee, foot], pen.ink, 8)
        pen.line([foot, foot + pt(12, 0)], pen.ink, 7)
        pen.line([hip, shoulder], pen.ink, 8)
        pen.dot(head, 12, pen.ink)
    }

    /// Persona de frente, sentada (con respaldo y asiento) o de pie.
    private static func frontBody(_ pen: Pen, seated: Bool = true) {
        if seated {
            pen.rect(CGRect(x: 144, y: 38, width: 32, height: 84), pen.machine, radius: 6)
            pen.line([pt(126, 122), pt(194, 122)], pen.machine, 10)
            pen.line([pt(160, 122), pt(160, 178)], pen.machine, 6)
        }
        pen.line([pt(160, 58), pt(160, 116)], pen.ink, 8)
        pen.dot(pt(160, 42), 12, pen.ink)
        pen.line([pt(140, 64), pt(180, 64)], pen.ink, 8)
        pen.line([pt(148, 116), pt(172, 116)], pen.ink, 8)
        if seated {
            pen.line([pt(148, 116), pt(142, 136), pt(138, 176)], pen.ink, 8)
            pen.line([pt(172, 116), pt(178, 136), pt(182, 176)], pen.ink, 8)
            pen.line([pt(138, 176), pt(128, 176)], pen.ink, 7)
            pen.line([pt(182, 176), pt(192, 176)], pen.ink, 7)
        } else {
            pen.line([pt(148, 116), pt(146, 146), pt(144, 176)], pen.ink, 8)
            pen.line([pt(172, 116), pt(174, 146), pt(176, 176)], pen.ink, 8)
            pen.line([pt(144, 176), pt(134, 176)], pen.ink, 7)
            pen.line([pt(176, 176), pt(186, 176)], pen.ink, 7)
        }
    }

    /// Persona de pie, de costado, mirando a la derecha.
    private static func standingSide(_ pen: Pen, hip: CGPoint, shoulder: CGPoint, head: CGPoint, foot: CGPoint) {
        pen.line([hip, pt(foot.x, 148), foot], pen.ink, 8)
        pen.line([foot, foot + pt(14, 0)], pen.ink, 7)
        pen.line([hip, shoulder], pen.ink, 8)
        pen.dot(head, 12, pen.ink)
    }

    // MARK: - Pecho

    private static func chestPress(_ pen: Pen, _ p: CGFloat) {
        pen.floor()
        stack(pen, x: 40, top: 40, p)
        pen.line([pt(110, 30), pt(110, 178)], pen.machine, 6)
        pen.line([pt(110, 30), pt(176, 30)], pen.machine, 6)
        sideSeat(pen)
        let shoulder = pt(146, 70)
        let hand = pt(178 + 44 * p, 86)
        pen.line([pt(176, 30), hand], pen.machine, 5)
        sideBody(pen, hip: pt(150, 122), knee: pt(198, 124), foot: pt(202, 176), shoulder: shoulder, head: pt(144, 54))
        arm(pen, shoulder, hand, 36, 36) { $0.y > $1.y ? $0 : $1 }
        pen.line([hand + pt(0, -9), hand + pt(0, 9)], pen.accent, 7)
    }

    private static func pecDeck(_ pen: Pen, _ p: CGFloat) {
        pen.floor()
        pen.line([pt(100, 18), pt(220, 18)], pen.machine, 6)
        frontBody(pen)
        for side: CGFloat in [-1, 1] {
            let shoulder = pt(160 + 20 * side, 64)
            let elbow = pt(160 + side * (56 * (1 - p) + 14), 70)
            let hand = pt(elbow.x, 38)
            pen.line([pt(160 + side * 8, 18), elbow + pt(0, -36)], pen.machine, 4)
            pen.line([shoulder, elbow, hand], pen.ink, 8)
            pen.rect(CGRect(x: elbow.x - 5, y: hand.y - 2, width: 10, height: 36), pen.accent, radius: 5)
        }
    }

    // MARK: - Hombros

    private static func shoulderPress(_ pen: Pen, _ p: CGFloat) {
        pen.floor()
        for x: CGFloat in [108, 212] { pen.line([pt(x, 10), pt(x, 178)], pen.machine, 6) }
        frontBody(pen)
        let handY = 66 - 50 * p
        for side: CGFloat in [-1, 1] {
            let shoulder = pt(160 + 20 * side, 64)
            let hand = pt(160 + side * 34, handY)
            // Codos hacia afuera.
            arm(pen, shoulder, hand, 26, 26) { side < 0 ? ($0.x < $1.x ? $0 : $1) : ($0.x > $1.x ? $0 : $1) }
            let guide: CGFloat = side < 0 ? 108 : 212
            pen.line([pt(guide, handY), hand], pen.machine, 5)
            pen.rect(CGRect(x: side < 0 ? guide - 9 : guide - 1, y: handY - 12, width: 10, height: 24), pen.accent)
            pen.dot(hand, 5, pen.machine)
        }
    }

    private static func lateralRaise(_ pen: Pen, _ p: CGFloat) {
        pen.floor()
        frontBody(pen)
        let theta = (18 + 70 * p) * .pi / 180
        for side: CGFloat in [-1, 1] {
            let shoulder = pt(160 + 20 * side, 64)
            let dir = pt(side * sin(theta), cos(theta))
            let elbow = shoulder + dir * 30
            let hand = elbow + pt(side * sin(theta - 0.5), cos(theta - 0.5)) * 24
            pen.line([shoulder, shoulder + dir * 40], pen.machine, 4)
            pen.line([shoulder, elbow, hand], pen.ink, 8)
            // Almohadilla de la máquina sobre el brazo.
            pen.dot(shoulder + dir * 26, 9, pen.accent)
        }
    }

    // MARK: - Espalda

    private static func latPulldown(_ pen: Pen, _ p: CGFloat) {
        pen.floor()
        stack(pen, x: 226, top: 14, p)
        pen.line([pt(226, 14), pt(164, 14)], pen.machine, 6)
        pen.dot(pt(164, 14), 5, pen.machine)
        sideSeat(pen, back: false)
        // Almohadilla que sujeta las rodillas.
        pen.rect(CGRect(x: 188, y: 104, width: 22, height: 10), pen.machine, radius: 4)
        pen.line([pt(210, 109), pt(226, 109)], pen.machine, 5)
        let shoulder = pt(142, 70)
        let hand = pt(152 + 8 * p, 18 + 62 * p)
        pen.line([pt(164, 14), hand], pen.machine, 2)
        sideBody(pen, hip: pt(150, 122), knee: pt(198, 120), foot: pt(202, 176), shoulder: shoulder, head: pt(139, 54))
        arm(pen, shoulder, hand, 28, 28) { $0.y > $1.y ? $0 : $1 }
        pen.line([hand + pt(-8, 0), hand + pt(8, 0)], pen.accent, 7)
    }

    private static func seatedRow(_ pen: Pen, _ p: CGFloat) {
        pen.floor()
        stack(pen, x: 232, top: 40, p)
        pen.dot(pt(228, 126), 5, pen.machine)
        // Banco bajo y apoyo de pies.
        pen.line([pt(96, 152), pt(166, 152)], pen.machine, 10)
        pen.line([pt(130, 152), pt(130, 178)], pen.machine, 6)
        pen.line([pt(214, 132), pt(214, 170)], pen.machine, 8)
        let hip = pt(132, 142)
        let lean = 1 - p
        let shoulder = pt(124 + 16 * lean, 88 + 4 * lean)
        let head = shoulder + pt(-2 + 6 * lean, -16)
        let hand = pt(204 - 56 * p, 118)
        pen.line([pt(228, 126), hand], pen.machine, 2)
        pen.line([hip, pt(176, 124), pt(212, 150)], pen.ink, 8)
        pen.line([hip, shoulder], pen.ink, 8)
        pen.dot(head, 12, pen.ink)
        arm(pen, shoulder, hand, 32, 32) { $0.y > $1.y ? $0 : $1 }
        pen.line([hand + pt(0, -7), hand + pt(0, 7)], pen.accent, 7)
    }

    // MARK: - Brazos

    private static func barbellCurl(_ pen: Pen, _ p: CGFloat) {
        pen.floor()
        let shoulder = pt(158, 64)
        standingSide(pen, hip: pt(160, 116), shoulder: shoulder, head: pt(158, 48), foot: pt(162, 176))
        let elbow = pt(162, 100)
        let hand = elbow + polar(95 - 150 * p, 32)
        pen.line([shoulder, elbow, hand], pen.ink, 8)
        // Barra vista de costado: el disco y el agarre.
        pen.dot(hand, 13, pen.accent)
        pen.dot(hand, 4, pen.machine)
    }

    private static func alternatingCurl(_ pen: Pen, _ cycle: CGFloat) {
        pen.floor()
        frontBody(pen, seated: false)
        for (side, offset) in [(CGFloat(-1), CGFloat(0)), (CGFloat(1), CGFloat(0.5))] {
            let c = (cycle + offset).truncatingRemainder(dividingBy: 1)
            let q = 0.5 - 0.5 * cos(2 * .pi * c)
            let shoulder = pt(160 + 20 * side, 64)
            let elbow = pt(160 + 24 * side, 98)
            // El antebrazo gira hacia adelante: de frente se ve subir y acortarse.
            let phi = 150 * q * .pi / 180
            let hand = pt(elbow.x + side * 3, elbow.y + 32 * cos(phi))
            pen.line([shoulder, elbow, hand], pen.ink, 8)
            pen.line([hand + pt(-9, 0), hand + pt(9, 0)], pen.accent, 6)
            pen.dot(hand + pt(-9, 0), 6, pen.accent)
            pen.dot(hand + pt(9, 0), 6, pen.accent)
        }
    }

    private static func pushdown(_ pen: Pen, _ p: CGFloat, rope: Bool) {
        pen.floor()
        stack(pen, x: 226, top: 14, p)
        let pulley = pt(222, 20)
        pen.dot(pulley, 5, pen.machine)
        let shoulder = pt(166, 64)
        standingSide(pen, hip: pt(160, 116), shoulder: shoulder, head: pt(170, 48), foot: pt(160, 176))
        // Codos pegados al cuerpo; solo se mueve el antebrazo.
        let elbow = pt(170, 100)
        let hand = elbow + polar(-55 + 135 * p, 32)
        if rope {
            let attach = hand + pt(6, -12)
            pen.line([pulley, attach], pen.machine, 2)
            let spread = 3 + 5 * p
            for s: CGFloat in [-1, 1] {
                let end = pt(hand.x + s * spread, hand.y + 6)
                pen.line([attach, end], pen.accent, 4)
                pen.dot(end, 4.5, pen.accent)
            }
        } else {
            pen.line([pulley, hand], pen.machine, 2)
            pen.line([hand + pt(-12, 2), hand + pt(12, -2)], pen.accent, 6)
        }
        pen.line([shoulder, elbow, hand], pen.ink, 8)
    }
}
