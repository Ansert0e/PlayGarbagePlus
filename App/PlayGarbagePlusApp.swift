import SwiftUI

@main
struct PlayGarbagePlusApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("PlayGarbage plus").font(.largeTitle.bold())
            Text("Base del proyecto: motor de audio y pantallas pendientes (ver IMPLEMENTATION_STATUS.md)")
                .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.secondary).padding()
        }.preferredColorScheme(.dark)
    }
}
