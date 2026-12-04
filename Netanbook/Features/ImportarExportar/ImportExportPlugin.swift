#if ImportarExportar
import SwiftUI

/// Plugin de O7 · Exportar e importar CSV.
///
/// Es solo un plugin de vista: el CSV es un intercambio de datos y no guarda
/// nada ligado a los libros, así que no es un `DataPlugin`. Aporta la sección de
/// la cabecera del listado y su interruptor de Ajustes.
final class ImportExportPlugin: ViewPlugin {
    let name = "O7 · Exportar e importar CSV"

    private let config: AppConfig
    private let viewModel: CSVTransferViewModel

    init(config: AppConfig, viewModel: CSVTransferViewModel = CSVTransferViewModel()) {
        self.config = config
        self.viewModel = viewModel
    }

    /// El ajuste «Mostrar exportar e importar CSV».
    var isEnabled: Bool { config.showImportExport }

    /// Exporta todos los libros, sin los filtros de otros plugins.
    func libraryHeaderView(library: LibraryContext) -> some View {
        CSVTransferView(model: viewModel, books: library.books, add: library.addBooks)
    }

    func settingsView() -> some View {
        Toggle("Mostrar exportar e importar CSV", isOn: Binding(
            get: { self.config.showImportExport },
            set: { self.config.showImportExport = $0 }
        ))
    }
}
#endif
