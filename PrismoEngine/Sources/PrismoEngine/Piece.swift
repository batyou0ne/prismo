import Foundation

/// A colored shape the player can drag onto the board.
public struct Piece: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var shape: PieceShape
    public var color: PieceColor

    public init(id: UUID = UUID(), shape: PieceShape, color: PieceColor) {
        self.id = id
        self.shape = shape
        self.color = color
    }

    public func rotatedClockwise() -> Piece {
        Piece(id: id, shape: shape.rotatedClockwise(), color: color)
    }
}
