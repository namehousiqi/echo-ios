import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Text("Echo")
                .font(.largeTitle)
                .padding()
            
            Text("智能回复")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
}

#Preview {
    ContentView()
}
