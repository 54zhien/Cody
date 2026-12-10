import CoreGraphics
import Foundation

@main
enum PsycheSidebarAsciiFieldTests {
    static func main() {
        // 0. Palette fits inside UInt16 indexing.
        assert(PsycheSidebarAsciiField.glyphPalette.count <= Int(UInt16.max) + 1)

        // 1. Horizontal falloff monotonically decreases from left to right and hits 0 by u >= 0.90.
        var prev = PsycheSidebarAsciiField.horizontalFalloff(u: 0)
        assert(prev > 0.99)
        for step in 1...10 {
            let u = Float(step) * 0.1
            let current = PsycheSidebarAsciiField.horizontalFalloff(u: u)
            assert(current <= prev, "Falloff must not increase as u increases")
            prev = current
        }
        assert(PsycheSidebarAsciiField.horizontalFalloff(u: 0.90) == 0)
        assert(PsycheSidebarAsciiField.horizontalFalloff(u: 1.0) == 0)

        // 2. Cell distribution on a typical iPhone portrait canvas decreases from left to right.
        let field = PsycheSidebarAsciiField(size: CGSize(width: 390, height: 844))
        assert(!field.cells.isEmpty)

        let leftCount = field.cells.filter { $0.u < 0.30 }.count
        let midCount = field.cells.filter { $0.u >= 0.30 && $0.u < 0.60 }.count
        let rightCount = field.cells.filter { $0.u >= 0.60 }.count
        assert(leftCount > midCount, "Expected more ASCII cells on the left (\(leftCount)) than middle (\(midCount))")
        assert(midCount > rightCount, "Expected more ASCII cells in the middle (\(midCount)) than right (\(rightCount))")
        assert(field.cells.allSatisfy { $0.u < 0.92 }, "Expected trailing right edge to clear cleanly")

        // 3. Expressive Psyche phrases (questions, praises, interjections) are present.
        let renderedGlyphs = Set(field.cells.map { PsycheSidebarAsciiField.glyphPalette[Int($0.glyphIndex)] })
        let expectedPunctuationAndLetters: Set<String> = ["?", "!", "M", "A", "S", "T", "E", "R"]
        assert(expectedPunctuationAndLetters.isSubset(of: renderedGlyphs),
               "Expected Master/question/exclamation glyphs in field")
        assert(field.cells.contains { $0.isWide }, "Expected wide CJK Psyche phrase cells")

        // 4. Wide cells reserve the trailing column so adjacent characters never overlap.
        var occupied = Set<Int>()
        for cell in field.cells {
            let key = cell.row * 10_000 + cell.col
            assert(!occupied.contains(key), "Overlapping ASCII cell at row=\(cell.row) col=\(cell.col)")
            occupied.insert(key)
            if cell.isWide {
                occupied.insert(cell.row * 10_000 + (cell.col + 1))
            }
        }

        // 5. Bounds sanity for reveal timing and opacity.
        for cell in field.cells {
            assert(cell.baseAlpha > 0 && cell.baseAlpha <= 1)
            assert(cell.revealStart >= 0 && cell.revealStart <= 0.70)
            assert(cell.revealSpan > 0)
            assert(Int(cell.glyphIndex) < PsycheSidebarAsciiField.glyphPalette.count)
            assert(Int(cell.precursorIndex) < PsycheSidebarAsciiField.precursorPalette.count)
        }

        print("PsycheSidebarAsciiFieldTests passed (\(field.cells.count) cells).")
    }
}
