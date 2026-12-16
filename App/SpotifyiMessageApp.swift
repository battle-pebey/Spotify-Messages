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
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 140)
                    .frame(maxWidth: .infinity)

                Text("G & J's Web & Games")
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)

                VStack(alignment: .leading, spacing: 14) {
                    step(1, "Open Messages and start or open a chat.")
                    step(2, "Tap + next to the message box, then More, then G & J's Web & Games.")
                    step(3, "Browse the web right in the chat. Type a website or a search at the top.")
                    step(4, "Tap the music note for Spotify, or the game controller to start a game with your friend.")
                    step(5, "Tap the share button to put the page you're on into the chat.")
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
