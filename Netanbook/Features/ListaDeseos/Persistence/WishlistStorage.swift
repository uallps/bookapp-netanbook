#if ListaDeseos
import Foundation

/// Almacenamiento de la lista de deseos (O6).
///
/// Es de la característica, no del Core: `BookStorageProvider` no sabe que la
/// lista existe. Si O6 no se compila, este fichero queda vacío.
protocol WishlistStorage {
    func loadWishlist() throws -> SavedWishlist
    func saveWishlist(_ wishlist: SavedWishlist) throws
}

/// Guarda la lista en su propio fichero JSON, junto al de los libros.
final class JSONWishlistStorage: WishlistStorage {
    private let fileURL: URL

    init(filename: String = "netanbook-deseos.json") {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        fileURL = documents.appendingPathComponent(filename)
    }

    func loadWishlist() throws -> SavedWishlist {
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode(SavedWishlist.self, from: data)
    }

    /// Escritura atómica: si la app se cierra a mitad, el fichero anterior sigue entero.
    func saveWishlist(_ wishlist: SavedWishlist) throws {
        let data = try JSONEncoder().encode(wishlist)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
    }
}

/// Almacenamiento en memoria para pruebas y vistas previas: no toca el disco.
final class MockWishlistStorage: WishlistStorage {
    var wishlist: SavedWishlist
    /// Veces que se ha guardado: las pruebas comprueban que no se guarda sin cambios.
    private(set) var saveCount = 0

    init(wishlist: SavedWishlist = SavedWishlist()) {
        self.wishlist = wishlist
    }

    func loadWishlist() throws -> SavedWishlist { wishlist }

    func saveWishlist(_ wishlist: SavedWishlist) throws {
        self.wishlist = wishlist
        saveCount += 1
    }
}
#endif
