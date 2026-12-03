#if ListaDeseos
import Foundation
import SwiftUI

/// Lo que la sección de la lista de deseos necesita, sin conocer ningún
/// ViewModel: cómo leer los deseos y las acciones, como closures. Lo crea el
/// plugin con lo que le pasa el listado (`LibraryContext`).
struct WishlistForLibrary {
    let items: () -> [WishlistItem]
    /// Apunta un libro: título y autor (opcional).
    let add: (String, String?) -> WishlistAddResult
    /// Pasa el deseo a la biblioteca. Devuelve `false` si no se ha podido.
    let acquire: (UUID) -> Bool
    let remove: (UUID) -> Void
}

/// El formulario de la sección (`WishlistForm`) como enlaces y closures. La
/// vista no guarda el objeto: en Windows, una vista con un objeto observable
/// guardado se monta aparte y la lista no le deja sitio.
struct WishlistFormForLibrary {
    let title: Binding<String>
    let author: Binding<String>
    let message: () -> String?
    /// Apunta el libro escrito.
    let add: () -> Void
    let acquire: (WishlistItem) -> Void
    let remove: (WishlistItem) -> Void
}

extension WishlistForm {
    /// El formulario como enlaces y closures para la vista, con las acciones de la lista.
    func access(with data: WishlistForLibrary) -> WishlistFormForLibrary {
        WishlistFormForLibrary(
            title: Binding(get: { self.title }, set: { self.title = $0 }),
            author: Binding(get: { self.author }, set: { self.author = $0 }),
            message: { self.message },
            add: { self.add(with: data) },
            acquire: { self.acquire($0, with: data) },
            remove: { self.remove($0, with: data) }
        )
    }
}

/// Sección de O6 · Lista de deseos, encima de los libros: los libros que se
/// quieren conseguir, cada uno con «¡Lo tengo!» (pasa a la biblioteca como
/// pendiente) y «Quitar», y un formulario para apuntar otro.
///
/// No conoce ningún ViewModel ni tiene estado propio: lee los deseos y el
/// formulario con closures en su `body`. En Windows, SwiftOpenUI monta aparte
/// las vistas con estado y la lista no les deja sitio en la cabecera; sin
/// estado, se dibuja con la lista, como la de F5.
///
/// La sección tiene siempre el mismo alto: la lista va en un área desplazable
/// de alto fijo y la línea del mensaje está siempre (vacía si no hay mensaje).
struct WishlistView: View {
    let data: WishlistForLibrary
    let form: WishlistFormForLibrary

    var body: some View {
        let items = data.items()
        Section(header: Text("Lista de deseos (\(items.count))")) {
            ScrollView {
                VStack(alignment: .leading) {
                    if items.isEmpty {
                        Text("No hay libros en tu lista de deseos")
                            .bookCaption()
                    }
                    ForEach(items) { item in
                        HStack {
                            Text(Self.label(for: item))
                            Button("¡Lo tengo!") { form.acquire(item) }
                            Button("Quitar") { form.remove(item) }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 80)
            TextField("Libro que quieres conseguir", text: form.title)
            HStack {
                TextField("Autor (opcional)", text: form.author)
                Button("Apuntar", action: form.add)
            }
            Text(form.message() ?? " ")
                .bookCaption()
        }
    }

    /// Una línea por deseo: título y, si se conoce, autor.
    static func label(for item: WishlistItem) -> String {
        guard let author = item.author else { return item.title }
        return "\(item.title) · \(author)"
    }
}
#endif
