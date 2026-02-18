import SwiftUI

struct SplashScreenView: View {
    @State private var animateWater = false

    var body: some View {
        ZStack {
            Image("SplashPoolWater")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .scaleEffect(animateWater ? 1.03 : 1.0)
                .animation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true), value: animateWater)

            LinearGradient(
                colors: [
                    .black.opacity(0.08),
                    .black.opacity(0.20),
                    .black.opacity(0.33)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 10) {
                Text("PoolBright")
                    .font(.system(size: 42, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: 14, x: 0, y: 8)

                Text("Crystal-clear pool care")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .tracking(0.6)
                    .foregroundStyle(.white.opacity(0.94))
            }
            .padding(.horizontal, 24)
        }
        .onAppear {
            animateWater = true
        }
    }
}

#Preview {
    SplashScreenView()
}
