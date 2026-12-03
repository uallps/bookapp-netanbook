#if ListaDeseos
import Foundation

// O6 · Lista de deseos (original, opcional). Solo se compila con la variable
// `ListaDeseos`: `--traits ListaDeseos` en SwiftPM.
// Libros que se quieren conseguir y que todavía no están en la biblioteca. Al
// conseguir uno, pasa a la biblioteca como libro pendiente y sale de la lista.
//
// Relación con el libro: un deseo no es un libro (no tiene `Book.id`) hasta que
// se consigue. Entonces se apunta de qué deseo salió el libro
// (`WishFulfillment`), y eso es lo que se borra si después se borra el libro.

/// Un libro que se quiere conseguir.
struct WishlistItem: Identifiable, Codable, Equatable {
    let id: UUID

    /// Obligatorio y no vacío, como el título de `Book`.
    var title: String

    /// Opcional: un autor en blanco se guarda como ausente (`nil`).
    var author: String?

    /// Desde cuándo está en la lista.
    var addedAt: Date

    init(id: UUID = UUID(), title: String, author: String? = nil, addedAt: Date = Date()) {
        self.id = id
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedAuthor = author?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.author = (trimmedAuthor?.isEmpty ?? true) ? nil : trimmedAuthor
        self.addedAt = addedAt
    }

    /// Forma de un título para compararlo con otro: sin mayúsculas, sin tildes y
    /// sin espacios de más. «Cien años de soledad» y « cien anos  de soledad »
    /// son el mismo libro.
    static func matchKey(_ title: String) -> String {
        title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }
}

/// Un deseo cumplido: el libro de la biblioteca que salió de la lista.
struct WishFulfillment: Codable, Equatable {
    /// Libro que se creó en la biblioteca (`Book.id`).
    let bookID: UUID

    /// Desde cuándo estaba en la lista de deseos.
    let wishedSince: Date

    /// Cuándo se consiguió: el día que pasó a la biblioteca.
    let acquiredAt: Date
}

/// Lo que guarda O6 en su fichero: los deseos pendientes y los cumplidos.
struct SavedWishlist: Codable, Equatable {
    var items: [WishlistItem] = []
    var fulfilled: [WishFulfillment] = []
}

extension SavedWishlist {
    /// Deseos de ejemplo: libros que no están entre los de ejemplo del Core.
    static let samples = SavedWishlist(items: [
        WishlistItem(title: "Rayuela", author: "Julio Cortázar",
                     addedAt: Date().addingTimeInterval(-20 * 86_400)),
        WishlistItem(title: "La sombra del viento", author: "Carlos Ruiz Zafón",
                     addedAt: Date().addingTimeInterval(-3 * 86_400)),
    ])
}
#endif
