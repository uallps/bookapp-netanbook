#if Recordatorio
import SwiftUI

/// Ajustes de O5: el interruptor y la hora del aviso.
///
/// La hora se escribe como «21:30» o «21». No tiene `@State`: lo que se escribe
/// y el mensaje viven en el ViewModel y llegan como `Binding` y texto. En
/// Windows, SwiftOpenUI monta tarde las vistas con estado y, dentro de Ajustes,
/// las deja sin tamaño. La línea del mensaje está siempre (vacía si no hay nada
/// que decir), para que la pantalla no cambie de alto.
struct ReadingReminderSettingsView: View {
    let isOn: Binding<Bool>
    let timeText: String
    /// Lo que se está escribiendo en el campo de la hora.
    let draft: Binding<String>
    /// Resultado del último «Guardar hora»; `nil` si aún no se ha guardado.
    let message: String?
    let save: () -> Void

    var body: some View {
#if os(macOS)
        // En macOS, el Form de Ajustes pone los interruptores en una columna
        // centrada, pero una vista de varias filas como esta se pega a la
        // izquierda. Dentro de un LabeledContent sin etiqueta va a la misma
        // columna que los interruptores de los demás plugins, y con un ancho
        // máximo el campo de la hora no ocupa toda la ventana. Solo en macOS:
        // SwiftOpenUI (Windows y Linux) sigue usando la vista tal cual.
        LabeledContent {
            content
                .frame(maxWidth: 320, alignment: .leading)
        } label: {
            EmptyView()
        }
#else
        content
#endif
    }

    private var content: some View {
        VStack(alignment: .leading) {
            Toggle("Mostrar recordatorio de lectura", isOn: isOn)
            HStack {
                TextField("Hora del aviso (ahora \(timeText))", text: draft)
                Button("Guardar hora", action: save)
            }
            Text(message ?? " ")
                .bookCaption()
        }
    }
}
#endif
