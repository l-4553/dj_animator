import AppKit
import DJAnimatorCore
import SpriteKit

/// Costume parts for the crew (see `PirateNode.Costume`). Every part uses the pirate part's frame
/// (arms, legs) or keeps the shirt's shoulder line (torsos), so poses and animations fit every costume.
extension ComicArt {
    /// The textures a figure is assembled from. `hatBrim` = the brim line as a fraction of the hat
    /// texture's height (nil: the pirate hat placement).
    struct Look {
        var torso: SKTexture
        var torsoSize: CGSize
        var arm: SKTexture
        var leg: SKTexture
        var hat: SKTexture
        var hatSize: CGSize
        var hatBrim: CGFloat?
        /// Hung behind the body from the shoulders (vampires).
        var cape: SKTexture? = nil
    }

    /// Long torsos (dresses) reach down over the legs.
    static let dressSize = CGSize(width: 104, height: 112)

    static func look(_ costume: PirateNode.Costume, shirt: Int, skin: Int, pants: Int, striped: Bool, hatKind: Int) -> Look {
        switch costume {
        case .pirate:
            return Look(torso: torso(shirt: shirt, striped: striped), torsoSize: torsoSize, arm: arm(shirt: shirt, skin: skin),
                        leg: leg(pants: pants), hat: hat(kind: hatKind), hatSize: hatSize, hatBrim: nil)
        case .knight:
            return Look(torso: armorTorso(tabard: shirt), torsoSize: torsoSize, arm: armorArm(), leg: armorLeg(),
                        hat: helmet(plume: shirt), hatSize: helmetSize, hatBrim: 0.2)
        case .witch:
            return Look(torso: witchDress(shirt), torsoSize: dressSize, arm: witchArm(shirt, skin: skin), leg: witchLeg(pants),
                        hat: witchHat(shirt), hatSize: witchHatSize, hatBrim: 0.14)
        case .skeleton:
            return Look(torso: skeletonTorso(), torsoSize: torsoSize, arm: skeletonArm(), leg: skeletonLeg(),
                        hat: topHat(shirt), hatSize: topHatSize, hatBrim: 0.13)
        case .farmGirl:
            return Look(torso: farmDress(shirt), torsoSize: dressSize, arm: farmGirlArm(skin), leg: farmGirlLeg(),
                        hat: kerchief(shirt), hatSize: hatSize, hatBrim: 0.22)
        case .farmBoy:
            return Look(torso: tunic(shirt), torsoSize: torsoSize, arm: tunicArm(shirt, skin: skin), leg: farmBoyLeg(pants),
                        hat: strawHat(), hatSize: strawHatSize, hatBrim: 0.26)
        case .vampire:
            return Look(torso: vampireTorso(shirt), torsoSize: torsoSize, arm: vampireArm(), leg: vampireLeg(),
                        hat: noHat(), hatSize: CGSize(width: 4, height: 4), hatBrim: 0.5, cape: vampireCape(shirt))
        case .diver, .sailor, .merfolk, .lobster, .snorkel:
            return seaLook(costume, shirt: shirt, skin: skin)
        }
    }

    /// Bare-headed costumes.
    static func noHat() -> SKTexture { texture("no-hat", CGSize(width: 4, height: 4)) { _ in } }

    enum Costumes {
        static let steel = NSColor(srgbRed: 0.74, green: 0.77, blue: 0.82, alpha: 1)
        static let steelDark = NSColor(srgbRed: 0.5, green: 0.53, blue: 0.6, alpha: 1)
        static let bone = NSColor(srgbRed: 0.97, green: 0.95, blue: 0.88, alpha: 1)
        static let straw = NSColor(srgbRed: 0.95, green: 0.8, blue: 0.38, alpha: 1)
        static let linen = NSColor(srgbRed: 0.97, green: 0.94, blue: 0.86, alpha: 1)
        static let leather = NSColor(srgbRed: 0.45, green: 0.28, blue: 0.15, alpha: 1)
        /// Dark, spooky dress colors for witches: purple, black, moss, midnight blue, plum, crimson.
        static let witch: [NSColor] = [
            NSColor(srgbRed: 0.42, green: 0.15, blue: 0.55, alpha: 1), NSColor(white: 0.13, alpha: 1),
            NSColor(srgbRed: 0.2, green: 0.4, blue: 0.22, alpha: 1), NSColor(srgbRed: 0.12, green: 0.15, blue: 0.4, alpha: 1),
            NSColor(srgbRed: 0.55, green: 0.12, blue: 0.35, alpha: 1), NSColor(srgbRed: 0.6, green: 0.1, blue: 0.12, alpha: 1),
        ]
        /// Earthy peasant colors.
        static let farm: [NSColor] = [
            NSColor(srgbRed: 0.7, green: 0.2, blue: 0.15, alpha: 1), NSColor(srgbRed: 0.25, green: 0.42, blue: 0.65, alpha: 1),
            NSColor(srgbRed: 0.35, green: 0.5, blue: 0.22, alpha: 1), NSColor(srgbRed: 0.55, green: 0.38, blue: 0.2, alpha: 1),
            NSColor(srgbRed: 0.78, green: 0.55, blue: 0.15, alpha: 1), NSColor(srgbRed: 0.45, green: 0.3, blue: 0.45, alpha: 1),
        ]
        static let stripes: [NSColor] = [
            NSColor(srgbRed: 0.95, green: 0.5, blue: 0.1, alpha: 1), NSColor(srgbRed: 0.55, green: 0.25, blue: 0.75, alpha: 1),
            NSColor(srgbRed: 0.35, green: 0.75, blue: 0.3, alpha: 1),
        ]
    }

    /// The pirate shirt's outline: shoulders at the top, waist at the bottom (84×96 frame, shifted by `dx`, `dy`).
    static func shirtPath(dx: CGFloat = 0, dy: CGFloat = 0) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 14 + dx, y: 8 + dy))
        p.addLine(to: CGPoint(x: 70 + dx, y: 8 + dy))
        p.addQuadCurve(to: CGPoint(x: 78 + dx, y: 82 + dy), control: CGPoint(x: 80 + dx, y: 40 + dy))
        p.addQuadCurve(to: CGPoint(x: 6 + dx, y: 82 + dy), control: CGPoint(x: 42 + dx, y: 94 + dy))
        p.addQuadCurve(to: CGPoint(x: 14 + dx, y: 8 + dy), control: CGPoint(x: 4 + dx, y: 40 + dy))
        p.closeSubpath()
        return p
    }

    static func outline(_ c: CGContext, _ p: CGPath, _ width: CGFloat = inkWidth) {
        c.addPath(p); c.setStrokeColor(ink.cgColor); c.setLineWidth(width); c.strokePath()
    }

    // MARK: - Knight

    static func armorTorso(tabard: Int) -> SKTexture {
        texture("armor-torso-\(tabard)", torsoSize) { c in
            let body = shirtPath()
            c.addPath(body); c.setFillColor(Costumes.steel.cgColor); c.fillPath()
            c.saveGState(); c.addPath(body); c.clip()
            // Shine and a tabard down the middle with a cross.
            c.setFillColor(NSColor.white.withAlphaComponent(0.45).cgColor)
            c.fillEllipse(in: CGRect(x: 14, y: 40, width: 16, height: 36))
            let color = Palette.shirts[tabard % Palette.shirts.count]
            c.setFillColor(color.cgColor)
            c.fill(CGRect(x: 28, y: 0, width: 28, height: 96))
            c.setFillColor(Palette.gold.cgColor)
            c.fill(CGRect(x: 39, y: 34, width: 6, height: 34))
            c.fill(CGRect(x: 31, y: 54, width: 22, height: 6))
            c.setFillColor(Palette.woodDark.cgColor)
            c.fill(CGRect(x: 0, y: 8, width: 84, height: 12))
            c.restoreGState()
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 28, y: 20)); c.addLine(to: CGPoint(x: 28, y: 88)); c.strokePath()
            c.move(to: CGPoint(x: 56, y: 20)); c.addLine(to: CGPoint(x: 56, y: 88)); c.strokePath()
            outline(c, body)
            // Pauldrons
            for x in [12.0, 72.0] { inked(c, ellipse(x, 80, 13, 11), Costumes.steelDark, line: 4) }
        }
    }

    static func armorArm() -> SKTexture {
        texture("armor-arm", armSize) { c in
            inked(c, ellipse(15, 14, 12, 11), Costumes.steelDark)
            inked(c, rounded(CGRect(x: 5, y: 20, width: 20, height: 46), 9), Costumes.steel)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            for y in [34.0, 48.0] { c.move(to: CGPoint(x: 6, y: y)); c.addLine(to: CGPoint(x: 24, y: y)); c.strokePath() }
        }
    }

    static func armorLeg() -> SKTexture {
        texture("armor-leg", legSize) { c in
            inked(c, rounded(CGRect(x: 7, y: 16, width: 18, height: 38), 7), Costumes.steel)
            inked(c, ellipse(16, 38, 9, 7), Costumes.steelDark, line: 3)
            let shoe = CGMutablePath()
            shoe.move(to: CGPoint(x: 3, y: 4)); shoe.addLine(to: CGPoint(x: 31, y: 4))
            shoe.addLine(to: CGPoint(x: 22, y: 20)); shoe.addLine(to: CGPoint(x: 6, y: 20)); shoe.closeSubpath()
            inked(c, shoe, Costumes.steelDark, line: 4)
        }
    }

    static let helmetSize = CGSize(width: 140, height: 100)

    /// A round steel helmet with a feather plume (in the tabard's color).
    static func helmet(plume: Int) -> SKTexture {
        texture("helmet-\(plume)", helmetSize) { c in
            let plumeColor = Palette.shirts[plume % Palette.shirts.count]
            blob(c, [ellipse(86, 82, 18, 12), ellipse(104, 88, 16, 10), ellipse(120, 92, 14, 7)], plumeColor, line: 3)
            let dome = CGMutablePath()
            dome.move(to: CGPoint(x: 20, y: 24))
            dome.addCurve(to: CGPoint(x: 120, y: 24), control1: CGPoint(x: 22, y: 98), control2: CGPoint(x: 118, y: 98))
            dome.closeSubpath()
            inked(c, dome, Costumes.steel)
            c.setFillColor(NSColor.white.withAlphaComponent(0.5).cgColor)
            c.fillEllipse(in: CGRect(x: 40, y: 44, width: 14, height: 26))
            c.setStrokeColor(ink.cgColor); c.setLineWidth(4)
            c.move(to: CGPoint(x: 70, y: 26)); c.addLine(to: CGPoint(x: 70, y: 80)); c.strokePath()
            inked(c, rounded(CGRect(x: 10, y: 12, width: 120, height: 16), 8), Costumes.steelDark, line: 4)
            for x in stride(from: 22.0, through: 118, by: 16) {
                c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: x - 2, y: 18, width: 4, height: 4))
            }
        }
    }

    // MARK: - Witch

    /// A long dress: flared skirt, laced bodice and a belt with a buckle.
    static func witchDress(_ color: Int) -> SKTexture {
        texture("witch-dress-\(color)", dressSize) { c in
            let cloth = Costumes.witch[color % Costumes.witch.count]
            let skirt = CGMutablePath()
            skirt.move(to: CGPoint(x: 26, y: 40))
            skirt.addLine(to: CGPoint(x: 78, y: 40))
            skirt.addQuadCurve(to: CGPoint(x: 101, y: 6), control: CGPoint(x: 92, y: 18))
            // Ragged hem
            for i in 0..<6 {
                let x0 = 101 - CGFloat(i) * 16.3
                skirt.addLine(to: CGPoint(x: x0 - 8, y: 14))
                skirt.addLine(to: CGPoint(x: x0 - 16.3, y: 4))
            }
            skirt.addQuadCurve(to: CGPoint(x: 26, y: 40), control: CGPoint(x: 12, y: 18))
            skirt.closeSubpath()
            inked(c, skirt, cloth)
            let body = shirtPath(dx: 10, dy: 18)
            inked(c, body, cloth.blended(withFraction: 0.25, of: .black) ?? cloth)
            // Lacing
            c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(2.5)
            for y in stride(from: 52.0, through: 84, by: 10) {
                c.move(to: CGPoint(x: 46, y: y)); c.addLine(to: CGPoint(x: 58, y: y + 7)); c.strokePath()
                c.move(to: CGPoint(x: 58, y: y)); c.addLine(to: CGPoint(x: 46, y: y + 7)); c.strokePath()
            }
            inked(c, rounded(CGRect(x: 16, y: 26, width: 72, height: 12), 4), NSColor(white: 0.1, alpha: 1), line: 3)
            inked(c, rounded(CGRect(x: 45, y: 25, width: 14, height: 14), 2), Palette.gold, line: 3)
        }
    }

    static func witchArm(_ color: Int, skin: Int) -> SKTexture {
        texture("witch-arm-\(color)-\(skin)", armSize) { c in
            inked(c, ellipse(15, 12, 10, 10), Palette.skins[skin % Palette.skins.count])
            let sleeve = CGMutablePath()
            sleeve.move(to: CGPoint(x: 8, y: 66)); sleeve.addLine(to: CGPoint(x: 22, y: 66))
            sleeve.addLine(to: CGPoint(x: 28, y: 18)); sleeve.addLine(to: CGPoint(x: 2, y: 18)); sleeve.closeSubpath()
            inked(c, sleeve, Costumes.witch[color % Costumes.witch.count].blended(withFraction: 0.25, of: .black) ?? .black)
        }
    }

    static func witchLeg(_ stripe: Int) -> SKTexture {
        texture("witch-leg-\(stripe)", legSize) { c in
            let stocking = rounded(CGRect(x: 8, y: 16, width: 16, height: 38), 7)
            c.addPath(stocking); c.setFillColor(NSColor(white: 0.12, alpha: 1).cgColor); c.fillPath()
            c.saveGState(); c.addPath(stocking); c.clip()
            c.setFillColor(Costumes.stripes[stripe % Costumes.stripes.count].cgColor)
            for y in stride(from: 18.0, through: 54, by: 10) { c.fill(CGRect(x: 0, y: y, width: 32, height: 5)) }
            c.restoreGState()
            outline(c, stocking)
            // Pointy boot with a curled toe
            let boot = CGMutablePath()
            boot.move(to: CGPoint(x: 6, y: 22)); boot.addLine(to: CGPoint(x: 24, y: 22))
            boot.addQuadCurve(to: CGPoint(x: 31, y: 12), control: CGPoint(x: 26, y: 10))
            boot.addQuadCurve(to: CGPoint(x: 26, y: 3), control: CGPoint(x: 34, y: 2))
            boot.addLine(to: CGPoint(x: 4, y: 3)); boot.closeSubpath()
            inked(c, boot, NSColor(white: 0.1, alpha: 1), line: 4)
        }
    }

    static let witchHatSize = CGSize(width: 150, height: 160)

    /// The tall crooked witch hat with a band and a buckle.
    static func witchHat(_ color: Int) -> SKTexture {
        texture("witch-hat-\(color)", witchHatSize) { c in
            let black = NSColor(white: 0.1, alpha: 1)
            inked(c, ellipse(75, 22, 72, 15), black)
            let cone = CGMutablePath()
            cone.move(to: CGPoint(x: 38, y: 24))
            cone.addQuadCurve(to: CGPoint(x: 122, y: 152), control: CGPoint(x: 58, y: 128))
            cone.addQuadCurve(to: CGPoint(x: 92, y: 96), control: CGPoint(x: 100, y: 120))
            cone.addQuadCurve(to: CGPoint(x: 112, y: 24), control: CGPoint(x: 112, y: 60))
            cone.closeSubpath()
            c.addPath(cone); c.setFillColor(black.cgColor); c.fillPath()
            c.saveGState(); c.addPath(cone); c.clip()
            c.setFillColor(Costumes.witch[color % Costumes.witch.count].blended(withFraction: 0.3, of: .white)!.cgColor)
            c.fill(CGRect(x: 0, y: 26, width: 150, height: 16))
            c.restoreGState()
            outline(c, cone)
            inked(c, rounded(CGRect(x: 66, y: 25, width: 16, height: 16), 2), Palette.gold, line: 3)
            c.setFillColor(black.cgColor); c.fill(CGRect(x: 71, y: 30, width: 6, height: 6))
        }
    }

    // MARK: - Skeleton (a skeleton costume: black suit with bones printed on)

    static func skeletonTorso() -> SKTexture {
        texture("skeleton-torso", torsoSize) { c in
            let body = shirtPath()
            c.addPath(body); c.setFillColor(NSColor(white: 0.1, alpha: 1).cgColor); c.fillPath()
            c.saveGState(); c.addPath(body); c.clip()
            c.setFillColor(Costumes.bone.cgColor)
            c.fill(CGRect(x: 38, y: 22, width: 8, height: 64)) // spine
            c.setStrokeColor(Costumes.bone.cgColor); c.setLineWidth(6)
            for y in [76.0, 64.0, 52.0] {
                c.move(to: CGPoint(x: 42, y: y)); c.addQuadCurve(to: CGPoint(x: 16, y: y - 8), control: CGPoint(x: 22, y: y + 4)); c.strokePath()
                c.move(to: CGPoint(x: 42, y: y)); c.addQuadCurve(to: CGPoint(x: 68, y: y - 8), control: CGPoint(x: 62, y: y + 4)); c.strokePath()
            }
            // Pelvis
            let pelvis = CGMutablePath()
            pelvis.move(to: CGPoint(x: 24, y: 26)); pelvis.addQuadCurve(to: CGPoint(x: 60, y: 26), control: CGPoint(x: 42, y: 4))
            pelvis.addQuadCurve(to: CGPoint(x: 24, y: 26), control: CGPoint(x: 42, y: 34))
            c.addPath(pelvis); c.fillPath()
            c.restoreGState()
            outline(c, body)
        }
    }

    static func skeletonArm() -> SKTexture {
        texture("skeleton-arm", armSize) { c in
            inked(c, rounded(CGRect(x: 5, y: 20, width: 20, height: 46), 10), NSColor(white: 0.1, alpha: 1))
            c.setFillColor(Costumes.bone.cgColor)
            c.fill(CGRect(x: 12.5, y: 26, width: 5, height: 34))
            c.fillEllipse(in: CGRect(x: 10, y: 40, width: 10, height: 8))
            // Bony glove
            inked(c, ellipse(15, 13, 10, 10), Costumes.bone)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(2)
            for x in [11.0, 15.0, 19.0] { c.move(to: CGPoint(x: x, y: 6)); c.addLine(to: CGPoint(x: x, y: 13)); c.strokePath() }
        }
    }

    static func skeletonLeg() -> SKTexture {
        texture("skeleton-leg", legSize) { c in
            inked(c, rounded(CGRect(x: 7, y: 16, width: 18, height: 38), 7), NSColor(white: 0.1, alpha: 1))
            c.setFillColor(Costumes.bone.cgColor)
            c.fill(CGRect(x: 13.5, y: 22, width: 5, height: 28))
            c.fillEllipse(in: CGRect(x: 11, y: 33, width: 10, height: 8))
            inked(c, rounded(CGRect(x: 3, y: 3, width: 28, height: 18), 8), NSColor(white: 0.12, alpha: 1))
        }
    }

    static let topHatSize = CGSize(width: 110, height: 110)

    static func topHat(_ band: Int) -> SKTexture {
        texture("top-hat-\(band)", topHatSize) { c in
            let black = NSColor(white: 0.1, alpha: 1)
            let crown = CGMutablePath()
            crown.move(to: CGPoint(x: 24, y: 18)); crown.addLine(to: CGPoint(x: 86, y: 18))
            crown.addLine(to: CGPoint(x: 92, y: 104)); crown.addLine(to: CGPoint(x: 18, y: 104)); crown.closeSubpath()
            inked(c, crown, black)
            c.saveGState(); c.addPath(crown); c.clip()
            c.setFillColor(Costumes.stripes[band % Costumes.stripes.count].cgColor)
            c.fill(CGRect(x: 0, y: 22, width: 110, height: 14))
            c.restoreGState()
            outline(c, crown)
            inked(c, rounded(CGRect(x: 2, y: 8, width: 106, height: 14), 7), black)
        }
    }

    // MARK: - Farm girl

    /// A long peasant dress: colored skirt with a white apron, dark laced bodice, white blouse.
    static func farmDress(_ color: Int) -> SKTexture {
        texture("farm-dress-\(color)", dressSize) { c in
            let cloth = Costumes.farm[color % Costumes.farm.count]
            let skirt = CGMutablePath()
            skirt.move(to: CGPoint(x: 26, y: 40)); skirt.addLine(to: CGPoint(x: 78, y: 40))
            skirt.addQuadCurve(to: CGPoint(x: 100, y: 6), control: CGPoint(x: 92, y: 18))
            skirt.addQuadCurve(to: CGPoint(x: 4, y: 6), control: CGPoint(x: 52, y: -2))
            skirt.addQuadCurve(to: CGPoint(x: 26, y: 40), control: CGPoint(x: 12, y: 18))
            skirt.closeSubpath()
            inked(c, skirt, cloth)
            // Hem trim
            c.saveGState(); c.addPath(skirt); c.clip()
            c.setFillColor(Palette.gold.withAlphaComponent(0.8).cgColor)
            c.fill(CGRect(x: 0, y: 8, width: 104, height: 5))
            c.restoreGState()
            outline(c, skirt)
            let apron = rounded(CGRect(x: 34, y: 10, width: 36, height: 34), 10)
            inked(c, apron, Costumes.linen, line: 4)
            // Blouse under the bodice
            let blouse = shirtPath(dx: 10, dy: 18)
            inked(c, blouse, Costumes.linen)
            let bodice = CGMutablePath()
            bodice.move(to: CGPoint(x: 26, y: 30)); bodice.addLine(to: CGPoint(x: 78, y: 30))
            bodice.addLine(to: CGPoint(x: 74, y: 82)); bodice.addQuadCurve(to: CGPoint(x: 30, y: 82), control: CGPoint(x: 52, y: 72))
            bodice.closeSubpath()
            inked(c, bodice, NSColor(srgbRed: 0.18, green: 0.12, blue: 0.1, alpha: 1), line: 4)
            c.setStrokeColor(Costumes.linen.cgColor); c.setLineWidth(2.5)
            for y in stride(from: 40.0, through: 70, by: 10) {
                c.move(to: CGPoint(x: 46, y: y)); c.addLine(to: CGPoint(x: 58, y: y + 7)); c.strokePath()
                c.move(to: CGPoint(x: 58, y: y)); c.addLine(to: CGPoint(x: 46, y: y + 7)); c.strokePath()
            }
        }
    }

    static func farmGirlArm(_ skin: Int) -> SKTexture {
        texture("farm-girl-arm-\(skin)", armSize) { c in
            let s = Palette.skins[skin % Palette.skins.count]
            inked(c, ellipse(15, 13, 10, 10), s)
            inked(c, rounded(CGRect(x: 8, y: 18, width: 14, height: 30), 7), s)
            inked(c, ellipse(15, 54, 13, 14), Costumes.linen)
        }
    }

    static func farmGirlLeg() -> SKTexture {
        texture("farm-girl-leg", legSize) { c in
            inked(c, rounded(CGRect(x: 9, y: 16, width: 14, height: 38), 7), Costumes.linen)
            inked(c, rounded(CGRect(x: 4, y: 3, width: 26, height: 16), 8), Costumes.leather)
        }
    }

    /// A headscarf tied over the hair, with white dots.
    static func kerchief(_ color: Int) -> SKTexture {
        texture("kerchief-\(color)", hatSize) { c in
            let cloth = Costumes.farm[color % Costumes.farm.count]
            inked(c, rounded(CGRect(x: 6, y: 6, width: 22, height: 12), 6), cloth, line: 4)
            inked(c, rounded(CGRect(x: 4, y: -4, width: 18, height: 12), 6), cloth, line: 4)
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 14, y: 16))
            p.addQuadCurve(to: CGPoint(x: 126, y: 16), control: CGPoint(x: 70, y: 84))
            p.closeSubpath()
            inked(c, p, cloth)
            c.saveGState(); c.addPath(p); c.clip()
            c.setFillColor(NSColor.white.cgColor)
            for (row, y) in [CGFloat(24), 36].enumerated() {
                var x: CGFloat = row % 2 == 0 ? 34 : 45
                while x < 112 { c.fillEllipse(in: CGRect(x: x - 3, y: y - 3, width: 6, height: 6)); x += 22 }
            }
            c.restoreGState()
            outline(c, p)
        }
    }

    // MARK: - Vampire

    /// Black tailcoat over a colored waistcoat, white shirt and a medallion.
    static func vampireTorso(_ vest: Int) -> SKTexture {
        texture("vampire-torso-\(vest)", torsoSize) { c in
            let body = shirtPath()
            c.addPath(body); c.setFillColor(NSColor(white: 0.1, alpha: 1).cgColor); c.fillPath()
            c.saveGState(); c.addPath(body); c.clip()
            let vestColor = [Palette.red, Costumes.witch[0], Costumes.witch[4]][vest % 3]
            let v = CGMutablePath()
            v.move(to: CGPoint(x: 26, y: 0)); v.addLine(to: CGPoint(x: 58, y: 0)); v.addLine(to: CGPoint(x: 54, y: 90)); v.addLine(to: CGPoint(x: 30, y: 90)); v.closeSubpath()
            c.addPath(v); c.setFillColor(vestColor.cgColor); c.fillPath()
            let shirt = CGMutablePath()
            shirt.move(to: CGPoint(x: 32, y: 92)); shirt.addLine(to: CGPoint(x: 42, y: 58)); shirt.addLine(to: CGPoint(x: 52, y: 92)); shirt.closeSubpath()
            c.addPath(shirt); c.setFillColor(NSColor.white.cgColor); c.fillPath()
            c.restoreGState()
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 26, y: 8)); c.addLine(to: CGPoint(x: 30, y: 88)); c.strokePath()
            c.move(to: CGPoint(x: 58, y: 8)); c.addLine(to: CGPoint(x: 54, y: 88)); c.strokePath()
            for y in [24.0, 38.0, 52.0] { c.setFillColor(Palette.gold.cgColor); c.fillEllipse(in: CGRect(x: 39, y: y, width: 6, height: 6)) }
            outline(c, body)
            inked(c, ellipse(42, 70, 8, 8), Palette.red, line: 3)
        }
    }

    static func vampireArm() -> SKTexture {
        texture("vampire-arm", armSize) { c in
            inked(c, ellipse(15, 14, 10, 11), NSColor(srgbRed: 0.9, green: 0.92, blue: 0.95, alpha: 1))
            inked(c, rounded(CGRect(x: 5, y: 20, width: 20, height: 46), 10), NSColor(white: 0.1, alpha: 1))
            inked(c, rounded(CGRect(x: 4, y: 20, width: 22, height: 8), 4), .white, line: 3)
        }
    }

    static func vampireLeg() -> SKTexture {
        texture("vampire-leg", legSize) { c in
            inked(c, rounded(CGRect(x: 7, y: 16, width: 18, height: 38), 7), NSColor(white: 0.12, alpha: 1))
            inked(c, rounded(CGRect(x: 3, y: 3, width: 28, height: 16), 8), NSColor(white: 0.05, alpha: 1))
            c.setFillColor(NSColor.white.withAlphaComponent(0.7).cgColor)
            c.fillEllipse(in: CGRect(x: 18, y: 10, width: 8, height: 4))
        }
    }

    static let capeSize = CGSize(width: 160, height: 190)

    /// A long black cape with a colored lining and a high collar; the shoulder line is at 150 of 190.
    static func vampireCape(_ lining: Int) -> SKTexture {
        texture("vampire-cape-\(lining)", capeSize) { c in
            let liningColor = [Palette.red, Costumes.witch[0], Costumes.witch[4]][lining % 3]
            // Collar points rising beside the head
            for side in [-1.0, 1.0] {
                let collar = CGMutablePath()
                collar.move(to: CGPoint(x: 80 + side * 26, y: 144))
                collar.addLine(to: CGPoint(x: 80 + side * 66, y: 188))
                collar.addQuadCurve(to: CGPoint(x: 80 + side * 44, y: 140), control: CGPoint(x: 80 + side * 62, y: 156))
                collar.closeSubpath()
                inked(c, collar, liningColor, line: 4)
            }
            let cape = CGMutablePath()
            cape.move(to: CGPoint(x: 46, y: 150)); cape.addLine(to: CGPoint(x: 114, y: 150))
            cape.addQuadCurve(to: CGPoint(x: 156, y: 6), control: CGPoint(x: 150, y: 80))
            for i in 0..<4 {
                let x0 = 156 - CGFloat(i) * 38
                cape.addQuadCurve(to: CGPoint(x: x0 - 38, y: 6), control: CGPoint(x: x0 - 19, y: 22))
            }
            cape.addQuadCurve(to: CGPoint(x: 46, y: 150), control: CGPoint(x: 10, y: 80))
            cape.closeSubpath()
            inked(c, cape, NSColor(white: 0.08, alpha: 1))
            // The lining shows along the edges
            c.saveGState(); c.addPath(cape); c.clip()
            c.setStrokeColor(liningColor.cgColor); c.setLineWidth(10)
            c.move(to: CGPoint(x: 46, y: 150)); c.addQuadCurve(to: CGPoint(x: 4, y: 6), control: CGPoint(x: 10, y: 80)); c.strokePath()
            c.move(to: CGPoint(x: 114, y: 150)); c.addQuadCurve(to: CGPoint(x: 156, y: 6), control: CGPoint(x: 150, y: 80)); c.strokePath()
            c.restoreGState()
            outline(c, cape)
        }
    }

    // MARK: - Halloween props

    static let pistolSize = CGSize(width: 44, height: 96)

    /// A flintlock pistol, barrel up (held like the sword).
    static func pistol() -> SKTexture {
        texture("pistol", pistolSize) { c in
            let grip = CGMutablePath()
            grip.move(to: CGPoint(x: 14, y: 30)); grip.addLine(to: CGPoint(x: 32, y: 30))
            grip.addQuadCurve(to: CGPoint(x: 34, y: 4), control: CGPoint(x: 38, y: 16))
            grip.addLine(to: CGPoint(x: 12, y: 8)); grip.closeSubpath()
            inked(c, grip, Palette.wood, line: 4)
            inked(c, rounded(CGRect(x: 15, y: 26, width: 16, height: 66), 5), Spooky.iron, line: 4)
            inked(c, rounded(CGRect(x: 26, y: 30, width: 14, height: 12), 3), Palette.gold, line: 3)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 19, y: 86, width: 8, height: 6))
        }
    }

    static let macheteSize = CGSize(width: 40, height: 124)

    static func machete() -> SKTexture {
        texture("machete", macheteSize) { c in
            inked(c, rounded(CGRect(x: 13, y: 2, width: 14, height: 30), 5), NSColor(white: 0.12, alpha: 1), line: 4)
            let blade = CGMutablePath()
            blade.move(to: CGPoint(x: 12, y: 30)); blade.addLine(to: CGPoint(x: 28, y: 30))
            blade.addQuadCurve(to: CGPoint(x: 36, y: 112), control: CGPoint(x: 38, y: 70))
            blade.addQuadCurve(to: CGPoint(x: 12, y: 122), control: CGPoint(x: 30, y: 124))
            blade.closeSubpath()
            inked(c, blade, Costumes.steel, line: 4)
            c.setStrokeColor(Costumes.steelDark.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 16, y: 36)); c.addLine(to: CGPoint(x: 16, y: 116)); c.strokePath()
        }
    }

    static let graveCandleSize = CGSize(width: 40, height: 66)

    /// A red grave lantern with a burning candle inside.
    static func graveCandle() -> SKTexture {
        texture("grave-candle", graveCandleSize) { c in
            inked(c, rounded(CGRect(x: 6, y: 4, width: 28, height: 46), 6), Palette.red.withAlphaComponent(0.85), line: 4)
            c.setFillColor(Spooky.candle.cgColor)
            c.fillEllipse(in: CGRect(x: 13, y: 18, width: 14, height: 22))
            c.setFillColor(NSColor.white.cgColor)
            c.fillEllipse(in: CGRect(x: 17, y: 22, width: 6, height: 12))
            inked(c, rounded(CGRect(x: 4, y: 48, width: 32, height: 10), 4), Palette.gold, line: 3)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 12, y: 58)); c.addQuadCurve(to: CGPoint(x: 28, y: 58), control: CGPoint(x: 20, y: 70)); c.strokePath()
        }
    }

    // MARK: - Farm boy

    /// A belted tunic with a laced collar.
    static func tunic(_ color: Int) -> SKTexture {
        texture("tunic-\(color)", torsoSize) { c in
            let cloth = Costumes.farm[(color + 2) % Costumes.farm.count]
            let body = shirtPath()
            inked(c, body, cloth)
            // Hem below the belt
            let hem = CGMutablePath()
            hem.move(to: CGPoint(x: 12, y: 18)); hem.addLine(to: CGPoint(x: 72, y: 18))
            hem.addLine(to: CGPoint(x: 76, y: 2)); hem.addLine(to: CGPoint(x: 8, y: 2)); hem.closeSubpath()
            inked(c, hem, cloth, line: 4)
            // Rope belt
            c.setStrokeColor(Costumes.straw.blended(withFraction: 0.3, of: .brown)!.cgColor); c.setLineWidth(6)
            c.move(to: CGPoint(x: 8, y: 22)); c.addLine(to: CGPoint(x: 76, y: 22)); c.strokePath()
            c.move(to: CGPoint(x: 30, y: 22)); c.addLine(to: CGPoint(x: 26, y: 8)); c.strokePath()
            // Collar lacing
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 34, y: 88)); c.addLine(to: CGPoint(x: 42, y: 64)); c.addLine(to: CGPoint(x: 50, y: 88)); c.strokePath()
            c.setLineWidth(2)
            for y in [70.0, 78.0] { c.move(to: CGPoint(x: 38, y: y)); c.addLine(to: CGPoint(x: 46, y: y)); c.strokePath() }
        }
    }

    static func tunicArm(_ color: Int, skin: Int) -> SKTexture {
        texture("tunic-arm-\(color)-\(skin)", armSize) { c in
            inked(c, ellipse(15, 14, 11, 11), Palette.skins[skin % Palette.skins.count])
            inked(c, rounded(CGRect(x: 5, y: 20, width: 20, height: 46), 10), Costumes.farm[(color + 2) % Costumes.farm.count])
            inked(c, rounded(CGRect(x: 4, y: 20, width: 22, height: 9), 4), Costumes.linen, line: 3)
        }
    }

    static func farmBoyLeg(_ pants: Int) -> SKTexture {
        texture("farm-boy-leg-\(pants)", legSize) { c in
            let hose = [Costumes.leather, NSColor(srgbRed: 0.35, green: 0.4, blue: 0.25, alpha: 1), NSColor(srgbRed: 0.5, green: 0.42, blue: 0.32, alpha: 1)]
            inked(c, rounded(CGRect(x: 7, y: 20, width: 18, height: 34), 7), hose[pants % hose.count])
            inked(c, rounded(CGRect(x: 4, y: 3, width: 26, height: 26), 8), Costumes.leather.blended(withFraction: 0.3, of: .black)!)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(2.5)
            c.move(to: CGPoint(x: 6, y: 24)); c.addLine(to: CGPoint(x: 28, y: 24)); c.strokePath()
        }
    }

    static let strawHatSize = CGSize(width: 170, height: 80)

    static func strawHat() -> SKTexture {
        texture("straw-hat", strawHatSize) { c in
            inked(c, ellipse(85, 22, 82, 17), Costumes.straw)
            let crown = rounded(CGRect(x: 47, y: 20, width: 76, height: 50), 22)
            inked(c, crown, Costumes.straw)
            c.saveGState(); c.addPath(crown); c.clip()
            c.setFillColor(Palette.red.cgColor)
            c.fill(CGRect(x: 0, y: 22, width: 170, height: 10))
            c.restoreGState()
            outline(c, crown)
            c.setStrokeColor(Costumes.straw.blended(withFraction: 0.4, of: .brown)!.cgColor); c.setLineWidth(2)
            for x in stride(from: 20.0, through: 150, by: 14) where x < 50 || x > 120 {
                c.move(to: CGPoint(x: x, y: 14)); c.addLine(to: CGPoint(x: x + 4, y: 30)); c.strokePath()
            }
        }
    }
}
