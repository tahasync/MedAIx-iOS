import Foundation

public enum LabValueParser {
    private static let maxValues = 12
    private static let slightlyThreshold = 0.05
    private static let farThreshold = 0.50

    private static let explanations: [String: String] = [
        "hba1c": "Average blood sugar over 3 months.",
        "glucose": "Sugar in your blood. Fasting normal is under 100.",
        "fasting glucose": "Sugar after fasting. Normal is under 100.",
        "creatinine": "Shows how well your kidneys filter.",
        "urea": "A waste product your kidneys clear.",
        "ldl": "The “bad” cholesterol. Lower is better.",
        "ldl cholesterol": "The “bad” cholesterol. Lower is better.",
        "hdl": "The “good” cholesterol. Higher is better.",
        "hdl cholesterol": "The “good” cholesterol. Higher is better.",
        "cholesterol": "All cholesterol added together. Under 200 is good.",
        "total cholesterol": "All cholesterol added together. Under 200 is good.",
        "triglycerides": "Fat in your blood. Rises with sugar and fried food.",
        "hemoglobin": "Carries oxygen. Low can mean anaemia.",
        "haemoglobin": "Carries oxygen. Low can mean anaemia.",
        "hb": "Carries oxygen. Low can mean anaemia.",
        "wbc": "White cells fight infection.",
        "tlc": "White cells fight infection.",
        "platelets": "Helps your blood clot.",
        "platelet count": "Helps your blood clot.",
        "tsh": "Thyroid signal. High usually means an underactive thyroid.",
        "alt": "A liver enzyme. High can mean liver strain.",
        "sgpt": "A liver enzyme. High can mean liver strain.",
        "ast": "A liver enzyme. High can mean liver or muscle strain.",
        "sgot": "A liver enzyme. High can mean liver or muscle strain.",
        "vitamin d": "Needed for bones. Low is common and treatable.",
        "ferritin": "Stored iron. Low means iron stores are running out.",
        "esr": "Rises with inflammation anywhere in the body.",
        "uric acid": "High can cause gout.",
    ]

    private static let contactFooterRegex = try! NSRegularExpression(
        pattern: #"\bu[\s._-]*a[\s._-]*n\b|\b(?:mobile|mob|phone|tel|telephone|fax|whats?app|helpline|hotline)\b|\bcell\s*[:#]\s*\+?\d|\bcall\s*center\b|\bcontact\s*(?:no|number)\b"#,
        options: [.caseInsensitive]
    )

    private static let rangeFirstRegex = try! NSRegularExpression(
        pattern: #"^\s*([A-Za-z][A-Za-z ()/%\.\-]{1,40}?)\s+(\d+(?:\.\d+)?)\s*(?:-|–|to)\s*(\d+(?:\.\d+)?)(.*)$"#,
        options: [.caseInsensitive]
    )

    private static let firstResultRegex = try! NSRegularExpression(
        pattern: #"(?<![A-Za-z0-9.])(\d+(?:\.\d+)?)(?![A-Za-z0-9.])"#,
        options: []
    )

    private static let rangeFirstUnitRegex = try! NSRegularExpression(
        pattern: #"%|mg/d[lL]|g/d[lL]|g[i1]d[l1]|mmol/[lL]|[mµu]?IU/m?[lL]|U/[lL]|fL|pg|ng/m[lL]|pg/m[lL]|mm/hr|x?10(?:\^|\*|%|°|º|⁰|¹|²|³|⁴|⁵|⁶|⁷|⁸|⁹|)?\s*\d+\s*/?\s*[a-zA-Zµ1Il]*|/cumm|/[uµ][lL]|million/cumm|cells/cumm|mEq/[lL]|µmol/[lL]|umol/[lL]"#,
        options: [.caseInsensitive]
    )

    private static let lineRegex = try! NSRegularExpression(
        pattern: #"^\s*([A-Za-z][A-Za-z0-9 ()/%.\-]{1,40}?)\s*[:\-]?\s+(\d+(?:\.\d+)?)\s*(%|mg/d[lL]|g/d[lL]|mmol/[lL]|[mµu]?IU/m?[lL]|U/[lL]|fL|pg|ng/m[lL]|pg/m[lL]|mm/hr|x?10\^?\d+\s*/?\s*[a-zA-Zµ]*|/cumm|/[uµ][lL]|million/cumm|cells/cumm|mEq/[lL]|µmol/[lL]|umol/[lL])?\s*(\(?\s*(\d+(?:\.\d+)?)\s*(?:-|–|to)\s*(\d+(?:\.\d+)?)\s*\)?|\(?\s*<\s*(\d+(?:\.\d+)?)\s*\)?|\(?\s*>\s*(\d+(?:\.\d+)?)\s*\)?)?"#,
        options: []
    )

    public static func parseLabValues(_ text: String) -> [ReportValue] {
        var out: [ReportValue] = []
        let lines = text.components(separatedBy: .newlines)

        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }

            let nsLine = line as NSString
            let fullRange = NSRange(location: 0, length: nsLine.length)

            if contactFooterRegex.firstMatch(in: line, range: fullRange) != nil {
                continue
            }

            if let rf = rangeFirstRegex.firstMatch(in: line, range: fullRange) {
                let rawName = nsLine.substring(with: rf.range(at: 1))
                var rawLow = nsLine.substring(with: rf.range(at: 2))
                let rawHigh = nsLine.substring(with: rf.range(at: 3))
                let tail = nsLine.substring(with: rf.range(at: 4))

                let nsTail = tail as NSString
                let unitMatch = rangeFirstUnitRegex.firstMatch(in: tail, range: NSRange(location: 0, length: nsTail.length))
                let rawUnit = unitMatch.map { nsTail.substring(with: $0.range) }
                var resultText = unitMatch.map { nsTail.substring(from: $0.range.location + $0.range.length) } ?? tail

                if let rawUnit {
                    let compactUnit = rawUnit.lowercased().replacingOccurrences(of: "\\s+", with: "", options: .regularExpression)
                    if compactUnit.hasSuffix("/dl") && resultText.hasPrefix("1 ") {
                        resultText = String(resultText.dropFirst())
                    } else if compactUnit.hasSuffix("/ul") && resultText.hasPrefix("t ") {
                        resultText = String(resultText.dropFirst())
                    }
                }

                let nsResult = resultText as NSString
                if let firstResult = firstResultRegex.firstMatch(in: resultText, range: NSRange(location: 0, length: nsResult.length)),
                   let value = Double(nsResult.substring(with: firstResult.range(at: 1))),
                   var low = Double(rawLow),
                   let high = Double(rawHigh)
                {
                    let name = cleanName(rawName)
                    if isWbcName(name) && low == 40 && high == 11 {
                        low = 4
                        rawLow = "4.0"
                    }
                    let unit = cleanOcrUnit(rawUnit, marker: name)
                    let (status, statusText) = judge(value, low: low, high: high, greaterThan: nil)
                    out.append(
                        ReportValue(
                            name: name,
                            value: unit == nil ? fmt(value) : "\(fmt(value)) \(unit!)",
                            status: status,
                            statusText: statusText,
                            explanation: explain(name, status: status, low: low, high: high, gt: nil),
                            rangeLabel: "Range \(rawLow)–\(rawHigh)",
                            unitCorrected: unitWasCorrected(original: rawUnit, canonical: unit)
                        )
                    )
                    if out.count >= maxValues { break }
                }
                continue
            }

            guard let m = lineRegex.firstMatch(in: line, range: fullRange) else { continue }
            let rawUnit = substring(nsLine, range: m.range(at: 3))
            let rawRange = substring(nsLine, range: m.range(at: 4))
            if rawUnit == nil && rawRange == nil { continue }

            let name = cleanName(nsLine.substring(with: m.range(at: 1)))
            if name.count < 2 { continue }
            guard let value = Double(nsLine.substring(with: m.range(at: 2))) else { continue }

            let unit = cleanOcrUnit(rawUnit, marker: name)
            let rawLow = substring(nsLine, range: m.range(at: 5))
            let rawHigh = substring(nsLine, range: m.range(at: 6))
            let rawLt = substring(nsLine, range: m.range(at: 7))
            let rawGt = substring(nsLine, range: m.range(at: 8))

            let low = rawLow.flatMap(Double.init)
            let high = rawHigh.flatMap(Double.init) ?? rawLt.flatMap(Double.init)
            let gt = rawGt.flatMap(Double.init)

            let (status, statusText) = judge(value, low: low, high: high, greaterThan: gt)
            let rangeLabel: String?
            if let rawLow, let rawHigh {
                rangeLabel = "Range \(rawLow)–\(rawHigh)"
            } else if let rawLt {
                rangeLabel = "Range under \(rawLt)"
            } else if let rawGt {
                rangeLabel = "Range over \(rawGt)"
            } else {
                rangeLabel = nil
            }

            out.append(
                ReportValue(
                    name: name,
                    value: unit == nil ? fmt(value) : "\(fmt(value)) \(unit!)",
                    status: status,
                    statusText: statusText,
                    explanation: explain(name, status: status, low: low, high: high, gt: gt),
                    rangeLabel: rangeLabel,
                    unitCorrected: unitWasCorrected(original: rawUnit, canonical: unit)
                )
            )
            if out.count >= maxValues { break }
        }

        return out
    }

    public static func guessReportTitle(_ text: String) -> String {
        let t = text.lowercased()
        func hasWord(_ w: String) -> Bool {
            t.range(of: "\\b\(w)\\b", options: .regularExpression) != nil
        }

        if t.contains("cholesterol") || t.contains("triglycerid") { return "Lipid profile" }
        if hasWord("tsh") || t.contains("thyroid") { return "Thyroid test" }
        if t.contains("urine") { return "Urine test" }
        if hasWord("sgpt") || hasWord("sgot") || (hasWord("alt") && hasWord("ast")) { return "Liver function test" }
        if t.contains("glucose") || hasWord("hba1c") { return "Blood sugar test" }
        if t.contains("hemoglobin") || t.contains("haemoglobin") || t.contains("platelet") { return "Blood test" }
        return "Lab report"
    }

    public static func leadSentences(_ text: String, count: Int = 2) -> String {
        let formatted = text
            .components(separatedBy: .newlines)
            .map { $0.replacingOccurrences(of: "[ \\t]+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces) }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !formatted.isEmpty else { return formatted }
        let regex = try! NSRegularExpression(pattern: #"[.!?](\s|$)"#)
        let ns = formatted as NSString
        let matches = regex.matches(in: formatted, range: NSRange(location: 0, length: ns.length))
        if matches.count >= count {
            let end = matches[count - 1].range.location + matches[count - 1].range.length
            return ns.substring(to: end).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return formatted
    }

    private static func substring(_ ns: NSString, range: NSRange) -> String? {
        guard range.location != NSNotFound, range.length > 0 else { return nil }
        return ns.substring(with: range)
    }

    private static func isWbcName(_ name: String) -> Bool {
        name.range(of: #"\b(?:wbc|tlc)\b|white\s+blood\s+cells?"#, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private static func unitWasCorrected(original: String?, canonical: String?) -> Bool {
        guard let canonical else { return false }
        return original == nil || original != canonical
    }

    private static func fmt(_ value: Double) -> String {
        value == value.rounded() ? String(format: "%.0f", value) : String(format: "%g", value)
    }

    private static func cleanName(_ raw: String) -> String {
        var n = raw.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        n = n.replacingOccurrences(of: #"[:\-]+$"#, with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty else { return n }
        if n.count <= 5 && n.uppercased() == n { return n }
        return n.prefix(1).uppercased() + n.dropFirst()
    }

    private static func cleanOcrUnit(_ unit: String?, marker: String) -> String? {
        let key = marker.lowercased().replacingOccurrences(of: #"[^a-z]"#, with: "", options: .regularExpression)
        let defaultUnit: String?
        switch key {
        case "hemoglobin", "hemoglobinhb", "haemoglobin", "haemoglobinhb", "hb":
            defaultUnit = "g/dL"
        case "rbc", "totalrbc", "totalrbcs":
            defaultUnit = "×10⁶/µL"
        case "wbc", "wbctlc", "wbccounttlc", "tlc", "platelets", "plateletcount":
            defaultUnit = "×10³/µL"
        default:
            defaultUnit = nil
        }

        guard let unit, !unit.trimmingCharacters(in: .whitespaces).isEmpty else { return defaultUnit }
        var cleaned = unit
        if cleaned.range(of: #"^x?10%\d"#, options: [.regularExpression, .caseInsensitive]) != nil,
           let range = cleaned.range(of: "%")
        {
            cleaned.replaceSubrange(range, with: "^")
        }
        cleaned = cleaned.replacingOccurrences(of: "IuL", with: "luL")
        if cleaned.hasSuffix("/1") {
            cleaned = String(cleaned.dropLast(2)) + "/l"
        }
        if cleaned.lowercased().hasSuffix("/dl1") || cleaned.lowercased().hasSuffix("/ult") {
            cleaned = String(cleaned.dropLast())
        }

        let compact = cleaned
            .lowercased()
            .replacingOccurrences(of: "μ", with: "µ")
            .replacingOccurrences(of: #"[°º]"#, with: "^", options: .regularExpression)
            .replacingOccurrences(of: " ", with: "")

        if compact.range(of: #"^g[i1]d[l1]$"#, options: .regularExpression) != nil { return "g/dL" }

        let isWbcOrPlt = ["wbc", "wbctlc", "wbccounttlc", "tlc", "platelets", "plateletcount"].contains(key)
        if isWbcOrPlt && (
            compact.range(of: #"^x?1049/[1l]$"#, options: .regularExpression) != nil ||
            compact.range(of: #"^x?10(?:\^|\*)?3/(?:u|µ)l$"#, options: .regularExpression) != nil ||
            compact.range(of: #"^x?10(?:\^|\*)?9/l$"#, options: .regularExpression) != nil ||
            compact.range(of: #"^x?10(?:\^|\*)?9$"#, options: .regularExpression) != nil
        ) {
            return "×10³/µL"
        }

        let isRbc = ["rbc", "totalrbc", "totalrbcs"].contains(key)
        if isRbc && (
            compact.range(of: #"^x?10(?:\^|\*)?6/(?:u|µ)l$"#, options: .regularExpression) != nil ||
            compact.range(of: #"^10(?:\^|\*)?6l?u?l$"#, options: .regularExpression) != nil ||
            compact.range(of: #"^x?10(?:\^|\*)?12/l$"#, options: .regularExpression) != nil
        ) {
            return "×10⁶/µL"
        }

        if let defaultUnit, cleaned.contains("") { return defaultUnit }
        if key == "mch" && cleaned == "%" { return "pg" }
        if key == "mchc" && cleaned == "%" { return "g/dL" }
        switch cleaned.lowercased() {
        case "g/dl": return "g/dL"
        case "mg/dl": return "mg/dL"
        case "fl": return "fL"
        default: return cleaned
        }
    }

    private static func judge(_ value: Double, low: Double?, high: Double?, greaterThan: Double?) -> (ValueStatus, String) {
        if let gt = greaterThan {
            if value >= gt { return (.ok, "Normal") }
            return below(value, low: gt)
        }
        if let high, value > high { return above(value, high: high) }
        if let low, value < low { return below(value, low: low) }
        if low == nil && high == nil { return (.neutral, "No range") }
        return (.ok, "Normal")
    }

    private static func above(_ value: Double, high: Double) -> (ValueStatus, String) {
        if value > high * (1 + farThreshold) { return (.error, "Critical") }
        if value <= high * (1 + slightlyThreshold) { return (.warn, "Slightly high") }
        return (.error, "High")
    }

    private static func below(_ value: Double, low: Double) -> (ValueStatus, String) {
        if value < low * (1 - farThreshold) { return (.error, "Critical") }
        if value >= low * (1 - slightlyThreshold) { return (.warn, "Slightly low") }
        return (.error, "Low")
    }

    private static func lookupExplanation(_ key: String) -> String? {
        if let direct = explanations[key] { return direct }
        let words = key.split(separator: " ").map(String.init)
        for (marker, desc) in explanations {
            let parts = marker.split(separator: " ").map(String.init)
            guard parts.count <= words.count else { continue }
            for i in 0...(words.count - parts.count) {
                if Array(words[i..<(i + parts.count)]) == parts {
                    return desc
                }
            }
        }
        return nil
    }

    private static func explain(_ name: String, status: ValueStatus, low: Double?, high: Double?, gt: Double?) -> String {
        let key = name
            .lowercased()
            .replacingOccurrences(of: #"\s*\(.*\)"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"[^a-z0-9 ]"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        let base = lookupExplanation(key) ?? "Compare with the range printed on your report."
        if status == .neutral { return "\(base) No range was printed." }
        if let low, let high { return "\(base) Normal is \(fmt(low)) to \(fmt(high))." }
        if let high { return "\(base) Normal is under \(fmt(high))." }
        if let gt { return "\(base) Normal is over \(fmt(gt))." }
        return base
    }
}
