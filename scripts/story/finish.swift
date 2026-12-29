// Portrait finish for the short. Use the same source once for each subtitle language.
// Run on macOS, where the game artwork is produced. All caption times are in seconds.
import Foundation
import AppKit
import CoreImage
import CoreText
import ImageIO

let args = CommandLine.arguments
let english = args[1] == "en"
let withCaptions = args[1] != "clean"
let frameRate = 12
let width = 540, height = 960
let rect = CGRect(x: 0,y: 0,width: width,height: height)
let canvas = CGColorSpace(name: CGColorSpace.sRGB)!
let studio = CIContext(options: [.cacheIntermediates:false, .useSoftwareRenderer:true])
let here = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let raw = here.appendingPathComponent("build/story")
struct Caption {
    var lo: CGFloat, hi: CGFloat, elf: Bool, ru: [String], en: [String]
    init(_ a: CGFloat, _ b: CGFloat, _ e: Bool, _ r: [String], _ n: [String]) {
        lo=a;hi=b;elf=e;ru=r;en=n
    }
}
let lines = [
    Caption(0.38,2.70,true,["Санта! До полуночи","минута!"],["Santa! One minute","to midnight!"]),
    Caption(2.75,4.99,true,["А у нас ещё","тридцать городов!"],["And we still have","thirty towns to go!"]),
    Caption(5.18,6.88,false,["Тилли, дай-ка мне","кончик этой минуты."],["Tilly, hand me the end","of that minute."]),
    Caption(6.95,8.09,true,["Зачем?"],["What for?"]),
    Caption(8.14,9.83,false,["Завяжем её","в петельку."],["Let’s tie it","in a little loop."]),
    Caption(11.76,14.14,true,["Санта, за тобой","кто-то летит!"],["Santa, someone’s","following you!"]),
    Caption(14.21,16.83,false,["Это я, Тилли.","Пару секунд назад."],["It’s me, Tilly.","A few seconds ago."])
]
func ramp(_ a:CGFloat,_ z:CGFloat,_ t:CGFloat) -> CGFloat {
    let u = max(0,min(1,(t-a)/(z-a)))
    return u*u*(3-2*u)
}
func rgba(_ r:CGFloat,_ g:CGFloat,_ b:CGFloat,_ a:CGFloat=1)->CGColor {
    CGColor(colorSpace:canvas,components:[r,g,b,a])!
}
let night = rgba(0.009,0.041,0.119,0.88)
let pale = rgba(1,0.976,0.898)
let gold = rgba(1,0.828,0.491)
let baseFont = NSFont(name:"Georgia-Bold",size:30) ?? .boldSystemFont(ofSize:30)
func title(_ str:String, _ speaker:Bool, _ y:CGFloat, _ ctx:CGContext) {
    let f = speaker ? NSFont.systemFont(ofSize:14.5,weight:.heavy) : baseFont
    let att = NSAttributedString(string:str, attributes: [
        .font:f,.kern:speaker ? 3.5 : -0.28,
        .foregroundColor:NSColor(cgColor:speaker ? gold : pale)!
    ])
    let line=CTLineCreateWithAttributedString(att)
    let w = CGFloat(CTLineGetTypographicBounds(line,nil,nil,nil))
    let scale=min(1,486/max(w,1))
    ctx.saveGState()
    ctx.translateBy(x:270,y:y)
    ctx.scaleBy(x:scale,y:scale)
    ctx.textMatrix = .identity
    ctx.textPosition=CGPoint(x:-w/2,y:0)
    ctx.setShadow(offset:CGSize(width:0,height:-2),blur:6,color:rgba(0,0,0,0.96))
    CTLineDraw(line,ctx)
    if speaker {
        ctx.setFillColor(gold)
        for d in [-1.0,1.0] {
            let x = d*(w*0.5+15)
            ctx.beginPath()
            ctx.move(to:CGPoint(x:x-3.6,y:5))
            ctx.addLine(to:CGPoint(x:x,y:10))
            ctx.addLine(to:CGPoint(x:x+3.6,y:5))
            ctx.addLine(to:CGPoint(x:x,y:0))
            ctx.closePath()
            ctx.fillPath()
            ctx.fill(CGRect(x:d>0 ? x+9:x-50,y:4.5,width:41,height:1))
        }
    }
    ctx.restoreGState()
}
func layer(_ t:CGFloat, _ ctx: CGContext) {
    if withCaptions, let item = lines.first(where: { t >= $0.lo && t < $0.hi }) {
        let intro = ramp(item.lo,item.lo+0.13,t), outro = 1-ramp(item.hi-0.12,item.hi,t)
        let intensity = min(intro,outro)
        let a = english ? item.en : item.ru
        let who = item.elf ? (english ? "TILLY" : "ТИЛЛИ") : (english ? "SANTA" : "САНТА")
        let g=CGGradient(colorsSpace:canvas,colors:[night,rgba(0.02,0.045,0.136,0.72),rgba(0.02,0.048,0.122,0)] as CFArray,locations:[0,0.45,1])!
        ctx.saveGState()
        ctx.setAlpha(0.78+0.22*intensity)
        ctx.drawLinearGradient(g,start:CGPoint(x:0,y:0),end:CGPoint(x:0,y:277),options:[])
        ctx.setAlpha(intensity)
        ctx.translateBy(x:0,y:-7*(1-intro))
        let top:CGFloat = a.count>1 ? 127:104
        title(who,true,top+43,ctx)
        for (idx,line) in a.enumerated(){ title(line,false,top-CGFloat(idx)*38,ctx) }
        ctx.restoreGState()
    }
    let flash = ramp(9.65,10.0,t)*(1-ramp(10.0,10.36,t))
    if flash>0 {
        ctx.setFillColor(rgba(1,0.923,0.704,flash*0.95))
        ctx.fill(rect)
    }
    let fade = ramp(16.68,16.986,t)
    if fade>0 {
        ctx.setFillColor(rgba(0.022,0.054,0.096,fade))
        ctx.fill(rect)
    }
}
func paint(_ path:URL, _ t:CGFloat, _ test:URL?) {
    guard let input=CIImage(contentsOf:path,options:[.colorSpace:canvas]) else {fatalError(path.path)}
    let resize = input.transformed(by:CGAffineTransform(scaleX:rect.width/input.extent.width,y:rect.height/input.extent.height))
    let picture = resize.clampedToExtent().applyingFilter("CIBloom",parameters:[kCIInputIntensityKey:0.245,kCIInputRadiusKey:11.3]).cropped(to:rect)
          .applyingFilter("CIVignette",parameters:[kCIInputIntensityKey:0.45,kCIInputRadiusKey:1.6])
    guard let cg=studio.createCGImage(picture,from:rect,format:.RGBA8,colorSpace:canvas),
          let ctx=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:canvas,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue) else {fatalError("RGB context")}
    ctx.draw(cg,in:rect)
    layer(t,ctx)
    if let test {
        let d=CGImageDestinationCreateWithURL(test as CFURL,"public.png" as CFString,1,nil)!
        CGImageDestinationAddImage(d,ctx.makeImage()!,nil)
        precondition(CGImageDestinationFinalize(d))
    } else {
        FileHandle.standardOutput.write(Data(bytesNoCopy:ctx.data!,count:width*height*4,deallocator:.none))
    }
}
if args.count>2 {
    paint(here.appendingPathComponent(args[2]),CGFloat(Double(args[3])!),here.appendingPathComponent(args[4]))
} else {
    var n=0
    for (name,length) in [("tilly",5),("watch",5),("flight",7)] {
        for idx in 0..<(length*frameRate) {
            autoreleasepool {
                let file=String(format:"frame-%04d.png",idx)
                paint(raw.appendingPathComponent(name).appendingPathComponent(file),CGFloat(n)/CGFloat(frameRate),nil)
                n += 1
            }
        }
    }
}
