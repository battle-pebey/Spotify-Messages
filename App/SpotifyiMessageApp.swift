import SwiftUI

/// Tiny host app. iMessage extensions have to ship inside an app, and this screen
/// just tells people how to turn the Spotify drawer on in Messages.
@main
struct SpotifyiMessageApp: App {
    var body: some Scene {
        WindowGroup {
            SetupView()
        }
    }
}

struct SetupView: View {
    private let green = Color(red: 0.12, green: 0.84, blue: 0.38)

    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.07, blue: 0.07).ignoresSafeArea()

            VStack(alignment: .leading, spacing: 20) {
                Image(systemName: "music.note.list")
                    .font(.system(size: 44))
                    .foregroundColor(green)

                Text("Spotify for Messages")
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)

                VStack(alignment: .leading, spacing: 14) {
                    step(1, "Open Messages and start or open a chat.")
                    step(2, "Tap + next to the message box, then More, then Spotify.")
                    step(3, "Browse and log in to Spotify. You only have to do this once.")
                    step(4, "Tap play to listen here, or the paper plane to send what you're viewing to the chat.")
                    step(5, "Tap the arrow to open it in the Spotify app. If you don't have it, the web player keeps going.")
                }

                Spacer()
            }
            .padding(24)
        }
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.headline)
                .foregroundColor(.black)
                .frame(width: 26, height: 26)
                .background(green)
                .clipShape(Circle())
            Text(text)
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
