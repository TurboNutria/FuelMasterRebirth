import SwiftUI

extension Text {
    /// A price's digits with the last one small and raised, as on the forecourt: "1,85⁹".
    public static func raisingLast(_ digits: String, font: Font, last: Font, by offset: CGFloat) -> Text {
        let most = Text(verbatim: String(digits.dropLast())).font(font)
        let raised = Text(verbatim: String(digits.suffix(1))).font(last).baselineOffset(offset)
        return Text("\(most)\(raised)")
    }
}
