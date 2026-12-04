#if ImportarExportar
import Foundation

/// Errores al leer un CSV.
nonisolated enum CSVError: Error, Equatable {
    /// El fichero no es texto, o unas comillas abiertas no se cierran.
    case malformed
    /// La cabecera no tiene una columna de título.
    case unknownHeader
}

/// Lectura y escritura del texto CSV (RFC 4180). No sabe qué es un libro:
/// convierte texto en filas de campos y al revés.
enum CSVText {
    // MARK: - Escritura

    /// Une las filas con comas y saltos de línea CRLF.
    static func encode(_ rows: [[String]]) -> String {
        rows.map { row in
            row.map { quoted($0) }.joined(separator: ",") + "\r\n"
        }.joined()
    }

    /// Un campo con comas, comillas o saltos de línea va entre comillas, y sus
    /// comillas se doblan. También con punto y coma o tabulador, para que otro
    /// programa no lo tome por un separador.
    private static func quoted(_ field: String) -> String {
        let special: Set<Unicode.Scalar> = [",", ";", "\t", "\"", "\r", "\n"]
        guard field.unicodeScalars.contains(where: { special.contains($0) }) else { return field }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    // MARK: - Lectura

    /// Separa el texto en filas de campos. Las líneas en blanco se ignoran.
    ///
    /// Recorre `unicodeScalars` y no `Character` porque para Swift «\r\n» es un
    /// solo `Character`.
    static func decode(_ text: String) throws -> [[String]] {
        var scalars = Array(text.unicodeScalars)
        // Marca de orden de bytes (BOM) que escriben Excel y la propia app.
        if scalars.first == "\u{FEFF}" { scalars.removeFirst() }
        let separator = Self.separator(of: scalars)

        var rows: [[String]] = []
        var row: [String] = []
        var field = String.UnicodeScalarView()
        var inQuotes = false
        var wasQuoted = false

        func endField() {
            row.append(String(field))
            field = String.UnicodeScalarView()
            wasQuoted = false
        }
        func endRow() {
            let isBlank = row.isEmpty && field.isEmpty && !wasQuoted
            endField()
            if !isBlank { rows.append(row) }
            row = []
        }

        var index = 0
        while index < scalars.count {
            let scalar = scalars[index]
            let next: Unicode.Scalar? = index + 1 < scalars.count ? scalars[index + 1] : nil
            if inQuotes {
                if scalar == "\"" && next == "\"" {
                    field.append(scalar)
                    index += 1
                } else if scalar == "\"" {
                    inQuotes = false
                } else {
                    field.append(scalar)
                }
            } else if scalar == "\"" && field.isEmpty && !wasQuoted {
                // Solo abren comillas al principio del campo: si van en medio,
                // como en ="0439023483", son parte del texto.
                inQuotes = true
                wasQuoted = true
            } else if scalar == separator {
                endField()
            } else if scalar == "\n" || scalar == "\r" {
                if scalar == "\r" && next == "\n" { index += 1 }
                endRow()
            } else {
                field.append(scalar)
            }
            index += 1
        }
        if inQuotes { throw CSVError.malformed }
        // La última línea puede no acabar en salto de línea.
        endRow()
        return rows
    }

    /// Separador que usa el fichero: el que más aparece en la cabecera. Excel en
    /// español guarda los CSV con punto y coma.
    private static func separator(of scalars: [Unicode.Scalar]) -> Unicode.Scalar {
        let header = scalars.prefix { $0 != "\n" && $0 != "\r" }
        var best: Unicode.Scalar = ","
        var bestCount = header.filter { $0 == best }.count
        let others: [Unicode.Scalar] = [";", "\t"]
        for candidate in others {
            let count = header.filter { $0 == candidate }.count
            if count > bestCount {
                best = candidate
                bestCount = count
            }
        }
        return best
    }
}
#endif
