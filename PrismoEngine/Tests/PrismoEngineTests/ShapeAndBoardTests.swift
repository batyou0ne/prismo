import Testing
@testable import PrismoEngine

@Suite("Shapes")
struct ShapeTests {
    @Test func patternIsNormalised() {
        let s = PieceShape(family: "t", pattern: ["..", ".X", "XX"])
        #expect(s.width == 2)
        #expect(s.height == 2)
        #expect(Set(s.cells) == [GridPoint(row: 0, col: 1), GridPoint(row: 1, col: 0), GridPoint(row: 1, col: 1)])
    }

    @Test func rotationTurnsClockwise() {
        let bar = PieceShape(family: "Bar3", pattern: ["XXX"])
        let r = bar.rotatedClockwise()
        #expect(r.width == 1)
        #expect(r.height == 3)
        #expect(r.rotatedClockwise().rotatedClockwise().rotatedClockwise().cells == bar.cells)
    }

    @Test func uniqueRotationCounts() {
        #expect(PieceCatalog.uniqueRotations(of: PieceShape(family: "s", pattern: ["XX", "XX"])).count == 1)
        #expect(PieceCatalog.uniqueRotations(of: PieceShape(family: "b", pattern: ["XXX"])).count == 2)
        #expect(PieceCatalog.uniqueRotations(of: PieceShape(family: "l", pattern: ["X.", "X.", "XX"])).count == 4)
    }

    @Test func catalogShapesAreOneToFiveCells() {
        for entry in PieceCatalog.entries {
            #expect((1...5).contains(entry.shape.cellCount), "\(entry.shape.family)")
            #expect(entry.weight > 0)
        }
    }
}

@Suite("Board")
struct BoardTests {
    @Test func placementBounds() {
        let board = Board()
        let bar = piece("Bar4").shape
        #expect(board.canPlace(bar, at: GridPoint(row: 0, col: 4)))
        #expect(!board.canPlace(bar, at: GridPoint(row: 0, col: 5)))
        #expect(!board.canPlace(bar, at: GridPoint(row: -1, col: 0)))
    }

    @Test func cannotOverlap() {
        var board = Board()
        board[2, 2] = .mint
        #expect(!board.canPlace(piece("Square").shape, at: GridPoint(row: 1, col: 1)))
        #expect(board.canPlace(piece("Square").shape, at: GridPoint(row: 3, col: 3)))
    }

    @Test func rowAndColumnClearTogetherCountCrossingOnce() {
        var board = Board()
        board.fillRow(0, color: .coral)
        board.fillColumn(0, color: .coral)
        let lines = board.completedLines()
        #expect(Set(lines) == [.row(0), .column(0)])
        let cleared = board.clear(lines)
        #expect(cleared.count == 15)
        #expect(board.isEmpty)
    }

    @Test func harmonyNeedsOneColor() {
        var board = Board()
        board.fillRow(3, color: .amber)
        #expect(board.isHarmony(.row(3)))
        board[3, 5] = .violet
        #expect(!board.isHarmony(.row(3)))
        #expect(!board.isHarmony(.row(4)))
    }

    @Test func previewLinesDoNotMutate() {
        var board = Board()
        board.fillRow(7, color: .sky, except: [6, 7])
        let lines = board.linesCompleted(byPlacing: piece("Bar2").shape, at: GridPoint(row: 7, col: 6))
        #expect(lines == [.row(7)])
        #expect(board[7, 6] == nil)
    }

    @Test func flareClipsAtEdges() {
        var board = Board()
        board[0, 0] = .mint; board[1, 1] = .mint; board[2, 2] = .mint
        let cleared = board.clearArea(center: GridPoint(row: 0, col: 0))
        #expect(cleared.count == 2)
        #expect(board[2, 2] == .mint)
    }
}
