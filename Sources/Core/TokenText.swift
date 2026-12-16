import Foundation

enum TokenText {
    static let basic = "A token is a piece of text or code, sometimes just part of a word. Token counts alone cannot tell you how many credits you spent."
    static let total = "All tokens OpenAI reports to date for this account, including days outside the chart. This figure does not separate input, replies or reused text."
    static let peak = "The most tokens OpenAI reports for this account on any single day. The peak can be outside the chart period."
    static let latest = "Tokens on the most recent day reported by OpenAI. This may not be today. Missing days are not counted as zero."
    static func day(_ bucket:Bucket)->String {
        let when = date(bucket.startDate,full:true)
        let count = Display.number(bucket.tokens)
        return "OpenAI reported "+count+" tokens for your entire account on "+when+". This daily total includes activity on other devices."
    }
    static let change = "Change between the last two reported days. Plus means more tokens and minus means fewer. There may be gaps."
    static let session = "Difference between two account readings, including use on other devices. Reporting delays can affect it. This does not isolate a project."
    static let dateFormatter:DateFormatter = {
        let f=DateFormatter()
        f.calendar=Calendar(identifier:.gregorian)
        f.locale=Locale(identifier:"en_US_POSIX")
        f.timeZone=TimeZone(secondsFromGMT:0)
        f.dateFormat="yyyy-MM-dd"
        return f
    }()
    static func date(_ key:String, full:Bool=false)->String {
        guard let d=dateFormatter.date(from:key) else {return key}
        let f=DateFormatter()
        f.locale=Display.locale
        f.calendar=Calendar(identifier:.gregorian)
        f.timeZone=TimeZone(secondsFromGMT:0)
        f.setLocalizedDateFormatFromTemplate(full ? "dMMMy" : "dMMM")
        return f.string(from:d)
    }
    static func ticks(_ count:Int,width:Double)->[Int] {
        guard count>1 else{return count==1 ? [0] : []}
        var n=min(count,max(2,min(6,Int(width/90))))
        while n>2 && Double((count-1)/(n-1))*width/Double(count)<72 {n-=1}
        return (0..<n).map{Int((Double($0)*Double(count-1)/Double(n-1)).rounded())}
    }
    static func compact(_ value:Double)->String {
        let unit:Double=value>=1e9 ? 1e9 : value>=1e6 ? 1e6 : value>=1e3 ? 1e3 : 1
        let suffix=unit==1e9 ? "B" : unit==1e6 ? "M" : unit==1e3 ? "k" : ""
        return (value/unit).formatted(.number.locale(Display.locale).precision(.fractionLength(0...2)))+suffix
    }
    static func step(_ maxValue:Int)->Double {
        let target=max(1,Double(maxValue)/3)
        let base=pow(10.0,floor(log10(target)))
        return ([1.0,1.5,2,2.5,3,4,5,6,8,10].first{$0*base>=target} ?? 10)*base
    }
}
