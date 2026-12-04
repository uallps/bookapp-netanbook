import SwiftUI
import Observation

/// Punto de entrada de Netanbook.
///
/// En macOS usa el SwiftUI de Apple (proyecto de Xcode). En Linux y Windows,
/// `import SwiftUI` trae SwiftOpenUI a través del módulo `Compat/SwiftUI`.
@main
struct NetanbookApp: App {
    /// Una sola configuración para toda la app: la comparten Libros y Ajustes.
    @State private var config: AppConfig
#if !os(iOS)
    /// Sección elegida en la barra lateral.
    @State private var navigation = AppNavigation()
#endif

    /// Los plugins se crean y se registran una sola vez, al arrancar la app.
    /// Es el único sitio del código que nombra cada plugin. Cada producto
    /// registra los plugins de sus características (su trait, con `#if`): el
    /// producto base no registra ninguno. El orden es el de sus vistas.
    init() {
        let config = AppConfig()
#if Progreso
        // F1. Se guarda en una constante porque O1 lo necesita.
        let progress = ProgressPlugin(config: config)
        PluginRegistry.shared.register(progress)
#if SesionesLectura
        // O1 requires F1: recibe el plugin de F1.
        let sessions = ReadingSessionsPlugin(config: config, progress: progress)
        PluginRegistry.shared.register(sessions)
#endif
#endif
#if Recordatorio
#if Racha
        // O5 con su Racha, que requires O1: recibe el plugin de O1.
        PluginRegistry.shared.register(ReadingReminderPlugin(config: config, sessions: sessions))
#else
        // O5 sola: funciona sin O1 ni F1.
        PluginRegistry.shared.register(ReadingReminderPlugin(config: config))
#endif
#endif
#if AltaISBN
        PluginRegistry.shared.register(ISBNAddPlugin(config: config))
#endif
#if Estadisticas
        PluginRegistry.shared.register(StatisticsPlugin(config: config))
#endif
#if Categorias
        PluginRegistry.shared.register(CategoriesPlugin(config: config))
#endif
#if Notas
        PluginRegistry.shared.register(NotesPlugin(config: config))
#endif
#if Prestamos
        PluginRegistry.shared.register(LoansPlugin(config: config))
#endif
#if ListaDeseos
        PluginRegistry.shared.register(WishlistPlugin(config: config))
#endif
#if ImportarExportar
        PluginRegistry.shared.register(ImportExportPlugin(config: config))
#endif
        _config = State(wrappedValue: config)
    }

    var body: some Scene {
        WindowGroup(Product.name) {
#if os(iOS)
            TabView {
                BookListView()
                    .tabItem { Label("Libros", systemImage: "books.vertical") }
                SettingsView()
                    .tabItem { Label("Ajustes", systemImage: "gearshape") }
            }
            .environment(config)
#else
            NavigationSplitView {
                SidebarView(navigation: navigation)
            } detail: {
#if os(Windows)
                // En Windows (SwiftOpenUI), las vistas con estado como SectionView
                // se montan después del resto, así que la vista dividida no sabe
                // que el detalle debe ocupar todo el sitio. Color.clear se dibuja
                // en el momento y se lo indica. Va detrás de SectionView porque en
                // Win32 el primer hijo de un ZStack queda encima y recibe los clics.
                // Solo en Windows: en Linux (GTK) el Color quedaría encima de la lista.
                ZStack {
                    SectionView(navigation: navigation)
                    Color.clear
                }
#else
                SectionView(navigation: navigation)
#endif
            }
            .environment(config)
#endif
        }
    }
}

#if !os(iOS)
/// Sección elegida en la barra lateral: Libros o Ajustes.
///
/// Es un objeto observable, y no un `@State` de la app, para que al cambiar de
/// sección solo se vuelvan a dibujar la barra lateral y el detalle, no la
/// ventana entera. En Windows, cuando se redibuja la ventana entera, SwiftOpenUI
/// deja el contenido de la sección nueva encogido a su tamaño mínimo.
@Observable
final class AppNavigation {
    var selection: String? = "libros"
}

/// Barra lateral con las secciones de la app.
private struct SidebarView: View {
    let navigation: AppNavigation

    var body: some View {
        @Bindable var navigation = navigation
        List(selection: $navigation.selection) {
            NavigationLink(value: "libros") {
                Label("Libros", systemImage: "books.vertical")
            }
            NavigationLink(value: "ajustes") {
                Label("Ajustes", systemImage: "gearshape")
            }
        }
    }
}

/// Contenido de la sección elegida en la barra lateral.
private struct SectionView: View {
    let navigation: AppNavigation

    var body: some View {
        switch navigation.selection {
        case "libros":
            BookListView()
        case "ajustes":
            SettingsView()
        default:
            Text("Elige una opción")
        }
    }
}
#endif