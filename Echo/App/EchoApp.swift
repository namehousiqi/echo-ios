import SwiftUI

@main
struct EchoApp: App {
    @UIApplicationDelegateAdaptor(SceneDelegate.self) var sceneDelegate
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
