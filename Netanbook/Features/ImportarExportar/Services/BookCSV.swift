#if ImportarExportar
import Foundation

/// Lo que se ha leído de un CSV.
struct CSVImport: Equatable {
    let format: CSVFormat
    /// Filas con título, en el orden del fichero.
    let records: [CSVBookRecord]
    /// Filas descartadas porque no tienen título.
    let rowsWithoutTitle: Int
}

/// Convierte la biblioteca en un CSV y un CSV en libros. No toca ficheros.
enum BookCSV {
    /// Columnas del formato de Netanbook.
    static let header = ["Título", "Autor", "Estado"]

    /// CSV de Netanbook, en UTF-8 con BOM: sin él, Excel muestra mal las tildes.
    static func data(for books: [Book]) -> Data {
        let rows = books.map { [$0.title, $0.author ?? "", $0.status.displayName] }
        var data = Data([0xEF, 0xBB, 0xBF])
        data.append(Data(CSVText.encode([header] + rows).utf8))
        return data
    }

    /// Lee un CSV de Netanbook o de Goodreads; el formato se reconoce por la
    /// cabecera. La única columna obligatoria es la del título, y el orden de
    /// las columnas da igual.
    static func parse(_ data: Data) throws -> CSVImport {
        var rows = try CSVText.decode(text(from: data))
        guard !rows.isEmpty else { throw CSVError.unknownHeader }
        let columns = rows.removeFirst().map { $0.csvNormalized }

        func column(_ names: [String]) -> Int? {
            columns.firstIndex { names.contains($0) }
        }
        guard let titleColumn = column(["titulo", "title"]) else { throw CSVError.unknownHeader }
        let authorColumn = column(["autor", "author"])
        let shelfColumn = column(["exclusive shelf"])
        let statusColumn = shelfColumn ?? column(["estado"])

        // Una fila puede tener menos campos que la cabecera.
        func value(_ column: Int?, in row: [String]) -> String {
            guard let column, row.indices.contains(column) else { return "" }
            return row[column].csvSingleSpaced
        }

        var records: [CSVBookRecord] = []
        for row in rows {
            let title = value(titleColumn, in: row)
            guard Book.isValidTitle(title) else { continue }
            let author = value(authorColumn, in: row)
            records.append(CSVBookRecord(
                title: title,
                author: author.isEmpty ? nil : author,
                statusText: value(statusColumn, in: row)
            ))
        }
        return CSVImport(
            format: shelfColumn == nil ? .netanbook : .goodreads,
            records: records,
            rowsWithoutTitle: rows.count - records.count
        )
    }

    /// Texto del fichero. Si no es UTF-8 se lee como Latin-1, que es como guarda
    /// las tildes Excel en Windows. Un byte nulo indica que no es texto.
    private static func text(from data: Data) throws -> String {
        guard !data.contains(0),
              let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1)
        else { throw CSVError.malformed }
        return text
    }
}
#endif
