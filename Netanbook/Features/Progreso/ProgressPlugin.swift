#if Progreso
import Foundation
import SwiftUI

/// Plugin de F1 · Progreso.
///
/// - Como plugin de **datos**: el progreso de cada libro vive en su propio
///   fichero (`netanbook-progreso.json`), fuera de `Book`. Al borrar un libro,
///   el registro le avisa y borra su progreso.
/// - Como plugin de **vista**: aporta la barra con «+10 páginas» en la fila, la
///   sección «Progreso de lectura» en el detalle y su interruptor en Ajustes.
///
/// Otros plugins que dependen de F1 (O1 Sesiones de lectura) lo reciben en su
/// `init` y usan `progress(for:)` y `setCurrentPage(bookID:page:)`.
final class ProgressPlugin: DataPlugin, ViewPlugin {
    let name = "F1 · Progreso"

    private let config: AppConfig
    /// El ViewModel de F1: dueño de los datos de progreso.
    let viewModel: ReadingProgressViewModel

    init(config: AppConfig, viewModel: ReadingProgressViewModel = ReadingProgressViewModel()) {
        self.config = config
        self.viewModel = viewModel
    }

    // MARK: - Lo que usan los plugins que dependen de F1

    /// Progreso de un libro, o `nil` si todavía no tiene.
    func progress(for bookID: UUID) -> ReadingProgress? {
        viewModel.progress(for: bookID)
    }

    /// Cambia la página actual y conserva el total. Devuelve `false` si no es válida.
    @discardableResult
    func setCurrentPage(bookID: UUID, page: Int) -> Bool {
        viewModel.setCurrentPage(bookID: bookID, page: page)
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        viewModel.removeProgress(bookID: book.id)
    }

    // MARK: - ViewPlugin

    /// El ajuste «Mostrar el progreso de lectura».
    var isEnabled: Bool { config.showProgress }

    func bookRowView(for book: Book) -> some View {
        ReadingProgressView(
            progress: viewModel.progress(for: book.id),
            advance: { self.viewModel.advance(bookID: book.id) }
        )
    }

    func bookDetailView(for book: Book) -> some View {
        ReadingProgressEditView(data: ProgressForBook(
            progress: { self.viewModel.progress(for: book.id) },
            save: { self.viewModel.setProgress(bookID: book.id, currentPage: $0, totalPages: $1) }
        ))
    }

    func settingsView() -> some View {
        Toggle("Mostrar el progreso de lectura", isOn: Binding(
            get: { self.config.showProgress },
            set: { self.config.showProgress = $0 }
        ))
    }
}
#endif
