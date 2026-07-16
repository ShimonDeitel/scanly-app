import SwiftUI

/// The signature moment: a satisfying rubber-stamp "slam" animation that plays
/// right after a scan is captured, before the document opens. No other scanner
/// app greets a finished scan like this.
struct StampSuccessView: View {
    let pageCount: Int
    let onFinished: () -> Void

    @State private var stampScale: CGFloat = 3.2
    @State private var stampRotation: Double = -18
    @State private var stampOpacity: Double = 0
    @State private var showInkBurst = false
    @State private var showCaption = false
    @State private var burstSeeds: [InkSpeck] = (0..<14).map { _ in InkSpeck() }

    var body: some View {
        ZStack {
            Color("PaperBackground").ignoresSafeArea()

            if showInkBurst {
                InkBurstView(specks: burstSeeds)
                    .transition(.opacity)
            }

            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .stroke(Color.accentColor, lineWidth: 6)
                        .frame(width: 168, height: 168)
                    Circle()
                        .stroke(Color.accentColor, lineWidth: 2)
                        .frame(width: 150, height: 150)
                    VStack(spacing: 4) {
                        Text("SCANNED")
                            .font(.system(size: 22, weight: .heavy, design: .serif))
                            .tracking(2)
                        Text(pageCount == 1 ? "1 PAGE" : "\(pageCount) PAGES")
                            .font(.system(size: 12, weight: .bold, design: .serif))
                            .tracking(3)
                    }
                    .foregroundStyle(Color.accentColor)
                }
                .rotationEffect(.degrees(stampRotation))
                .scaleEffect(stampScale)
                .opacity(stampOpacity)

                if showCaption {
                    Text("Nice and crisp.")
                        .font(.system(.headline, design: .serif))
                        .foregroundStyle(Color("InkColor"))
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
        .onAppear(perform: animateStamp)
    }

    private func animateStamp() {
        let impact = UIImpactFeedbackGenerator(style: .heavy)
        impact.prepare()

        withAnimation(.interpolatingSpring(stiffness: 210, damping: 12).delay(0.12)) {
            stampScale = 1.0
            stampRotation = -8
            stampOpacity = 1
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            impact.impactOccurred()
            withAnimation(.easeOut(duration: 0.25)) {
                showInkBurst = true
            }
            withAnimation(.easeIn(duration: 0.3).delay(0.15)) {
                showCaption = true
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.35) {
            onFinished()
        }
    }
}

private struct InkSpeck: Identifiable {
    let id = UUID()
    let angle: Double = Double.random(in: 0..<360)
    let distance: Double = Double.random(in: 40...110)
    let size: Double = Double.random(in: 3...9)
    let delay: Double = Double.random(in: 0...0.08)
}

private struct InkBurstView: View {
    let specks: [InkSpeck]
    @State private var expanded = false

    var body: some View {
        ZStack {
            ForEach(specks) { speck in
                Circle()
                    .fill(Color.accentColor.opacity(0.55))
                    .frame(width: speck.size, height: speck.size)
                    .offset(
                        x: expanded ? CGFloat(cos(speck.angle * .pi / 180) * speck.distance) : 0,
                        y: expanded ? CGFloat(sin(speck.angle * .pi / 180) * speck.distance) : 0
                    )
                    .opacity(expanded ? 0 : 1)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                expanded = true
            }
        }
    }
}

#Preview {
    StampSuccessView(pageCount: 2, onFinished: {})
}
