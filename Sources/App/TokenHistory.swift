import SwiftUI

struct TokenHistory: View {
    @ObservedObject var model:Monitor
    let days:[Bucket]
    func metric(_ title:String,_ n:Int?,_ explanation:String, caption:String?=nil)->some View {
        VStack(alignment:.leading,spacing:6) {
            HStack(spacing:5) {
                Text(title).lineLimit(1).minimumScaleFactor(0.7).foregroundColor(.secondary)
                HelpDot(model:model, text:explanation)
            }
            Text(Display.number(n)).font(.title3.bold()).monospacedDigit().minimumScaleFactor(0.55).lineLimit(1)
            if let caption {Text(caption).font(.caption).foregroundColor(mint).lineLimit(1).minimumScaleFactor(0.7)}
        }.frame(maxWidth:.infinity,alignment:.leading).contentShape(Rectangle())

    }
    var body:some View {
        VStack(alignment:.leading,spacing:14) {
            VStack(alignment:.leading,spacing:11) {
                HStack(alignment:.top,spacing:12) {
                    metric("Lifetime tokens",model.usage?.summary?.lifetimeTokens,TokenText.basic+" "+TokenText.total)
                    metric("Peak day",model.usage?.summary?.peakDailyTokens,model.usage?.recordHelp ?? TokenText.peak,caption:model.usage?.recordDate)
                    metric(days.last.map{TokenText.date($0.startDate,full:true)} ?? "Latest day",days.last?.tokens,TokenText.latest)
                }
            }.card()
            VStack(alignment:.leading,spacing:12) {
                HStack {
                    Text("Daily tokens").font(.headline)
                    Spacer()
                    Text("Up to 30 reported days").foregroundColor(.secondary).font(.callout)
                }
                if days.isEmpty {Text("Daily history unavailable")}
                else {
                    DailyPlot(days:days,model:model).frame(height:163)
                    HStack {
                        if let selected=days.first(where:{$0.startDate==model.displayedDay}) {
                            Text(TokenText.date(selected.startDate,full:true)+"    "+Display.number(selected.tokens)+" tokens").foregroundColor(mint)
                            HelpDot(model:model, text:TokenText.day(selected))
                            Spacer()
                            Button("Compare days") { model.selectDay(nil) }
                                .buttonStyle(.plain).foregroundColor(mint).font(.callout)
                        } else {
                            Text(model.usage?.comparison ?? "").monospacedDigit()
                            HelpDot(model:model, text:model.usage?.comparisonText(detail:true) ?? TokenText.change)
                        }
                    }
                }
            }.card()
             .onHover { if !$0 {model.hoverDay=nil} }
             .onChange(of:days.map { $0.startDate }) { keys in
                 if let key=model.displayedDay, !keys.contains(key) {model.selectDay(nil)}
             }
        }.onDisappear {model.selectDay(nil)}
    }
}

struct DailyPlot:View {
    let days:[Bucket]
    @ObservedObject var model:Monitor
    var body:some View {
        let step=TokenText.step(days.map(\.tokens).max() ?? 0)
        return GeometryReader { geo in
            let width=max(1,geo.size.width-76)
            let slot=width/CGFloat(max(days.count,1))
            let h=geo.size.height-37
            let ticks=TokenText.ticks(days.count,width:width)
            ZStack(alignment:.topLeading) {
                ForEach(0..<4,id:\.self) { i in
                    let y=8+h*CGFloat(3-i)/3
                    Rectangle().fill(Color.primary.opacity(0.14)).frame(width:width,height:1).offset(y:y)
                    Text(TokenText.compact(Double(i)*step)).font(.caption.monospacedDigit()).foregroundColor(.secondary)
                        .lineLimit(1).minimumScaleFactor(0.7).frame(width:70,alignment:.leading).offset(x:width+6,y:y-7)
                }
                ForEach(days.indices,id:\.self) { i in
                    let d=days[i]
                    let tip=TokenText.date(d.startDate,full:true)+" · "+Display.number(d.tokens)+" tokens"
                    RoundedRectangle(cornerRadius:3)
                        .fill(model.displayedDay==d.startDate ? .primary : mint)
                        .frame(width:min(42,slot*0.76),height:d.tokens>0 ? max(1,h*CGFloat(d.tokens)/(3*step)) : 0)
                        .frame(width:slot,height:h,alignment:.bottom)
                        .contentShape(Rectangle()).onHover { inside in
                            if inside && model.pinnedDay == nil {model.hoverDay=d.startDate}
                        }
                        .onTapGesture { model.selectDay(d.startDate) }
                        .accessibilityLabel(tip)
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { model.selectDay(d.startDate) }
                        .offset(x:slot*(CGFloat(i)+0.5)-slot/2,y:8)
                }
                ForEach(ticks,id:\.self) { i in
                    let center=min(width-34,max(34,slot*(CGFloat(i)+0.5)))
                    Text(TokenText.date(days[i].startDate)).font(.caption).foregroundColor(.secondary)
                        .lineLimit(1).minimumScaleFactor(0.7).frame(width:68).offset(x:center-34,y:h+16)
                }
            }
        }
    }
}

struct HelpDot: View {
    @ObservedObject var model: Monitor
    let text: String
    private var active: Bool { model.hoverHint == text }
    private func dismiss() {
        if active { model.hoverHint = nil }
    }
    var body: some View {
        Button { model.hoverHint = text } label: {
            Image(systemName: active ? "questionmark.circle.fill" : "questionmark.circle")
                .font(.system(size: 14))
                .foregroundColor(mint)
                .frame(width: 20, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(text)
        .onHover { inside in
            if inside { model.hoverHint = text } else { dismiss() }
        }
        .popover(isPresented: Binding(get: { active }, set: { if !$0 { dismiss() } }), arrowEdge: .bottom) {
            Text(text)
                .font(.callout)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 266, alignment: .leading)
                .padding(14)
        }
        .onDisappear { dismiss() }
    }
}
