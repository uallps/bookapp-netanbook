#if Prestamos
import Foundation
import SwiftUI

/// Plugin de O2 · Préstamos.
///
/// Es un plugin de datos (al borrar un libro, borra sus préstamos) y de vista:
/// en la fila, a quién está prestado el libro (y si ya ha vencido); en el
/// detalle, la sección de préstamos; y su ajuste. Envuelve al ViewModel de O2:
/// las vistas reciben datos y closures, nunca el ViewModel.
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

    /// En la fila, solo si el libro está prestado. Un libro en casa no añade nada.
    @ViewBuilder
    func bookRowView(for book: Book) -> some View {
        if let loan = viewModel.openLoan(for: book.id) {
            Text(Self.rowText(for: loan))
                .bookCaption(color: loan.isOverdue() ? .red : .bookAccent)
        }
    }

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

    /// Texto de la fila de un libro prestado: «Prestado a Ana» o, si ya pasó
    /// el día de devolución, «Prestado a Ana · ¡vencido!».
    static func rowText(for loan: BookLoan, at date: Date = Date()) -> String {
        let text = "Prestado a \(loan.borrowerName)"
        return loan.isOverdue(at: date) ? text + " · ¡vencido!" : text
    }
}
#endif
