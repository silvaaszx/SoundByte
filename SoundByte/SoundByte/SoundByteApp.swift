import SwiftUI

@main
@MainActor
struct SoundByteApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1050, height: 650)
        #if os(macOS)
        .windowToolbarStyle(.unified(showsTitle: false))
        #endif
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Abrir Áudio...") {
                    NotificationCenter.default.post(name: .openAudioFile, object: nil)
                }
                .keyboardShortcut("o", modifiers: .command)
                
                Button("Resetar") {
                    NotificationCenter.default.post(name: .resetApp, object: nil)
                }
                .keyboardShortcut("r", modifiers: .command)
            }
            
            CommandGroup(after: .newItem) {
                Button("Exportar Áudio...") {
                    NotificationCenter.default.post(name: .exportAudioFile, object: nil)
                }
                .keyboardShortcut("e", modifiers: .command)
            }
        }
    }
}

extension Notification.Name {
    static let openAudioFile = Notification.Name("openAudioFile")
    static let exportAudioFile = Notification.Name("exportAudioFile")
    static let resetApp = Notification.Name("resetApp")
}
