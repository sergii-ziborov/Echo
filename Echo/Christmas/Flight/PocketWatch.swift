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

struct WatchTransition: View {
    let started: Date
    let duration: Double
    let next: City?
    let russian: Bool
    let reduce: Bool
    let final: Bool
    let skip: () -> Void

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1 / 60)) { frame in
                let t = frame.date.timeIntervalSince(started) * 3.6 / duration
                let width = min(geo.size.width * 0.72, geo.size.height * 0.46)
                let rise = reduce ? 1 : ease((t - 0.76) / 0.58) - ease((t - 2.89) / 0.61)
                let turn = reduce ? 0 : ease((t - 1.53) / 0.89)
                ZStack {
                    Color.polarNight.opacity(0.5 * rise)
                    if !reduce && t > 0.95 {
                        windingLight(width, turn: turn, t: t).opacity(rise)
                    }
                    instrument(width, t: t, turn: turn)
                        .rotationEffect(.degrees(reduce ? 0 : (1 - rise) * -17))
                        .shadow(color: .black.opacity(0.34), radius: 10, y: 8)
                        .offset(y: (1 - rise) * geo.size.height)
                        .opacity(reduce ? min(1, t * 2) : 1)
                    if let next, t > 2.46 {
                        destination(next, width: width)
                            .opacity(ease((t - 2.46) / 0.29))
                            .offset(y: reduce ? 0 : (ease((t - 2.55) / 0.65) - 1) * width * 0.78)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }.ignoresSafeArea().contentShape(Rectangle())
            .onTapGesture { if Date().timeIntervalSince(started) >= 0.4 { skip() } }
    }

    private func destination(_ city: City, width w: Double) -> some View {
        VStack(spacing: -w * 0.05) {
            StoryArt(String(format: "city%02da", city.number))
                .frame(width: w * 0.54, height: w * 0.54)
                .shadow(color: Color.winterGold.opacity(0.44), radius: 15)
            HStack(spacing: 11) {
                StoryStar()
                Text(russian ? city.russianName : city.name)
                    .font(.system(.title2, design: .serif, weight: .bold))
                    .lineLimit(1).minimumScaleFactor(0.6).foregroundStyle(Color.winterCream)
                StoryStar()
            }.padding(.horizontal, 24).padding(.vertical, 9)
                .background(Bookplate().fill(LinearGradient.velvet))
                .overlay(Bookplate().strokeBorder(LinearGradient.brass, lineWidth: 1.7))
        }.padding(.horizontal, 16).shadow(color: .black.opacity(0.47), radius: 6, y: 4)
    }

    private func instrument(_ w: Double, t: Double, turn: Double) -> some View {
        let reach = ease((t - 1.33) / 0.33) - ease((t - 2.22) / 0.35)
        let lid = ease((t - 1.16) / 0.49)
        return ZStack {
            ForEach(0..<12, id: \.self) { i in
                let step = Double(i) * 0.059
                Capsule().stroke(LinearGradient.brass, lineWidth: w * 0.011)
                    .frame(width: w * (i.isMultiple(of: 2) ? 0.047 : 0.026), height: w * 0.086)
                    .rotationEffect(.degrees(64 + Double(i) * 4.8))
                    .offset(x: -w * step, y: -w * (0.59 + 0.43 * step - 0.74 * step * step))
            }
            StoryArt("mitten")
                .frame(width: w * 0.83, height: w * 0.83)
                .rotationEffect(.degrees(31)).offset(x: -w * 0.24, y: w * 0.34)
            PocketWatch(date: started, russian: russian, rewind: turn, final: final)
                .frame(width: w, height: w)
            if !reduce {
                StoryArt("timeLid")
                    .frame(width: w / 0.90, height: w / 0.90)
                    .rotation3DEffect(.degrees(-lid * 157), axis: (0, 1, 0),
                                      anchor: UnitPoint(x: 0.05, y: 0.5), perspective: 0.32)
                    .opacity(1 - ease((lid - 0.57) / 0.4))
                StoryArt("mitten").frame(width: w * 0.53, height: w * 0.53)
                    .rotationEffect(.degrees(-89 + 19 * sin(turn * .pi * 2)))
                    .offset(x: w * (1.53 - 1.32 * reach), y: -w * (0.45 + 0.08 * reach))
            }
        }
    }

    private func windingLight(_ w: Double, turn: Double, t: Double) -> some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [.winterGold.opacity(0.66), .orange.opacity(0.15), .clear],
                                          center: .center, startRadius: w * 0.36, endRadius: w * 0.76))
                .frame(width: w * 1.52, height: w * 1.52)
            ForEach(0..<28, id: \.self) { index in
                let a = Double(index) * 2.4 - turn * 1.86
                let r = w * (0.49 + Double(index % 7) * 0.045)
                StoryStar(size: w * (index.isMultiple(of: 4) ? 0.079 : 0.036))
                    .offset(x: cos(a) * r, y: sin(a) * r)
                    .opacity(0.55 + 0.45 * sin(t * 5.8 + a))
            }
        }.allowsHitTesting(false)
    }

    private func ease(_ x: Double) -> Double {
        let u = min(1, max(0, x))
        return u * u * (3 - 2 * u)
    }
}
