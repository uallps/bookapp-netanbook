#if Categorias
import SwiftUI

/// Plugin de F3 · Categorías.
///
/// Es un plugin de datos (al borrar un libro quita sus asignaciones), de vista
/// (filtro en la cabecera, nombres en la fila, sección en el detalle y ajuste) y
/// de filtro (con una categoría elegida, solo se ven sus libros). Envuelve al
/// ViewModel de F3: las vistas reciben datos y closures, nunca el ViewModel.
final class CategoriesPlugin: DataPlugin, ViewPlugin, BookFilterPlugin {
    let name = "F3 · Categorías"

    private let config: AppConfig
    private let viewModel: BookCategoriesViewModel

    init(config: AppConfig, viewModel: BookCategoriesViewModel = BookCategoriesViewModel()) {
        self.config = config
        self.viewModel = viewModel
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        viewModel.removeAssignments(bookID: book.id)
    }

    // MARK: - BookFilterPlugin

    /// Apagado o sin categoría elegida, se ven todos los libros.
    func includes(_ book: Book) -> Bool {
        guard isEnabled, let categoryID = viewModel.activeFilterID else { return true }
        return viewModel.isAssigned(bookID: book.id, categoryID: categoryID)
    }

    // MARK: - ViewPlugin

    /// El ajuste «Mostrar categorías».
    var isEnabled: Bool { config.showCategories }

    func libraryHeaderView(library: LibraryContext) -> some View {
        CategoryFilterView(
            categories: viewModel.sortedCategories(),
            selected: viewModel.activeFilterID,
            select: { self.viewModel.selectFilter($0) }
        )
    }

    /// Los nombres de sus categorías; un libro sin categorías no añade nada.
    @ViewBuilder
    func bookRowView(for book: Book) -> some View {
        let names = viewModel.categories(for: book.id).map { $0.name }
        if !names.isEmpty {
            Text(names.joined(separator: " · "))
                .bookCaption(color: .bookAccent)
        }
    }

    func bookDetailView(for book: Book) -> some View {
        BookCategoriesView(data: categoriesData(for: book.id))
    }

    func settingsView() -> some View {
        Toggle("Mostrar categorías", isOn: Binding(
            get: { self.config.showCategories },
            set: { self.config.showCategories = $0 }
        ))
    }

    /// Lo que la sección del detalle puede leer y hacer con las categorías de un libro.
    private func categoriesData(for bookID: UUID) -> CategoriesForBook {
        CategoriesForBook(
            all: { self.viewModel.sortedCategories() },
            isAssigned: { self.viewModel.isAssigned(bookID: bookID, categoryID: $0) },
            setAssigned: { self.viewModel.setAssigned($1, bookID: bookID, categoryID: $0) },
            nameExists: { self.viewModel.nameExists($0, excluding: $1) },
            create: { self.viewModel.createAndAssign(name: $0, bookID: bookID) },
            rename: { self.viewModel.renameCategory(id: $0, to: $1) },
            remove: { self.viewModel.removeCategory(id: $0) }
        )
    }
}
#endif
