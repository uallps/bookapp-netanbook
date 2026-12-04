#if ImportarExportar
import Foundation

// O7 · Exportar e importar CSV (opcional). Solo se compila con la variable
// `ImportarExportar`: `--traits ImportarExportar` en SwiftPM o el target
// «Netanbook ImportarExportar» en Xcode.
//
// Relación con el libro: cada fila del CSV se corresponde con un `Book` del
// Core. Solo usa los campos del Core, así funciona sin ninguna otra feature, y
// no guarda datos propios.

/// Formato de fichero admitido. Se importan los dos; se exporta en el de Netanbook.
enum CSVFormat: String, CaseIterable, Sendable {
    case netanbook = "Netanbook"
    case goodreads = "Goodreads"
}

/// Fila de un fichero CSV con los datos del Core de un libro.
struct CSVBookRecord: Equatable, Sendable {
    var title: String
    var author: String?

    /// Texto del estado tal como aparece en el fichero
    /// (en Goodreads: "to-read", "currently-reading", "read").
    var statusText: String

    /// Estado de lectura que corresponde a `statusText`. Un texto vacío o
    /// desconocido (por ejemplo, una estantería propia de Goodreads) es Pendiente.
    func status(in format: CSVFormat) -> ReadingStatus {
        let text = statusText.csvNormalized
        switch format {
        case .netanbook:
            return ReadingStatus.allCases.first { $0.displayName.csvNormalized == text } ?? .pending
        case .goodreads:
            switch text {
            case "read": return .finished
            case "currently-reading": return .reading
            default: return .pending
            }
        }
    }
}

extension String {
    /// Texto para comparar: sin mayúsculas, tildes ni espacios de más.
    /// «  Título » y «titulo» son iguales.
    var csvNormalized: String {
        csvSingleSpaced.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// Sin espacios en los extremos y con uno solo entre palabras (Goodreads
    /// exporta algunos autores con dos: «J.R.R.  Tolkien»).
    var csvSingleSpaced: String {
        split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }
}
#endif
