#if ListaDeseos
import Foundation
import SwiftUI

/// Plugin de O6 · Lista de deseos.
///
/// De vista: la lista va en la cabecera del listado, encima de los libros. Para
/// pasar un deseo a la biblioteca usa la closure `addBook` del `LibraryContext`
/// que le da el listado: no conoce el ViewModel del Core. En el detalle de un
/// libro que salió de la lista, desde cuándo se quería. Y su ajuste.
///
/// De datos: los deseos no son libros, así que borrar un libro no les afecta.
/// Lo que se borra es la marca «salió de la lista de deseos» de ese libro.
///
/// El núcleo no lo nombra: solo `NetanbookApp` lo crea y lo registra, dentro
/// de `#if ListaDeseos`. La lista va en su propio fichero
/// (`netanbook-deseos.json`), fuera de `Book`.
final class WishlistPlugin: DataPlugin, ViewPlugin {
    let name = "O6 · Lista de deseos"

    private let config: AppConfig
    private let viewModel: WishlistViewModel
    /// El formulario de la sección (lo que se escribe y el último mensaje). No se guarda.
    let form = WishlistForm()

    init(config: AppConfig, viewModel: WishlistViewModel = WishlistViewModel()) {
        self.config = config
        self.viewModel = viewModel
    }

    // MARK: - DataPlugin

    /// Al borrar un libro que salió de la lista, se olvida de qué deseo salió.
    func willDeleteBook(_ book: Book) {
        viewModel.removeFulfillment(bookID: book.id)
    }

    // MARK: - ViewPlugin

    /// El ajuste «Mostrar lista de deseos».
    var isEnabled: Bool { config.showWishlist }

    func libraryHeaderView(library: LibraryContext) -> some View {
        let data = wishlistData(library: library)
        return WishlistView(data: data, form: form.access(with: data))
    }

    /// Solo en los libros que salieron de la lista; los demás no añaden nada.
    @ViewBuilder
    func bookDetailView(for book: Book) -> some View {
        if let fulfillment = viewModel.fulfillment(for: book.id) {
            Text(Self.originText(for: fulfillment))
                .bookCaption(color: .bookAccent)
        }
    }

    func settingsView() -> some View {
        Toggle("Mostrar lista de deseos", isOn: Binding(
            get: { self.config.showWishlist },
            set: { self.config.showWishlist = $0 }
        ))
    }

    /// Lo que la sección de la cabecera puede leer y hacer. Los títulos de la
    /// biblioteca sirven para no desear un libro que ya se tiene, y `addBook`,
    /// para pasar un deseo a la biblioteca.
    func wishlistData(library: LibraryContext) -> WishlistForLibrary {
        WishlistForLibrary(
            items: { self.viewModel.items },
            add: { self.viewModel.add(title: $0, author: $1, libraryTitles: library.books.map { $0.title }) },
            acquire: { self.viewModel.acquire(id: $0, addBook: library.addBook) != nil },
            remove: { self.viewModel.remove(id: $0) }
        )
    }

    /// Línea del detalle de un libro que salió de la lista.
    static func originText(for fulfillment: WishFulfillment) -> String {
        "De tu lista de deseos: lo querías desde el \(format(fulfillment.wishedSince))"
            + " y lo conseguiste el \(format(fulfillment.acquiredAt))"
    }

    /// Un solo formateador para todas las fechas (crear uno es costoso).
    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter
    }()

    private static func format(_ date: Date) -> String {
        dateFormatter.string(from: date)
    }
}
#endif
