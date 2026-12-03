#if ListaDeseos
import Foundation
import Observation

/// Formulario de la sección de la lista de deseos: el libro que se escribe y el
/// resultado de la última acción. Es estado de la pantalla (no se guarda).
///
/// Vive fuera de la vista, como los de F2 y O2: en Windows, SwiftOpenUI monta
/// aparte las vistas con `@State` y la lista no les deja sitio en la cabecera.
/// Lo que se escribe no se observa: escribir no redibuja la lista. Las acciones
/// cambian los deseos o el mensaje, que sí se observan.
@Observable
final class WishlistForm {
    @ObservationIgnored var title = ""
    @ObservationIgnored var author = ""

    /// Resultado de la última acción, o por qué no se ha podido hacer.
    private(set) var message: String?

    /// Apunta el libro escrito. Si se apunta, vacía el formulario; si no, lo
    /// deja como está. En los dos casos explica el resultado en `message`.
    func add(with data: WishlistForLibrary) {
        let wished = title.trimmingCharacters(in: .whitespacesAndNewlines)
        switch data.add(title, author) {
        case .added:
            title = ""
            author = ""
            message = "«\(wished)» está en tu lista de deseos"
        case .invalidTitle:
            message = "Escribe el título del libro que quieres"
        case .alreadyWished:
            message = "Ese libro ya está en tu lista de deseos"
        case .alreadyInLibrary:
            message = "Ese libro ya está en tu biblioteca"
        }
    }

    /// «¡Lo tengo!»: pasa el deseo a la biblioteca, como pendiente.
    func acquire(_ item: WishlistItem, with data: WishlistForLibrary) {
        message = data.acquire(item.id)
            ? "«\(item.title)» ha pasado a tu biblioteca como pendiente"
            : "No se ha podido pasar «\(item.title)» a la biblioteca"
    }

    /// «Quitar»: el deseo sale de la lista sin pasar a la biblioteca.
    func remove(_ item: WishlistItem, with data: WishlistForLibrary) {
        data.remove(item.id)
        message = "«\(item.title)» ya no está en tu lista de deseos"
    }
}
#endif
