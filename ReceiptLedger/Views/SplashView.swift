import SwiftUI

/// A receipt comes out of the register and its total gets highlighted. Starts on the same green as the launch screen.
struct SplashView: View {
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPrinted = false
    @State private var isMarked = false

    private let paperSize = CGSize(width: 148, height: 176)

    var body: some View {
        VStack(spacing: 36) {
            VStack(spacing: -4) {
                Capsule()
                    .fill(.black.opacity(0.35))
                    .frame(width: paperSize.width + 36, height: 10)
                paper
                    .offset(y: isPrinted ? 0 : -paperSize.height)
                    .frame(width: paperSize.width, height: paperSize.height)
                    .clipped()
            }
            Text("Fiş Defteri")
                .font(.largeTitle.weight(.heavy))
                .fontWidth(.expanded)
                .foregroundStyle(.white)
                .opacity(isPrinted ? 1 : 0)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.ledger)
        // Nobody has to wait for the animation.
        .contentShape(.rect)
        .onTapGesture(perform: onFinish)
        .accessibilityHidden(true)
        .onAppear(perform: play)
    }

    private var paper: some View {
        VStack(alignment: .leading, spacing: 13) {
            ForEach([0.9, 0.65, 0.78], id: \.self) { width in
                Capsule()
                    .fill(Theme.onMarker.opacity(0.18))
                    .frame(width: (paperSize.width - 40) * width, height: 8)
            }
            Spacer(minLength: 0)
            Text("₺")
                .font(.system(size: 40, weight: .black))
                .fontWidth(.expanded)
                .foregroundStyle(Theme.onMarker)
                .frame(maxWidth: .infinity)
                .background {
                    Theme.marker
                        .clipShape(.rect(cornerRadius: 4))
                        .rotationEffect(.degrees(-2))
                        .scaleEffect(x: isMarked ? 1 : 0, anchor: .leading)
                }
        }
        .padding(.horizontal, 20)
        .padding(.top, 26)
        .padding(.bottom, 24)
        .frame(width: paperSize.width, height: paperSize.height)
        // Always white, like the app icon.
        .background { TornPaper(edges: .bottom).fill(.white) }
    }

    /// Each step waits for the one before it, so a slow start can't cut the animation short.
    private func play() {
        guard !reduceMotion else {
            isPrinted = true
            isMarked = true
            finish(after: .seconds(0.6))
            return
        }
        withAnimation(.easeOut(duration: 0.55).delay(0.1)) {
            isPrinted = true
        } completion: {
            withAnimation(.easeInOut(duration: 0.25)) {
                isMarked = true
            } completion: {
                finish(after: .seconds(0.25))
            }
        }
    }

    private func finish(after delay: Duration) {
        Task {
            try? await Task.sleep(for: delay)
            onFinish()
        }
    }
}
