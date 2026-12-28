import UIKit
import SwiftUI

extension Vec2 {
    var cg: CGPoint { CGPoint(x: x, y: y) }
}

extension UIColor {
    convenience init(winter hex: Int, _ alpha: CGFloat = 1) {
        self.init(red: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
                  blue: CGFloat(hex & 255) / 255, alpha: alpha)
    }
}

struct FlightProjection: Equatable {
    let frame: CGRect
    init(_ size: CGSize, insets: UIEdgeInsets) {
        let usable = CGRect(origin: .zero, size: size).inset(by: insets)
        let scale = max(0, min(usable.width / 1000, usable.height / 1500))
        frame = CGRect(x: usable.midX - 500 * scale, y: usable.midY - 750 * scale,
                       width: 1000 * scale, height: 1500 * scale)
    }
    func point(_ p: CGPoint, tracking: Bool) -> Vec2? {
        guard frame.width > 0, tracking || frame.contains(p) else { return nil }
        return Vec2(x: (p.x - frame.minX) * 1000 / frame.width, y: (frame.maxY - p.y) * 1500 / frame.height)
            .clamped(minX: 52, minY: 52, maxX: 948, maxY: 1448)
    }
}

@MainActor
enum TownPainting {
    static let size = CGSize(width: 1560, height: 2460)
    static let palettes: [(Int,Int)] = [
        (0x91b9d0,0x285071),(0x8b9bbe,0x394760),(0xb3a6ad,0x515e7a),(0xa2b2bb,0x206074),(0x88b1ae,0x175264),
        (0xafa3bd,0x4e426a),(0x9babb6,0x3c5667),(0x8fb8c6,0x275078),(0xb5a09a,0x574369),(0xb0b4da,0x5c6290),
        (0x91b9ca,0x285578),(0x96acbb,0x36516d),(0xb49a9b,0x633c53),(0xb7bebf,0x48617b),(0xb9cacc,0x41616b),
        (0xa6b8d5,0x4f5170),(0x86b5d1,0x315080),(0x9bbad2,0x254774),(0xb99887,0x594973),(0xc59a88,0x593956),
        (0xd2a585,0x684553),(0xd6ad87,0x576281),(0xbb9a88,0x4c546a),(0xd4b18c,0x65515d),(0xa6acb1,0x57455b),
        (0x9099ba,0x4a4268),(0x80afa9,0x235270),(0xb9aecb,0x50467c),(0x8eabc1,0x293d62),(0xc78967,0x643849)
    ]
    static func render(_ city: City, lit: Bool = false, postcard: Bool = false) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.opaque = true
        format.scale = postcard ? 0.48 : 1
        let n = city.number
        let (ground, shadow) = palettes[n-1]
        var rng = SplitMix64(seed: city.seed)
        func rnd(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &rng) }
        return UIGraphicsImageRenderer(size: size, format: format).image { canvas in
            let c = canvas.cgContext
            c.translateBy(x: 280, y: 1980)
            c.scaleBy(x: 1, y: -1)
            func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: Int, _ alpha: Double = 1) {
                c.setFillColor(UIColor(winter: color, alpha).cgColor)
                c.fillEllipse(in: CGRect(x:x-w/2,y:y-h/2,width:w,height:h))
            }
            func glow(_ point: CGPoint, _ radius: Double, _ color: Int, _ opacity: Double) {
                let list = [UIColor(winter: color,opacity).cgColor,UIColor(winter:color,0).cgColor]
                let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: list as CFArray, locations: [0,1])!
                c.drawRadialGradient(grad,startCenter:point,startRadius:0,endCenter:point,endRadius:radius,options:[])
            }
            func paint(_ key: String, _ x: Double, _ y: Double, _ w: Double, _ a: Double = 1, _ angle: Double = 0) {
                guard let pic = UIImage(named: key) else { return }
                c.saveGState()
                c.translateBy(x:x,y:y)
                c.rotate(by:angle)
                c.scaleBy(x:1,y:-1)
                pic.draw(in:CGRect(x:-w/2,y:-w/2,width:w,height:w),blendMode:.normal,alpha:a)
                c.restoreGState()
            }
            func stroke(_ p: CGPath, _ w: Double, _ color: Int, _ a: Double = 1) {
                c.setLineCap(.round)
                c.setLineJoin(.round)
                c.setLineWidth(w)
                c.setStrokeColor(UIColor(winter:color,a).cgColor)
                c.addPath(p)
                c.strokePath()
            }
            func road(_ p: CGPath, _ w: Double) {
                stroke(p,w+9,0xeaf7ff,0.23)
                stroke(p,w,shadow,0.53)
                stroke(p,w-7,ground,0.34)
                c.saveGState()
                c.setLineDash(phase:0,lengths:[4,20])
                stroke(p,2,0xffefd2,0.4)
                c.restoreGState()
            }
            c.setFillColor(UIColor(winter:ground).cgColor)
            c.fill(CGRect(x:-280,y:-480,width:size.width,height:size.height))
            for _ in 0..<78 {
                let x=rnd(-240,1250), y=rnd(-320,1800)
                glow(CGPoint(x:x,y:y),rnd(90,300),rng.next()%3==0 ? 0xffedc8 : shadow,0.22)
            }
            let angle = [0.32,-0.21,0.61,0.11,-0.44,0.69,0.23][n%7]
            c.saveGState()
            c.translateBy(x:500,y:750)
            c.rotate(by: n==29 ? -0.28 : angle)
            if [2,6,9,10,13,15,20,24,30].contains(n) {
                for r in [219,411,684,861] {
                    let r=Double(r)
                    road(CGPath(ellipseIn:CGRect(x:-r,y:-1.1*r,width:2*r,height:2.2*r),transform:nil),32)
                }
                for i in 0..<7 {
                    let p=CGMutablePath()
                    p.move(to:.zero)
                    p.addLine(to:CGPoint(x:1300,y:0))
                    road(p,27)
                    c.rotate(by:.pi*2/7)
                    _ = i
                }
            } else {
                for _ in 0...1 {
                    for k in -7...7 {
                        let p=CGMutablePath()
                        let x=Double(k)*(n==29 ? 139 : 201)
                        p.move(to:CGPoint(x:x,y:-1500))
                        p.addLine(to:CGPoint(x:x,y:1500))
                        road(p,k.isMultiple(of:3) ? 37 : 21)
                    }
                    c.rotate(by:.pi/2)
                }
            }
            c.restoreGState()
            let river = CGMutablePath()
            let channel: Double
            switch n {
            case 1:
                channel=223
                river.move(to:CGPoint(x:90,y:1900))
                river.addCurve(to:CGPoint(x:1180,y:-440),control1:CGPoint(x:980,y:1150),control2:CGPoint(x:60,y:480))
            case 29:
                channel=338
                river.move(to:CGPoint(x:-380,y:1150))
                river.addCurve(to:CGPoint(x:1410,y:-30),control1:CGPoint(x:84,y:820),control2:CGPoint(x:108,y:11))
                river.move(to:CGPoint(x:1080,y:1850))
                river.addCurve(to:CGPoint(x:600,y:65),control1:CGPoint(x:600,y:950),control2:CGPoint(x:1250,y:610))
            case 19:
                channel=201
                river.move(to:CGPoint(x:76,y:1820))
                river.addCurve(to:CGPoint(x:500,y:750),control1:CGPoint(x:1170,y:1350),control2:CGPoint(x:811,y:1000))
                river.addCurve(to:CGPoint(x:1010,y:-300),control1:CGPoint(x:-380,y:100),control2:CGPoint(x:920,y:80))
            case 2,6,13,15,20,21,24,25,26,30:channel=0
            default:
                channel=[3,4,5,7,12,22,23,27].contains(n) ? 232 : 143
                let x=city.landmarks.first?.position.x ?? 500
                river.move(to:CGPoint(x:x+240*sin(Double(n)),y:-395))
                river.addCurve(to:CGPoint(x:x-345*cos(Double(n)),y:1905),
                               control1:CGPoint(x:x+420*cos(Double(n)),y:473),control2:CGPoint(x:x-410*sin(Double(n)),y:1000))
            }
            if channel>0 {
                stroke(river,channel+38,shadow,0.55)
                stroke(river,channel+22,city.warm ? 0xdcb38b : 0xd1e3ec)
                stroke(river,channel+7,0x32617d)
                stroke(river,channel,n==19 ? 0x237786 : 0x214c70)
                stroke(river,channel-30,0x153d62,0.56)
                c.saveGState()
                c.addPath(river)
                c.setLineWidth(channel)
                c.replacePathWithStrokedPath()
                c.clip()
                for _ in 0..<1100 {
                    let x=rnd(-220,1220),y=rnd(-300,1800)
                    oval(x,y,rnd(7,58),rnd(1,4),0x8ad7d9,rnd(0.13,0.45))
                }
                c.restoreGState()
            }
            let water = river.copy(strokingWithWidth:channel+18,lineCap:.round,lineJoin:.round,miterLimit:2)
            func plot(_ p:Vec2, _ w:Double) {
                oval(p.x,p.y-16,w+12,w*0.88,shadow,0.92)
                oval(p.x,p.y-9,w+4,w*0.88,city.warm ? 0xe4bc97 : 0xe0eff2)
                oval(p.x,p.y-5,w,w*0.87,ground)
                glow(p.cg,w*0.48,0xfffcf4,0.44)
            }
            for house in city.houses { plot(house.position,174) }
            for _ in 0..<(n==29 ? 168 : 224) {
                let p=Vec2(x:rnd(-244,1244),y:rnd(-333,1805))
                if water.contains(p.cg) || city.houses.contains(where:{ $0.position.distance(to:p)<123 }) ||
                    city.landmarks.contains(where:{ $0.position.distance(to:p)<113 }) || p.distance(to:city.arrival)<93 { continue }
                let w=rnd(40,99)
                oval(p.x+6,p.y-12,w*0.86,w*0.65,shadow,0.55)
                if !city.warm && n != 29 && rng.next()%5<3 {
                    paint("pine",p.x,p.y,w,0.87)
                } else {
                    let key = city.warm ? "adobe" : "cottage\(rng.next()%4+1)"
                    paint(key,p.x,p.y,w,0.73,rnd(-0.48,0.48))
                }
            }
            for _ in 0..<220 {
                let p=CGPoint(x:rnd(-180,1180),y:rnd(-290,1720))
                if water.contains(p) {continue}
                glow(p,19,0xffbc58,0.6)
                oval(p.x,p.y,5,6,0xffe5ad)
            }
            c.setFillColor(UIColor(winter:0x10315a,0.27).cgColor)
            c.fill(CGRect(x:-280,y:-480,width:size.width,height:size.height))
            let center = landmarkPosition(city)
            if n == 1 {
                paint("city01b",419,1095,204)
                paint("city01c",732,212,169)
            }
            if n == 29 {
                plot(Vec2(x:283,y:336),184)
                paint("city29b",573,254,252)
                paint("city29d",535,985,235)
            }
            let anchor = String(format:"city%02da",n)
            let span: Double = n==1 ? 362 : (n==29 ? 292 : city.landmarks.isEmpty ? 291 : 223)
            let baseY = center.y-(city.landmarks.isEmpty ? 0 : n==29 ? 90 : 55)
            oval(center.x+7,baseY-22,span*0.83,span*0.45,0x102e51,0.36)
            paint(anchor,center.x+(n==29 ? 24 : 0),baseY,span)
            if city.landmarks.count == 2 {
                let high=city.landmarks[1].position
                paint(n==28 ? "city02a" : "city29c",high.x,high.y-60,213)
            }
            for house in city.houses {
                let p=house.position
                oval(p.x+8,p.y-47,140,90,0x172f4a,0.47)
                if lit {
                    glow(p.cg,128,0xffb456,0.96)
                    paint(houseArt(city,house.id,true),p.x,p.y-13,165)
                }
            }
            let colors=[UIColor.clear.cgColor,UIColor(winter:0x081c33,0.2).cgColor,UIColor(winter:0x0d223b,0.96).cgColor]
            let vignette=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors as CFArray,locations:[0,0.73,1])!
            c.saveGState()
            c.translateBy(x:500,y:750)
            c.scaleBy(x:1,y:1.51)
            c.drawRadialGradient(vignette,startCenter:.zero,startRadius:300,endCenter:.zero,endRadius:816,options:.drawsAfterEndLocation)
            c.restoreGState()
        }
    }

    static func houseArt(_ city: City, _ id: Int, _ lit: Bool) -> String {
        if city.warm && (city.number==30 || id.isMultiple(of:2)) {return lit ? "sunlit" : "adobe"}
        return (lit ? "lit" : "cottage") + String((city.number+id)%4+1)
    }

    static func landmarkPosition(_ city: City) -> Vec2 {
        if let tower=city.landmarks.first { return tower.position }
        switch city.number {
        case 1:return Vec2(x:502,y:712)
        case 2:return Vec2(x:536,y:857)
        case 3:return Vec2(x:492,y:663)
        case 4:return Vec2(x:499,y:827)
        case 5:return Vec2(x:476,y:764)
        case 6:return Vec2(x:556,y:904)
        case 8:return Vec2(x:447,y:793)
        case 17:return Vec2(x:439,y:682)
        case 20:return Vec2(x:470,y:777)
        default:return Vec2(x:475,y:602)
        }
    }
}

struct CityCard: View {
    let city: City
    @State private var painting: UIImage?
    var body: some View {
        ZStack {
            Color(red:0.11,green:0.23,blue:0.34)
            if let painting { Image(uiImage:painting).resizable().scaledToFill() }
        }
        .clipped()
        .task(id:city.id) { painting = TownPainting.render(city,lit:true,postcard:true) }
    }
}
