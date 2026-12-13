import AppKit
// Draws the app icon: a mini GRE calculator on a macOS-style rounded tile.
let S: CGFloat = 1024
let img = NSImage(size: NSSize(width: S, height: S))
img.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext
func rr(_ r: NSRect, _ rad: CGFloat) -> NSBezierPath { NSBezierPath(roundedRect: r, xRadius: rad, yRadius: rad) }
func c(_ h: UInt32) -> NSColor { NSColor(srgbRed: CGFloat(h>>16&255)/255, green: CGFloat(h>>8&255)/255, blue: CGFloat(h&255)/255, alpha: 1) }

// tile with soft shadow
let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: NSColor.black.withAlphaComponent(0.35).cgColor)
c(0xd3d3d5).setFill(); rr(tile, 186).fill()
ctx.restoreGState()
NSGradient(starting: c(0xe2e2e4), ending: c(0xc6c6c8))!.draw(in: rr(tile, 186), angle: -90)

// display
let pad: CGFloat = 92
let disp = NSRect(x: 100+pad, y: 924-pad-130, width: 824-2*pad, height: 130)
NSColor.white.setFill(); rr(disp, 22).fill()
let para = NSMutableParagraphStyle(); para.alignment = .right
("0." as NSString).draw(in: disp.insetBy(dx: 30, dy: 12).offsetBy(dx: 0, dy: -4),
    withAttributes: [.font: NSFont(name: "Arial-BoldMT", size: 96) ?? .boldSystemFont(ofSize: 96), .foregroundColor: NSColor.black, .paragraphStyle: para])

// keys: 5 columns x 4 rows (navy / blue / orange / white like the real one)
let navy = c(0x1f4a68), blue = c(0x3c77a5), orange = c(0xd0692b), white = NSColor.white
let rows: [[NSColor]] = [
    [navy, navy, navy, blue, blue],
    [white, white, white, blue, orange],
    [white, white, white, blue, orange],
    [white, white, white, blue, navy],
]
let gap: CGFloat = 22, gridW = 824-2*pad
let kw = (gridW - 4*gap)/5, kh: CGFloat = 96
var y = disp.minY - 36 - kh
for row in rows {
    for (i, col) in row.enumerated() {
        let r = NSRect(x: 100+pad + CGFloat(i)*(kw+gap), y: y, width: kw, height: kh)
        col.setFill(); rr(r, 18).fill()
        if col == white { c(0x9a9a9c).setStroke(); let p = rr(r.insetBy(dx: 1.5, dy: 1.5), 17); p.lineWidth = 3; p.stroke() }
    }
    y -= kh + gap
}
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
