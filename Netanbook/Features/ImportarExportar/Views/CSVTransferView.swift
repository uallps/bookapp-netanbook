#if ImportarExportar
import Foundation
import SwiftUI
#if canImport(UniformTypeIdentifiers)
import UniformTypeIdentifiers
#endif

/// Sección de O7 · Exportar e importar CSV, en la cabecera del listado.
///
/// En macOS e iOS el fichero se elige con el panel del sistema (el sandbox no
/// deja abrir una ruta cualquiera). SwiftOpenUI no tiene ese panel: en Linux y
/// Windows se escribe el nombre o la ruta del fichero.
///
/// La sección tiene siempre las mismas filas: en Windows, SwiftOpenUI no
/// recoloca las secciones de debajo cuando una crece (ver BookNotesView).
struct CSVTransferView: View {
    let model: CSVTransferViewModel
    /// Todos los libros de la biblioteca.
    let books: [Book]
    /// Añade los libros importados; devuelve cuántos ha añadido.
    let add: ([Book]) -> Int

#if canImport(UniformTypeIdentifiers)
    @State private var isExporting = false
    @State private var isImporting = false

    var body: some View {
        Section(header: Text("Exportar e importar CSV")) {
            Button("Exportar a CSV…") { isExporting = true }
                .disabled(books.isEmpty)
                .fileExporter(
                    isPresented: $isExporting,
                    document: CSVDocument(data: BookCSV.data(for: books)),
                    contentType: .commaSeparatedText,
                    defaultFilename: CSVTransferViewModel.defaultFilename
                ) { result in
                    switch result {
                    case .success: model.exportDidFinish(count: books.count, succeeded: true)
                    case .failure: model.exportDidFinish(count: 0, succeeded: false)
                    }
                }
            Button("Importar CSV…") { isImporting = true }
                .fileImporter(
                    isPresented: $isImporting,
                    allowedContentTypes: [.commaSeparatedText, .plainText]
                ) { result in
                    switch result {
                    case .success(let url): model.importBooks(from: url, existing: books, add: add)
                    case .failure: model.importDidFail()
                    }
                }
            Text(model.message)
                .bookCaption()
        }
    }
#else
    var body: some View {
        @Bindable var form = model
        Section(header: Text("Exportar e importar CSV")) {
            TextField("Fichero .csv (en Documentos) o ruta completa", text: $form.path)
            HStack {
                Button("Exportar") {
                    model.exportBooks(books)
                }
                Button("Importar") {
                    model.importBooks(existing: books, add: add)
                }
            }
            Text(model.message)
                .bookCaption()
        }
    }
#endif
}

#if canImport(UniformTypeIdentifiers)
/// El CSV que escribe el panel de exportar del sistema. `nonisolated` porque
/// SwiftUI lo usa fuera del hilo principal.
nonisolated struct CSVDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.commaSeparatedText]

    let data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
#endif
#endif
