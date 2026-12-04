#if ListaDeseos
import Foundation
import Observation

/// Resultado de apuntar un libro en la lista de deseos.
enum WishlistAddResult: Equatable {
    case added
    /// El título está vacío.
    case invalidTitle
    /// Ese libro ya está en la lista.
    case alreadyWished
    /// Ese libro ya está en la biblioteca: no hace falta desearlo.
    case alreadyInLibrary
}

/// ViewModel de O6 · Lista de deseos.
///
/// Guarda los libros que se quieren conseguir y de qué deseo salió cada libro
/// conseguido. Es independiente del ViewModel del listado: el Core no sabe que
/// existe. Para pasar un deseo a la biblioteca recibe la closure que da de alta
/// el libro. Cada cambio se guarda en el almacenamiento propio de O6
/// (`WishlistStorage`).
@Observable
final class WishlistViewModel {
    /// Deseos pendientes, en el orden en que se apuntaron. Solo este ViewModel
    /// puede modificarlos.
    private(set) var items: [WishlistItem] = []

    /// Deseos cumplidos: qué libros de la biblioteca salieron de la lista.
    private(set) var fulfilled: [WishFulfillment] = []

    @ObservationIgnored private let storage: WishlistStorage

    /// Carga la lista guardada. Si aún no hay nada guardado, empieza con los
    /// deseos de ejemplo.
    init(storage: WishlistStorage = JSONWishlistStorage()) {
        self.storage = storage
        let saved = (try? storage.loadWishlist()) ?? SavedWishlist.samples
        items = saved.items
        fulfilled = saved.fulfilled
    }

    private func save() {
        do {
            try storage.saveWishlist(SavedWishlist(items: items, fulfilled: fulfilled))
        } catch {
            print("No se ha guardado la lista de deseos: \(error)")
        }
    }

    /// Apunta un libro en la lista. No lo apunta si el título está vacío, si ya
    /// está en la lista o si ya está en la biblioteca (`libraryTitles`, los
    /// títulos de sus libros). Los títulos se comparan sin mayúsculas ni tildes.
    @discardableResult
    func add(title: String, author: String? = nil, libraryTitles: [String] = [], now: Date = Date()) -> WishlistAddResult {
        guard Book.isValidTitle(title) else { return .invalidTitle }
        let key = WishlistItem.matchKey(title)
        if items.contains(where: { WishlistItem.matchKey($0.title) == key }) {
            return .alreadyWished
        }
        if libraryTitles.contains(where: { WishlistItem.matchKey($0) == key }) {
            return .alreadyInLibrary
        }
        items.append(WishlistItem(title: title, author: author, addedAt: now))
        save()
        return .added
    }

    /// Quita un deseo de la lista (ya no se quiere). Si no existe, no toca el fichero.
    func remove(id: UUID) {
        let before = items.count
        items.removeAll { $0.id == id }
        if items.count != before { save() }
    }

    /// Pasa un deseo a la biblioteca: lo da de alta con `addBook` (título y
    /// autor; devuelve el `id` del libro nuevo), lo quita de la lista y apunta
    /// de qué deseo salió el libro. Devuelve el `id` del libro, o `nil` si el
    /// deseo no existe o no se ha podido dar de alta; entonces no cambia nada.
    @discardableResult
    func acquire(id: UUID, addBook: (String, String?) -> UUID?, now: Date = Date()) -> UUID? {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return nil }
        let item = items[index]
        guard let bookID = addBook(item.title, item.author) else { return nil }
        items.remove(at: index)
        fulfilled.append(WishFulfillment(bookID: bookID, wishedSince: item.addedAt, acquiredAt: now))
        save()
        return bookID
    }

    /// Si el libro salió de la lista: desde cuándo se quería y cuándo se consiguió.
    func fulfillment(for bookID: UUID) -> WishFulfillment? {
        fulfilled.first { $0.bookID == bookID }
    }

    /// Olvida de qué deseo salió un libro (cuando el libro se borra de la
    /// biblioteca). Si no salió de la lista, no toca el fichero.
    func removeFulfillment(bookID: UUID) {
        let before = fulfilled.count
        fulfilled.removeAll { $0.bookID == bookID }
        if fulfilled.count != before { save() }
    }
}
#endif
