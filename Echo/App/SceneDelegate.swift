import UIKit
import SwiftUI

class SceneDelegate: UIResponder, UIWindowSceneDelegate, UIApplicationDelegate {
    var window: UIWindow?
    static var shared: SceneDelegate?
    
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        config.delegateClass = SceneDelegate.self
        return config
    }
    
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard let url = URLContexts.first?.url else { return }
        
        if url.scheme == "echo" {
            handleEchoURL(url)
        }
    }
    
    private func handleEchoURL(_ url: URL) {
        NotificationCenter.default.post(name: .openURL, object: url)
    }
}

extension Notification.Name {
    static let openURL = Notification.Name("openURL")
}
