import UIKit

enum LegalText {

    private static let bulletIndent: CGFloat = 18

    static func attributed(from content: String) -> NSAttributedString {
        let result = NSMutableAttributedString()
        for line in content.split(separator: "\n") {
            if line.hasPrefix("# ") {
                result.append(heading(String(line.dropFirst(2))))
            } else if line.hasPrefix("- ") {
                result.append(body("•\t\(line.dropFirst(2))", indent: bulletIndent))
            } else {
                result.append(body(String(line), indent: 0))
            }
        }
        highlightBlanks(in: result)
        return result
    }

    // MARK: - Paragraphs

    private static func heading(_ text: String) -> NSAttributedString {
        let style = NSMutableParagraphStyle()
        style.paragraphSpacingBefore = 17
        style.paragraphSpacing = 6
        return NSAttributedString(string: "\(text)\n", attributes: [
            .font: AppFont.bold(20),
            .kern: -0.4,
            .foregroundColor: UIColor.ink,
            .paragraphStyle: style,
            .accessibilityTextHeadingLevel: 2
        ])
    }

    private static func body(_ text: String, indent: CGFloat) -> NSAttributedString {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 5
        style.paragraphSpacing = 9
        style.headIndent = indent
        style.tabStops = [NSTextTab(textAlignment: .left, location: bulletIndent)]
        return NSAttributedString(string: "\(text)\n", attributes: [
            .font: AppFont.regular(17),
            .foregroundColor: UIColor.ink,
            .paragraphStyle: style
        ])
    }

    // MARK: - Blanks

    private static func highlightBlanks(in text: NSMutableAttributedString) {
        let string = text.string
        for match in string.matches(of: /\[[^\]]+\]/) {
            text.addAttributes([
                .backgroundColor: UIColor.highlight,
                .foregroundColor: UIColor.highlightText
            ], range: NSRange(match.range, in: string))
        }
    }
}
