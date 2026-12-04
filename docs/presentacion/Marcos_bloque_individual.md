# Presentación final · Bloque individual de Marcos (O2 y O6)

Guion para los **5 minutos** del bloque individual, siguiendo la *Guía de presentación final* (apartado 2). Responsable de la común **F2 · Notas y citas**; originales **O2 · Préstamos** y **O6 · Lista de deseos**.

| Tiempo | Parte |
|---|---|
| 0:00 – 0:40 | A. Introducción personal |
| 0:40 – 2:20 | B. Mis dos features (diapositivas) |
| 2:20 – 2:40 | B.4 DevOps individual |
| 2:40 – 5:00 | C. Demo individual |

## A. Introducción personal

- **Quién soy:** Marcos Sánchez García. Responsable de **F2 · Notas y citas** (común) y de las originales **O2 · Préstamos** y **O6 · Lista de deseos**.
- **Aprendizajes** (borrador con lo que hemos hecho; cámbialo a tu manera, la guía pide ser honesto y concreto):
  - Una línea de productos no es poner `if` por todas partes: con un *trait* (o un target de Xcode) y `#if`, el código de una característica **no está** en el producto que no la lleva; con un interruptor en Ajustes, se muestra o no en ejecución.
  - MVVM de verdad: las vistas reciben datos y closures, nunca el ViewModel, y los ViewModels se prueban con almacenamiento en memoria (Mock).
  - Plugins: con protocolos (`FeaturePlugin`, `DataPlugin`, `ViewPlugin`) y un registro, el núcleo no sabe qué características hay. Al borrar un libro, avisa al registro (patrón observador) y cada plugin borra lo suyo.
  - CI con GitHub Actions en macOS, Linux y Windows, incluida una prueba de interfaz que pulsa la app de verdad.
  - Depurar un framework multiplataforma (SwiftOpenUI en Windows): entender por qué una vista con estado se pinta mal en un sitio y bien en otro.
- **Futuro:** *(complétalo tú: a qué te quieres dedicar)*

## B. Mis dos features (diapositivas)

### 1. Definición de cada extensión

**O2 · Préstamos.** Saber a quién has prestado un libro, desde cuándo y hasta cuándo, y si te lo han devuelto.

- Prestar un libro a una persona, con días de préstamo opcionales (fecha prevista de devolución).
- Ver en el detalle a quién está prestado y si ha vencido («¡vencido!»).
- Marcarlo como devuelto: pasa al historial.
- Un libro solo puede tener un préstamo abierto. Avisa si falta el nombre o los días no son válidos.

**O6 · Lista de deseos.** Libros que quieres conseguir y que aún no tienes; cuando los consigues, pasan a la biblioteca.

- Apuntar un libro (título y autor opcional). Avisa si ya está en la lista o en la biblioteca.
- «¡Lo tengo!»: pasa a la biblioteca como pendiente y sale de la lista.
- En el detalle del libro conseguido: desde cuándo lo querías y cuándo lo conseguiste.
- «Quitar»: ya no lo quieres.

Las dos son originales: no son F1–F5 renombradas ni repiten la de otro compañero.

### 2. Árbol de características modificado

![Árbol común + O2 y O6](arbol-marcos.png)

([fuente PlantUML](arbol-marcos.puml) · [SVG](arbol-marcos.svg))

- Las dos cuelgan de la raíz como **opcionales e independientes** (sin grupo OR), como F1–F5.
- **Restricciones:** ninguna. No requieren ni excluyen otras características: funcionan en un producto con solo el Core.
- **Dónde se integran:**
  - **O2:** en el detalle de cada libro (datos por libro).
  - **O6:** en la cabecera del listado; usa el alta del Core para pasar un deseo a la biblioteca.

### 3. Arquitectura modular (plugins)

- **Sus datos no están en `Book`:** cada plugin tiene su fichero JSON, enlazado por el `id` del libro.
  - `netanbook-prestamos.json`, de O2.
  - `netanbook-deseos.json`, de O6: los deseos y de qué deseo salió cada libro.
- **Cada característica es un plugin** en su carpeta y su `#if`:
  - `LoansPlugin` y `WishlistPlugin`: `DataPlugin` + `ViewPlugin`.
  - F2 sigue el mismo patrón: `NotesPlugin`.

**Pregunta clave: ¿cómo entra tu código sin acoplar el núcleo?**

1. El núcleo (`BookListView`, `BookDetailView`, `SettingsView`) solo conoce los protocolos y `PluginRegistry`: pide «las vistas de detalle», «las de la cabecera» o «los ajustes» y las pinta sin saber de quién son.
2. Los plugins se crean y se registran en un único sitio, `NetanbookApp.init()`, cada uno dentro del `#if` de su trait:
   ```swift
   #if Prestamos
           PluginRegistry.shared.register(LoansPlugin(config: config))
   #endif
   #if ListaDeseos
           PluginRegistry.shared.register(WishlistPlugin(config: config))
   #endif
   ```
3. O6 da de alta libros con `library.addBook(título, autor)`, una closure que le pasa el listado (`LibraryContext`): no conoce el ViewModel del Core.
4. Prueba de que el núcleo no las nombra (no devuelve nada):
   ```sh
   grep -rn "LoansPlugin\|BookLoans\|WishlistPlugin\|Wishlist" Netanbook/Core Netanbook/Features/Settings
   ```

**¿Qué pasa con sus datos al borrar un libro?** `BookListViewModel.removeBook` avisa al registro (`notifyBookWillBeDeleted`) y el registro llama a `willDeleteBook` de cada plugin de datos:

- **O2:** borra el préstamo abierto y el historial de ese libro.
- **O6:** borra la marca «salió de la lista de deseos». Los deseos pendientes no se tocan, porque no son libros.

### 4. DevOps individual

En `.github/workflows/ci.yml`, las entradas de mis características (todas en verde en la rama):

| Sistema | Paso |
|---|---|
| Linux | *Compilar F2, O2 y O6 como plugins y pasar sus pruebas (traits Notas, Prestamos y ListaDeseos)*: 51 pruebas |
| macOS | Scheme **«Netanbook ListaDeseos»** (y «Netanbook Notas» y «Netanbook Prestamos») |
| Windows | *Probar la interfaz de F2, O2 y O6*: `scripts/probar-notas-prestamos-deseos.ps1` |

## C. Demo individual

**Antes de empezar:**

- Compila el producto la víspera. Así el día de la presentación no espera a compilar.
- Ten los ajustes de F2, O2 y O6 **apagados**, para enseñar cómo se encienden.
- **En Windows**, no edites el título ni el estado con el detalle abierto: por un fallo de SwiftOpenUI, las secciones del detalle dejan de verse hasta volver a abrir el libro (le pasa a todas las características, ver las [notas de parche](../notas-de-parche/Notas_de_parche_plugins_y_O6.md#swiftopenui-en-windows-qué-se-ha-encontrado)). En macOS no pasa.

**1. Con mis dos extensiones** (producto Premium; o el mío, `swift run Netanbook --traits Notas,Prestamos,ListaDeseos`):

1. **Ajustes:** encender «Mostrar préstamos» y «Mostrar lista de deseos».
2. **O2:** abrir «Lazarillo de Tormes».
   1. Sale «Prestado a Ana…». Pulsa «Marcar como devuelto» y pasa al historial.
   2. Prestárselo a «Marta» 7 días: sale la fecha de devolución.
3. **O6:** volver a Libros. Arriba está la lista de deseos.
   1. Apuntar «Dune» de Frank Herbert.
   2. Apuntar «cien anos de soledad»: avisa de que ya está en la biblioteca.
   3. «¡Lo tengo!» en «Rayuela»: aparece en Pendiente. Ábrelo y abajo dice desde cuándo lo querías.
4. **Persistencia:** cerrar y abrir la app. El préstamo, el historial, la lista y Rayuela siguen ahí.
5. **Borrado:** eliminar «Rayuela» y «Lazarillo de Tormes» (clic derecho → Eliminar libro).
   - Abrir `Documentos\netanbook-prestamos.json` y `netanbook-deseos.json`: sus datos ya no están.

**2. Sin ellas:** `swift run Netanbook` (Base), o apagar sus interruptores. La app sigue creando, editando y borrando libros. Sin el trait, el código de O2 y O6 ni siquiera está en el ejecutable.

## En el bloque grupal: F2 (detección en la demo)

| | Qué debe verse |
|---|---|
| **Premium** | En el detalle de un libro, la sección «Notas y citas»: crear (nota o cita, con página opcional), listar, editar y borrar. |
| **Base** | Sin sección de notas. |
| **Activación** | Trait `Notas` (o target «Netanbook Notas») y el interruptor «Mostrar notas y citas». |
| **Persistencia** | Las notas siguen tras reiniciar y desaparecen de `netanbook-notas.json` al borrar su libro. |
