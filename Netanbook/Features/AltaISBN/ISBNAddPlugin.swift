#if AltaISBN
import SwiftUI

/// Plugin de O3 · Alta por ISBN.
///
/// Es un plugin de datos (al borrar un libro olvida su ISBN) y de vista
/// (formulario de alta en la cabecera, ISBN en el detalle y ajuste). Para añadir
/// el libro usa la closure `addBook` que le da el listado: no conoce su ViewModel.
final class ISBNAddPlugin: DataPlugin, ViewPlugin {
    let name = "O3 · Alta por ISBN"

    private let config: AppConfig
    private let viewModel: ISBNAddViewModel

    init(config: AppConfig, viewModel: ISBNAddViewModel = ISBNAddViewModel()) {
        self.config = config
        self.viewModel = viewModel
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        viewModel.removeISBN(bookID: book.id)
    }

    // MARK: - ViewPlugin

    /// El ajuste «Mostrar alta por ISBN».
    var isEnabled: Bool { config.showISBN }

    func libraryHeaderView(library: LibraryContext) -> some View {
        ISBNAddView(
            model: viewModel,
            existingBookIDs: { Set(library.books.map { $0.id }) },
            add: library.addBook
        )
    }

    /// El ISBN del libro; si no se dio de alta con O3, no añade nada.
    @ViewBuilder
    func bookDetailView(for book: Book) -> some View {
        if let isbn = viewModel.isbn(for: book.id) {
            Text("ISBN: \(isbn)")
                .bookCaption()
        }
    }

    func settingsView() -> some View {
        Toggle("Mostrar alta por ISBN", isOn: Binding(
            get: { self.config.showISBN },
            set: { self.config.showISBN = $0 }
        ))
    }
}
#endif
