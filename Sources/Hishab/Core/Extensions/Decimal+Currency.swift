import Foundation

public extension Decimal {
    /// Formats a Decimal value as Bangladeshi Taka (e.g. "৳1,250" or "৳1,250.50")
    /// - Parameters:
    ///   - includeDecimals: Whether to show decimal points if non-zero. Defaults to showing decimals only when fraction > 0.
    ///   - useBanglaDigits: When true, transforms standard Arabic digits into Bengali digits (০-৯)
    /// - Returns: Formatted string representation with BDT symbol '৳'
    func toBDTCurrency(includeDecimals: Bool = false, useBanglaDigits: Bool = false) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "৳"
        formatter.positivePrefix = "৳"
        formatter.negativePrefix = "-৳"
        
        if includeDecimals {
            formatter.minimumFractionDigits = 2
            formatter.maximumFractionDigits = 2
        } else {
            let isInteger = self.isWholeNumber
            formatter.minimumFractionDigits = isInteger ? 0 : 2
            formatter.maximumFractionDigits = 2
        }
        
        let nsDecimal = self as NSDecimalNumber
        var formatted = formatter.string(from: nsDecimal) ?? "৳\(self)"
        
        if useBanglaDigits {
            formatted = formatted.convertingToBanglaDigits()
        }
        
        return formatted
    }
    
    /// Returns true if this Decimal has no fractional component
    var isWholeNumber: Bool {
        var rounded = Decimal()
        var mutableSelf = self
        NSDecimalRound(&rounded, &mutableSelf, 0, .plain)
        return self == rounded
    }
    
    /// Rounds the Decimal to two decimal places using standard financial half-up rounding
    var roundedToTwoDecimals: Decimal {
        var result = Decimal()
        var mutableSelf = self
        NSDecimalRound(&result, &mutableSelf, 2, .bankers)
        return result
    }
    
    /// Safe division preventing division by zero crashes
    func safeDivided(by divisor: Decimal) -> Decimal {
        guard divisor != .zero else { return .zero }
        return (self / divisor).roundedToTwoDecimals
    }
    
    /// Converts a Double or Int to Decimal safely
    static func from(_ intVal: Int) -> Decimal {
        Decimal(intVal)
    }
}

public extension String {
    /// Translates ASCII Arabic digits (0-9) to Bengali digits (০-৯)
    func convertingToBanglaDigits() -> String {
        let banglaDigits: [Character: Character] = [
            "0": "০", "1": "১", "2": "২", "3": "৩", "4": "৪",
            "5": "৫", "6": "৬", "7": "৭", "8": "৮", "9": "৯"
        ]
        
        var output = ""
        for char in self {
            if let bnChar = banglaDigits[char] {
                output.append(bnChar)
            } else {
                output.append(char)
            }
        }
        return output
    }
}

