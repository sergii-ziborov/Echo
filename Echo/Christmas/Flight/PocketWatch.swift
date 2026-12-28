import SwiftUI

struct PocketWatch:View {
    let date:Date
    let russian:Bool
    var rewind:Double=0
    var final=false
    var crownTurns:Int=0
    var body:some View {
        GeometryReader { geo in
            let w=min(geo.size.width,geo.size.height)
            let calendar=Calendar(identifier:.gregorian)
            let clock=Calendar.current.dateComponents([.hour,.minute,.second],from:date)
            let year=calendar.component(.year,from:NewYear.target(at:date))
            let left=NewYear.remaining(at:date)
            let minute=Double(clock.minute ?? 0)+Double(clock.second ?? 0)/60
            let hour=Double((clock.hour ?? 0)%12)+minute/60
            let time=String(format:"%03d %@ %02d:%02d:%02d",left.days,russian ? "д" : "d",left.hours,left.minutes,left.seconds)
            ZStack {
                Circle().stroke(.brown,lineWidth:w*0.023).frame(width:w*0.14,height:w*0.14).offset(y:-w*0.55)
                RoundedRectangle(cornerRadius:w*0.02).fill(LinearGradient(colors:[.brown,.winterGold,.brown],startPoint:.leading,endPoint:.trailing))
                    .frame(width:w*0.12,height:w*0.089)
                    .overlay(Image(systemName:"line.3.horizontal").font(.system(size:w*0.072)).foregroundStyle(.brown).rotationEffect(.degrees(-rewind*360 + Double(crownTurns)*360)))
                    .offset(y:-w*0.517)
                Image(uiImage:UIImage(named:"watchface") ?? UIImage()).resizable().scaledToFit()
                Text("XII").font(.system(size:w*0.058,weight:.black,design:.serif)).offset(y:-w*0.281)
                Text(String(year)).font(.system(size:w*0.078,weight:.bold,design:.serif)).offset(y:-w*0.179)
                if final {
                    ForEach(0..<30,id:\.self) { index in
                        Circle().fill(Color.orange).frame(width:w*0.022).offset(y:-w*0.36).rotationEffect(.degrees(Double(index)*12))
                    }
                }
                hand(w,0.218,0.027,30*hour-45*rewind,.winterInk)
                hand(w,0.317,0.019,6*minute-540*rewind,.winterInk)
                hand(w,0.353,0.007,Double(clock.second ?? 0)*6-720*rewind,.winterRed)
                Circle().fill(Color.winterGold).frame(width:w*0.061).overlay(Circle().stroke(.brown,lineWidth:2))
                Text(verbatim:time)
                    .font(.system(size:w*0.052,weight:.semibold,design:.monospaced))
                    .foregroundStyle(Color.winterCream).lineLimit(1).minimumScaleFactor(0.7)
                    .frame(width:w*0.48,height:w*0.094)
                    .background(.black.opacity(0.84),in:RoundedRectangle(cornerRadius:w*0.02))
                    .overlay(RoundedRectangle(cornerRadius:w*0.02).stroke(.brown,lineWidth:1.5)).offset(y:w*0.188)
                Circle().trim(from:0.55,to:0.76).stroke(.white.opacity(0.63),style:StrokeStyle(lineWidth:w*0.018,lineCap:.round))
                    .frame(width:w*0.78,height:w*0.78)
            }
            .foregroundStyle(Color.winterInk)
            .frame(width:w,height:w)
            .position(x:geo.size.width/2,y:geo.size.height/2)
            .accessibilityElement(children:.ignore)
            .accessibilityLabel(russian ? "До Нового года" : "Until New Year")
            .accessibilityValue(time)
        }
    }
    private func hand(_ w:Double,_ length:Double,_ width:Double,_ deg:Double,_ color:Color)->some View {
        Capsule().fill(color).frame(width:w*width,height:w*length).offset(y:-w*length*0.47).rotationEffect(.degrees(deg))
    }
}

struct WatchTransition:View {
    let started:Date
    let duration:Double
    let next:City?
    let russian:Bool
    let reduce:Bool
    let final:Bool
    let skip:()->Void
    var body:some View {
        GeometryReader { geo in
            TimelineView(.animation) { frame in
                let age=frame.date.timeIntervalSince(started)
                let t=age*3.6/duration
                let width=min(geo.size.width*0.72,geo.size.height*0.49)
                let rise=reduce ? 1 : ease((t-0.95)/0.55)-ease((t-2.95)/0.65)
                let turn=reduce ? (t>1.7 ? 1.0 : 0.0) : ease((t-1.50)/0.85)
                ZStack {
                    Color.winterInk.opacity(0.34*rise)
                    if let next, t>2.35 {
                        Image(uiImage:UIImage(named:String(format:"city%02da",next.number)) ?? UIImage())
                            .resizable().scaledToFit().opacity(ease((t-2.35)/0.6)).frame(width:width*0.95).offset(y:-width*0.64)
                    }
                    ZStack {
                        ForEach(0..<9,id:\.self) { i in
                            Capsule().stroke(Color.winterGold,lineWidth:4)
                                .frame(width:width*0.057,height:width*0.087)
                                .rotationEffect(.degrees(Double(i)*9-84))
                                .offset(x:Double(i-4)*width*0.058,y:-width*(0.59-0.013*Double((i-4)*(i-4))))
                        }
                        mitten(width).rotationEffect(.degrees(-26)).offset(x:-width*0.32,y:width*0.31)
                        PocketWatch(date:started,russian:russian,rewind:turn,final:final).frame(width:width,height:width)
                        Circle().fill(LinearGradient(colors:[.winterGold,.brown,.winterGold],startPoint:.topLeading,endPoint:.bottomTrailing))
                            .overlay(Circle().inset(by:10).stroke(.brown,lineWidth:3))
                            .overlay(Image(systemName:"snowflake").font(.system(size:width*0.31)).foregroundStyle(.brown))
                            .frame(width:width,height:width)
                            .rotation3DEffect(.degrees(-min(164,ease((t-1.12)/0.53)*164)),axis:(0,1,0),anchor:.leading)
                            .opacity(reduce ? 0 : 1)
                        if !reduce {
                            mitten(width).scaleEffect(0.68).rotationEffect(.degrees(-74+turn*22))
                                .offset(x:width*(1.6-1.29*sin(Double.pi*turn)),y:-width*0.52)
                        }
                    }
                    .shadow(color:.black.opacity(0.25),radius:8,y:7)
                    .offset(y:(1-rise)*geo.size.height)
                    .opacity(reduce ? min(1,t*2) : 1)
                    if let next,t>2.8 {
                        Text(russian ? next.russianName : next.name)
                            .font(.system(.title,design:.serif,weight:.bold)).foregroundStyle(Color.winterCream)
                            .padding().background(.ultraThinMaterial,in:Capsule()).offset(y:geo.size.height*0.28)
                    }
                }.frame(width:geo.size.width,height:geo.size.height)
            }
        }.ignoresSafeArea().contentShape(Rectangle()).onTapGesture { if Date().timeIntervalSince(started)>=0.4 {skip()} }
    }
    private func ease(_ x:Double)->Double {let u=min(1,max(0,x));return u*u*(3-2*u)}
    private func mitten(_ w:Double)->some View {
        ZStack {
            Capsule().fill(LinearGradient(colors:[.red,.winterRed],startPoint:.leading,endPoint:.trailing)).frame(width:w*0.39,height:w*0.64)
            Capsule().fill(Color.winterRed).frame(width:w*0.16,height:w*0.26).rotationEffect(.degrees(32)).offset(x:w*0.19,y:w*0.01)
            Capsule().fill(Color.winterCream).frame(width:w*0.44,height:w*0.14).offset(y:w*0.25)
        }
    }
}
