#if Prestamos
import Foundation
import SwiftUI

/// Plugin de O2 · Préstamos.
///
/// Es un plugin de datos (al borrar un libro, borra sus préstamos) y de vista
/// (la sección del detalle y su ajuste). Envuelve al ViewModel de O2: la vista
/// recibe datos y closures, nunca el ViewModel.
///
/// No aporta nada a la fila a propósito: si la fila leyera los préstamos, cada
/// préstamo redibujaría el listado con el detalle abierto, y en Windows
/// SwiftOpenUI vuelve a montar entonces las secciones del detalle sin pintarlas.
///
/// El núcleo no lo nombra: solo `NetanbookApp` lo crea y lo registra, dentro
/// de `#if Prestamos`. Los préstamos van en su propio fichero
/// (`netanbook-prestamos.json`), fuera de `Book`.
final class LoansPlugin: DataPlugin, ViewPlugin {
    let name = "O2 · Préstamos"

    private let config: AppConfig
    private let viewModel: BookLoansViewModel

    init(config: AppConfig, viewModel: BookLoansViewModel = BookLoansViewModel()) {
        self.config = config
        self.viewModel = viewModel
    }

    // MARK: - DataPlugin

    /// Al borrar un libro, fuera su préstamo abierto y su historial.
    func willDeleteBook(_ book: Book) {
        viewModel.removeLoans(bookID: book.id)
    }

    // MARK: - ViewPlugin

    /// El ajuste «Mostrar préstamos».
    var isEnabled: Bool { config.showLoans }

    func bookDetailView(for book: Book) -> some View {
        BookLoansView(data: loansData(for: book.id))
    }

    func settingsView() -> some View {
        Toggle("Mostrar préstamos", isOn: Binding(
            get: { self.config.showLoans },
            set: { self.config.showLoans = $0 }
        ))
    }

    /// Lo que la sección del detalle puede leer y hacer con los préstamos de un libro.
    func loansData(for bookID: UUID) -> LoansForBook {
        LoansForBook(
            openLoan: { self.viewModel.openLoan(for: bookID) },
            history: { self.viewModel.history(for: bookID) },
            lend: { self.viewModel.lend(bookID: bookID, to: $0, days: $1) },
            markReturned: { self.viewModel.markReturned(id: $0) }
        )
    }
}
#endif
