#if Notas
import Foundation
import SwiftUI

/// Plugin de F2 · Notas y citas.
///
/// Es un plugin de datos (al borrar un libro, borra sus notas y citas) y de
/// vista (la sección del detalle y su ajuste). Envuelve al ViewModel de F2: la
/// vista recibe datos y closures, nunca el ViewModel.
///
/// El núcleo no lo nombra: solo `NetanbookApp` lo crea y lo registra, dentro
/// de `#if Notas`. Las notas van en su propio fichero (`netanbook-notas.json`),
/// fuera de `Book`.
final class NotesPlugin: DataPlugin, ViewPlugin {
    let name = "F2 · Notas y citas"

    private let config: AppConfig
    private let viewModel: BookNotesViewModel

    init(config: AppConfig, viewModel: BookNotesViewModel = BookNotesViewModel()) {
        self.config = config
        self.viewModel = viewModel
    }

    // MARK: - DataPlugin

    /// Al borrar un libro, fuera sus notas y citas.
    func willDeleteBook(_ book: Book) {
        viewModel.removeNotes(bookID: book.id)
    }

    // MARK: - ViewPlugin

    /// El ajuste «Mostrar notas y citas».
    var isEnabled: Bool { config.showNotes }

    func bookDetailView(for book: Book) -> some View {
        BookNotesView(data: notesData(for: book.id))
    }

    func settingsView() -> some View {
        Toggle("Mostrar notas y citas", isOn: Binding(
            get: { self.config.showNotes },
            set: { self.config.showNotes = $0 }
        ))
    }

    /// Lo que la sección del detalle puede leer y hacer con las notas de un libro.
    func notesData(for bookID: UUID) -> NotesForBook {
        NotesForBook(
            notes: { self.viewModel.notes(for: bookID) },
            add: { self.viewModel.addNote(bookID: bookID, kind: $0, text: $1, page: $2) },
            update: { self.viewModel.updateNote(id: $0, kind: $1, text: $2, page: $3) },
            remove: { self.viewModel.removeNote(id: $0) }
        )
    }
}
#endif
