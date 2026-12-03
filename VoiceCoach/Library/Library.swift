import Foundation

/// Reads a JSON file that ships inside the app. Nil when it is missing or can't be read, so the
/// screens can say so calmly instead of failing.
enum BundledFile {
    static func decode<Value: Decodable>(_ type: Value.Type, named name: String) -> Value? {
        let bundle = Bundle.main
        // XcodeGen copies the file to the top of the bundle; the folder is tried as well in case
        // the project is ever changed to keep `Content` as a folder.
        let found = bundle.url(forResource: name, withExtension: "json")
            ?? bundle.url(forResource: name, withExtension: "json", subdirectory: "Content")
        guard let url = found, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

/// The Library: collections of pieces to record a take of, read once from `collections.json`.
/// Empty when the file is missing or invalid.
enum Library {
    /// The first pieces of every collection are free; the rest open with the purchase.
    static let freePerCollection = 3

    static let collections: [PieceCollection] = BundledFile.decode(LibraryFile.self, named: "collections")?.collections ?? []

    /// Where each piece sits: which collection, and its place in it. The first use of an id wins.
    private static let places: [String: Place] = {
        var found: [String: Place] = [:]
        for (shelf, collection) in collections.enumerated() {
            for (index, piece) in collection.pieces.enumerated() where found[piece.id] == nil {
                found[piece.id] = Place(shelf: shelf, index: index)
            }
        }
        return found
    }()

    private struct Place {
        let shelf: Int
        let index: Int
    }

    static var pieceCount: Int {
        collections.reduce(0) { $0 + $1.pieces.count }
    }

    /// The piece with this id. Nil for no id, or an id this build does not carry.
    static func piece(_ id: String?) -> Piece? {
        guard let id, let place = places[id] else { return nil }
        return collections[place.shelf].pieces[place.index]
    }

    static func collection(of piece: Piece) -> PieceCollection? {
        guard let place = places[piece.id] else { return nil }
        return collections[place.shelf]
    }

    /// True for the first few pieces of each collection, which need no purchase.
    static func isFree(_ piece: Piece) -> Bool {
        guard let place = places[piece.id] else { return false }
        return place.index < freePerCollection
    }

    /// How many of a collection's pieces are among the ids given (the pieces that already have a take).
    static func count(of ids: Set<String>, in collection: PieceCollection) -> Int {
        collection.pieces.reduce(0) { $0 + (ids.contains($1.id) ? 1 : 0) }
    }
}
