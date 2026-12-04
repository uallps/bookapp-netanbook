# Notas de parche · F2 y O2 como plugins, y O6 Lista de deseos

**Rama:** `marcos-O6` (sale de `main` en `51511d5`, con el sistema de plugins de Camila) · **Fecha:** 3 de diciembre de 2026 · **Autor:** Marcos Sánchez García

Es la tarea **A** del reparto: pasar mis características a plugins y hacer mi segunda original, **O6 · Lista de deseos**, en su propia rama. Las notas anteriores (F2 y O2 dentro del núcleo) siguen en [Notas_de_parche.md](Notas_de_parche.md).

## Resumen

| Qué | Cómo queda |
|---|---|
| **F2 · Notas y citas** | Plugin `NotesPlugin` (datos + vista). El núcleo ya no la nombra. |
| **O2 · Préstamos** | Plugin `LoansPlugin` (datos + vista). El núcleo ya no la nombra. |
| **O6 · Lista de deseos** (nueva) | Plugin `WishlistPlugin` (datos + vista), trait `ListaDeseos`, target de Xcode «Netanbook ListaDeseos». |
| **Pruebas** | 51 pruebas con `--traits Notas,Prestamos,ListaDeseos` y 105 con todos los traits, sin fallos (Windows, Swift 6.3.3). |
| **Interfaz en Windows** | `scripts/probar-notas-prestamos-deseos.ps1` prueba F2, O2 y O6 de principio a fin, y pasa. |
| **CI** | macOS compila el scheme nuevo; Linux compila O6 y el producto F2+O2+O6 y pasa sus pruebas; Windows ejecuta la prueba de interfaz. |

## O6 · Lista de deseos

**Definición:** libros que se quieren conseguir y que todavía no están en la biblioteca. Al conseguir uno, pasa a la biblioteca como pendiente y sale de la lista.

**Casos de uso:**

1. **Ver la lista**, encima de los libros, con cuántos hay: «Lista de deseos (2)».
2. **Apuntar un libro**: título obligatorio y autor opcional. Avisa si falta el título, si el libro ya está en la lista o si ya está en la biblioteca. Los títulos se comparan sin mayúsculas, tildes ni espacios de más: «cien anos de soledad» es «Cien años de soledad».
3. **«¡Lo tengo!»**: el libro pasa a la biblioteca como pendiente, con su autor, y sale de la lista.
4. **Detalle del libro conseguido**: «De tu lista de deseos: lo querías desde el 13/11/2026 y lo conseguiste el 03/12/2026».
5. **«Quitar»**: el libro sale de la lista sin pasar a la biblioteca.
6. **Persistencia**: todo se guarda en `Documentos/netanbook-deseos.json` y se conserva al reiniciar. Al borrar un libro que salió de la lista, se borra su marca; los deseos pendientes no se tocan.

**Restricciones:** no requiere ni excluye ninguna característica. Se integra con el Core por el alta de libros (`LibraryContext.addBook`), sin conocer su ViewModel.

| Lista de deseos | Apuntar un libro | «¡Lo tengo!» | Detalle del libro conseguido |
|---|---|---|---|
| ![](capturas/o6-1-lista-deseos.png) | ![](capturas/o6-2-deseo-apuntado.png) | ![](capturas/o6-3-lo-tengo.png) | ![](capturas/o6-4-detalle-deseo-cumplido.png) |

## Arquitectura: cómo entran en la app sin acoplar el núcleo

Cada característica es un plugin dentro de su carpeta y de su `#if`. Solo `NetanbookApp` los nombra, al registrarlos:

```swift
#if Notas
        PluginRegistry.shared.register(NotesPlugin(config: config))
#endif
#if Prestamos
        PluginRegistry.shared.register(LoansPlugin(config: config))
#endif
#if ListaDeseos
        PluginRegistry.shared.register(WishlistPlugin(config: config))
#endif
```

| Plugin | Protocolos | Huecos | Sus datos | Al borrar un libro (`willDeleteBook`) |
|---|---|---|---|---|
| `NotesPlugin` (F2) | `DataPlugin`, `ViewPlugin` | detalle, Ajustes | `netanbook-notas.json` | borra las notas y citas del libro |
| `LoansPlugin` (O2) | `DataPlugin`, `ViewPlugin` | detalle, Ajustes | `netanbook-prestamos.json` | borra su préstamo abierto y su historial |
| `WishlistPlugin` (O6) | `DataPlugin`, `ViewPlugin` | cabecera, detalle, Ajustes | `netanbook-deseos.json` | olvida de qué deseo salió el libro |

- **Los datos no están en `Book`:** cada plugin los guarda en su fichero, enlazados por el `id` del libro (O6 guarda además los deseos, que aún no son libros).
- **El núcleo no los conoce:** `BookListView`, `BookDetailView`, `BookRowView` y `SettingsView` solo hablan con `PluginRegistry`. Esta búsqueda no devuelve nada:
  `grep -rn "NotesPlugin\|LoansPlugin\|WishlistPlugin\|BookNotes\|BookLoans\|Wishlist" Netanbook/Core Netanbook/Features/Settings`
- **Borrado (patrón observador):** `BookListViewModel.removeBook` avisa al registro y el registro avisa a cada `DataPlugin`.
- **Vistas (MVVM):** las vistas reciben datos y closures (`NotesForBook`, `LoansForBook`, `WishlistForLibrary`), nunca un ViewModel. El formulario de O6 vive en `WishlistForm` y llega a la vista como enlaces (`Binding`) y closures.

Estructura de O6:

```
Netanbook/Features/ListaDeseos/
├── Models/WishlistItem.swift            WishlistItem, WishFulfillment, SavedWishlist
├── Persistence/WishlistStorage.swift    protocolo, JSON (atómico) y Mock
├── ViewModels/WishlistViewModel.swift   apuntar, quitar, «¡Lo tengo!», origen del libro
├── ViewModels/WishlistForm.swift        formulario de la sección (no se guarda)
├── Views/WishlistView.swift             sección de la cabecera, sin estado propio
└── WishlistPlugin.swift                 DataPlugin + ViewPlugin
```

## SwiftOpenUI en Windows: qué se ha encontrado

Al probar en Windows aparecieron límites de SwiftOpenUI (Win32) que deciden cómo se escriben las vistas de los plugins. Están explicados para el equipo en [docs/plugins/como-migrar-una-feature.md](../plugins/como-migrar-una-feature.md#en-windows-vistas-con-y-sin-estado).

1. **Cabecera del listado.** Una vista con `@State` se monta aparte, después de la lista, y la lista no le deja sitio: la primera versión de O6 salía con alto 0 encima de los libros. Ahora `WishlistView` no tiene estado y se dibuja con la lista, como la de F5.
2. **Detalle del libro.** Al revés: una sección sin estado no se redibuja sola, porque el detalle se pinta fuera del seguimiento de cambios. F2 y O2 conservan su `@State`.
3. **Fallo que ya estaba en `main`.** Si el listado se redibuja con el detalle abierto (por ejemplo, al editar el título o el estado), SwiftOpenUI vuelve a montar las secciones con estado del detalle y no las pinta. Afecta a F1, O1, F2, F3, F4 y O2. Al volver al listado y abrir de nuevo el libro se ven bien. Comprobado compilando `main` (`51511d5`, sin plugins de F2/O2): al editar el título, la sección de préstamo salta encima de la de notas.
   - Por eso O2 **no** pone «Prestado a…» en la fila. Lo probé, y la fila hacía que cada préstamo redibujara el listado con el detalle abierto, justo lo que provoca el fallo.
   - Probé otros dos arreglos dentro de la app, un alto fijo (`.frame`) y secciones del detalle sin estado. Ninguno lo resuelve: el arreglo tiene que ir en SwiftOpenUI (montaje diferido de las vistas con estado, commit `059e3d8`). El SwiftOpenUI del curso no tiene commits más nuevos.
4. **Pintado al cambiar de sección.** Al pasar de Libros a Ajustes quedan restos del título anterior en la barra de navegación. Son píxeles que Windows no repinta, no controles, y también pasaba en `main`.

## Verificación

En Windows 11, con Swift 6.3.3:

- `swift build` del producto base, de `--traits ListaDeseos` y de `--traits Notas,Prestamos,ListaDeseos`: compilan.
- `swift test --traits Notas,Prestamos,ListaDeseos`: 51 pruebas, 0 fallos. Con todos los traits (los de `main` más `ListaDeseos`): 105 pruebas, 0 fallos.
- Pruebas nuevas:
  - `NotesPluginTests` y `LoansPluginTests`: borrado a través del registro y huecos según el ajuste.
  - `WishlistViewModelTests`: apuntar, avisos, «¡Lo tengo!», quitar, persistencia y origen.
  - `WishlistPluginTests`: alta en el listado del Core, borrado y huecos.
  - `WishlistFormTests`: mensajes y formulario.
- `scripts/probar-notas-prestamos-deseos.ps1`, **superada**:
  - F2: crear, editar y borrar notas.
  - O2: devolver y prestar.
  - Reinicio y borrado del libro (sus notas y préstamos desaparecen de los JSON).
  - O6: avisos, apuntar, «¡Lo tengo!», detalle, quitar, reinicio y borrado del libro conseguido.
  - Aparta tus `Documentos\netanbook-*.json` y los devuelve al terminar, y deja los Ajustes como estaban.
- Proyecto de Xcode: target «Netanbook ListaDeseos» (`es.ual.Netanbook.ListaDeseos`, `SWIFT_ACTIVE_COMPILATION_CONDITIONS = "ListaDeseos $(inherited)"`). Se comprobó su estructura con un script (llaves, ids únicos y referencias). Sus ajustes son los de «Netanbook Prestamos» salvo el nombre. Lo compila la CI de macOS.

## Cómo probarlo

- **Windows o Linux:**
  ```sh
  swift run Netanbook --traits Notas,Prestamos,ListaDeseos
  ```
  Después, en **Ajustes**, activa «Mostrar notas y citas», «Mostrar préstamos» y «Mostrar lista de deseos».
- **macOS:** scheme «Netanbook ListaDeseos» (o «Netanbook Notas» y «Netanbook Prestamos»).
- **Pruebas:**
  ```sh
  swift test --traits Notas,Prestamos,ListaDeseos
  ```
- **Interfaz en Windows** (no toques el ratón mientras dura):
  ```sh
  powershell -ExecutionPolicy Bypass -File scripts/probar-notas-prestamos-deseos.ps1
  ```

## Commits de la rama

1. *F2 Notas y citas y O2 Préstamos migradas a plugins*
2. *O2 sin línea en la fila del listado*
3. *O6 Lista de deseos como plugin*
4. *Documentación de los plugins de F2, O2 y O6 y guion del bloque individual*

## Pendiente

- **Fusión con `javi-O7`.** Javier también quita sus bloques de `BookListView`, `BookDetailView` y `SettingsView`, y toca `AppConfig`, `Package.swift`, la CI y el proyecto de Xcode. Las fusiones chocarán en listas y comentarios, no en lógica: hay que quedarse con las dos partes.
- **Productos Base, Común y Premium** (tarea C). Premium debe llevar `ListaDeseos`.
- **El fallo de SwiftOpenUI del punto 3**, para comentarlo con el profesor.
