import SwiftUI

/// Pantalla principal (Core): la biblioteca agrupada por estado.
struct BookListView: View {
    @State private var viewModel: BookListViewModel
    /// La configuración la crea la app y llega por el entorno: es la misma que edita Ajustes.
    @Environment(AppConfig.self) private var config
#if Valoraciones
    /// ViewModel de F4: independiente del listado y del libro.
    @State private var reviewsViewModel = BookReviewsViewModel()
#endif
#if ObjetivoAnual
    /// ViewModel de O4: independiente del listado y del libro.
    @State private var annualGoalViewModel = AnnualGoalViewModel()
#endif

    init(viewModel: BookListViewModel = BookListViewModel()) {
        _viewModel = State(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            List {
                // Cabecera de los plugins (por ejemplo, F5): el listado no sabe cuáles hay.
                ForEach(PluginRegistry.shared.libraryHeaderViews(library: libraryContext)) { pluginView in
                    pluginView.view
                }
#if ObjetivoAnual
                if config.showAnnualGoal {
                    let validIDs = Set(viewModel.books.map(\.id))
                    AnnualGoalSummaryView(
                        targetBooks: annualGoalViewModel.targetBooks,
                        completedBooks: annualGoalViewModel.completedCount(validBookIDs: validIDs),
                        onChangeTarget: { annualGoalViewModel.setTargetBooks($0) }
                    )
                }
#endif
                ForEach(ReadingStatus.allCases, id: \.self) { status in
                    Section(status.displayName) {
                        ForEach(visibleBooks(with: status)) { book in
                            bookRow(book: book)
                        }
                    }
                }
            }
            .toolbar {
                Button("Añadir libro") {
                    viewModel.addSampleBook()
                }
            }
            .navigationTitle("Libros")
        }
    }

    /// Lo que el listado ofrece a la cabecera de los plugins: los libros y el alta.
    private var libraryContext: LibraryContext {
        LibraryContext(
            books: viewModel.books,
            addBook: { viewModel.addBook(title: $0, author: $1)?.id },
            addBooks: { viewModel.addBooks($0) }
        )
    }

    /// Libros de un estado que se muestran: los que dejan pasar los filtros de
    /// los plugins (por ejemplo, la categoría elegida en F3).
    private func visibleBooks(with status: ReadingStatus) -> [Book] {
        viewModel.books(with: status).filter { PluginRegistry.shared.includes($0) }
    }

    /// Una fila: enlace al detalle del libro, con menú contextual para borrarlo.
    private func bookRow(book: Book) -> some View {
        NavigationLink(destination: detail(for: book)) {
            rowContent(for: book)
                .contextMenu {
                    Button("Eliminar libro") {
                        removeBook(id: book.id)
                    }
                }
        }
    }

    /// Detalle del libro. Con F4 u O4 compiladas y su ajuste activado, le pasa
    /// closures para leer y cambiar sus datos, igual que el enlace al libro: el
    /// detalle no conoce los ViewModels.
    /// (F1, F2, F3, O1, O2 y O3 ya son plugins: el detalle muestra sus vistas a través del registro.)
    private func detail(for book: Book) -> BookDetailView {
#if Valoraciones || ObjetivoAnual
        var detail = BookDetailView(book: binding(for: book))
#if Valoraciones
        if config.showReviews {
            detail.review = ReviewForBook(
                review: { reviewsViewModel.review(for: book.id) },
                save: { reviewsViewModel.saveReview(bookID: book.id, rating: $0, text: $1) },
                remove: { reviewsViewModel.removeReview(bookID: book.id) }
            )
        }
#endif
#if ObjetivoAnual
        if config.showAnnualGoal {
            detail.annualGoal = AnnualGoalForBook(
                completionDate: { annualGoalViewModel.completionDate(for: book.id) },
                markCompletedToday: {
                    annualGoalViewModel.markCompleted(bookID: book.id, on: Date())
                    viewModel.changeStatus(id: book.id, to: .finished)
                },
                clearCompletion: {
                    annualGoalViewModel.clearCompletion(bookID: book.id)
                }
            )
        }
#endif
        return detail
#else
        return BookDetailView(book: binding(for: book))
#endif
    }

    /// Contenido de la fila: el libro y la acción del botón de estado como closure.
    /// (Lo que añaden los plugins, como el progreso de F1, lo pone la propia fila.)
    private func rowContent(for book: Book) -> BookRowView {
        BookRowView(
            book: book,
            changeStatus: {
                viewModel.advanceStatus(id: book.id)
#if ObjetivoAnual
                if let updated = viewModel.book(id: book.id) {
                    annualGoalViewModel.syncBookStatus(bookID: book.id, status: updated.status)
                }
#endif
            }
        )
    }

    /// Un enlace (`Binding`) para que el detalle edite el libro.
    private func binding(for book: Book) -> Binding<Book> {
        Binding(
            get: { viewModel.book(id: book.id) ?? book },
            set: { updatedBook in
                viewModel.updateBook(updatedBook)
#if ObjetivoAnual
                annualGoalViewModel.syncBookStatus(bookID: updatedBook.id, status: updatedBook.status)
#endif
            }
        )
    }

    /// Borra el libro. El ViewModel avisa al registro y cada plugin de datos borra
    /// lo suyo. Las características que aún no son plugins se borran aquí
    /// (F4 y O4): estas líneas desaparecen al migrarlas.
    private func removeBook(id: UUID) {
        viewModel.removeBook(id: id)
#if Valoraciones
        reviewsViewModel.removeReview(bookID: id)
#endif
#if ObjetivoAnual
        annualGoalViewModel.clearCompletion(bookID: id)
#endif
    }
}

#Preview {
    BookListView(viewModel: BookListViewModel(storageProvider: MockBookStorageProvider()))
        .environment(AppConfig())
}