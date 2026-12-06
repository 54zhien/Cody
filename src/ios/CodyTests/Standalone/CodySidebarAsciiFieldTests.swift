import CoreGraphics
import Foundation

@main
enum CodySidebarAsciiFieldTests {
    static func main() {
        // 1. Horizontal falloff monotonically decreases from left to right and hits 0 by u >= 0.90.
        var prev = CodySidebarAsciiField.horizontalFalloff(u: 0)
        assert(prev > 0.99)
        for step in 1...10 {
            let u = Float(step) * 0.1
            let current = CodySidebarAsciiField.horizontalFalloff(u: u)
            assert(current <= prev, "Falloff must not increase as u increases")
            prev = current
        }
        assert(CodySidebarAsciiField.horizontalFalloff(u: 0.90) == 0)
        assert(CodySidebarAsciiField.horizontalFalloff(u: 1.0) == 0)

        // 2. Cell distribution on a typical iPhone portrait canvas decreases from left to right.
        let field = CodySidebarAsciiField(size: CGSize(width: 390, height: 844))
        assert(!field.cells.isEmpty)

        let leftCount = field.cells.filter { $0.u < 0.30 }.count
        let midCount = field.cells.filter { $0.u >= 0.30 && $0.u < 0.60 }.count
        let rightCount = field.cells.filter { $0.u >= 0.60 }.count
        assert(leftCount > midCount, "Expected more ASCII cells on the left (\(leftCount)) than middle (\(midCount))")
        assert(midCount > rightCount, "Expected more ASCII cells in the middle (\(midCount)) than right (\(rightCount))")
        assert(field.cells.allSatisfy { $0.u < 0.92 }, "Expected trailing right edge to clear cleanly")

        // 3. Code Lady silhouette & CODE LADY / CODY glyph tape are represented.
        let ladyCells = field.cells.filter { $0.isCodeLady }
        assert(!ladyCells.isEmpty, "Expected Code Lady silhouette cells")

        let expectedLetters: Set<String> = ["C", "O", "D", "E", "L", "A", "Y"]
        let renderedGlyphs = Set(ladyCells.map { CodySidebarAsciiField.glyphPalette[Int($0.glyphIndex)] })
        assert(expectedLetters.isSubset(of: renderedGlyphs), "Expected CODE LADY letters inside silhouette")

        // 4. Bounds sanity for reveal timing and opacity.
        for cell in field.cells {
            assert(cell.baseAlpha > 0 && cell.baseAlpha <= 1)
            assert(cell.revealStart >= 0 && cell.revealStart <= 0.70)
            assert(cell.revealSpan > 0)
            assert(Int(cell.glyphIndex) < CodySidebarAsciiField.glyphPalette.count)
            assert(Int(cell.precursorIndex) < CodySidebarAsciiField.precursorPalette.count)
        }

        print("CodySidebarAsciiFieldTests passed (\(field.cells.count) cells, \(ladyCells.count) Code Lady cells).")
    }
}
