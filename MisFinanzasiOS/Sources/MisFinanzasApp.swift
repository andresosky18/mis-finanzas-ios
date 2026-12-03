import SwiftUI

@main
struct MisFinanzasApp: App {
    @StateObject private var vm = FinanzasViewModel()
    @AppStorage("ios_dark_mode") private var isDarkMode: Bool = false

    var body: some Scene {
        WindowGroup {
            ZStack {
                if vm.isUnlocked {
                    MainTabView()
                        .environmentObject(vm)
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                } else {
                    LockScreenView()
                        .environmentObject(vm)
                        .transition(.opacity)
                }
            }
            .preferredColorScheme(isDarkMode ? .dark : .light)
            .onOpenURL { incomingURL in
                vm.handleIncomingURL(incomingURL)
            }
        }
    }
}

// MARK: - Pantalla de Desbloqueo Luxury Obsidian + Liquid Glass (Inspirada en Referencia #1 Apeex Wallet)
struct LockScreenView: View {
    @EnvironmentObject var vm: FinanzasViewModel
    @State private var enteredPin: String = ""
    @State private var shakeOffset: CGFloat = 0

    private let keypadRows: [[KeypadKey]] = [
        [.init(digit: "1", letters: " "), .init(digit: "2", letters: "ABC"), .init(digit: "3", letters: "DEF")],
        [.init(digit: "4", letters: "GHI"), .init(digit: "5", letters: "JKL"), .init(digit: "6", letters: "MNO")],
        [.init(digit: "7", letters: "PQRS"), .init(digit: "8", letters: "TUV"), .init(digit: "9", letters: "WXYZ")]
    ]

    struct KeypadKey: Identifiable {
        var id: String { digit }
        let digit: String
        let letters: String
    }

    var body: some View {
        ZStack {
            // Fondo Obsidian Luxury estilo Apeex Wallet (Referencia #1)
            Color(hex: "#0A0B0F")
                .ignoresSafeArea()

            // Rayos diagonales metálicos sutiles (Firma visual de Referencia #1)
            GeometryReader { geo in
                ZStack {
                    Rectangle()
                        .fill(Color.white.opacity(0.035))
                        .frame(width: geo.size.width * 1.6, height: 14)
                        .rotationEffect(.degrees(-32))
                        .offset(x: 40, y: geo.size.height * 0.72)

                    Rectangle()
                        .fill(Color.white.opacity(0.025))
                        .frame(width: geo.size.width * 1.6, height: 6)
                        .rotationEffect(.degrees(-32))
                        .offset(x: 60, y: geo.size.height * 0.77)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color(hex: "#DC2626").opacity(0.16), Color.clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 210
                            )
                        )
                        .frame(width: 380, height: 380)
                        .offset(x: 0, y: -geo.size.height * 0.25)
                }
            }
            .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer(minLength: 16)

                // Emblema AW limpio y elegante
                VStack(spacing: 12) {
                    AWLogoView(size: 74, cornerRadius: 22)
                        .shadow(color: Color(hex: "#CD1713").opacity(0.35), radius: 22, y: 10)

                    VStack(spacing: 4) {
                        Text("Mis Finanzas")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundColor(.white)

                        Text(vm.errorMessage ?? "Ingresa tu PIN o usa Face ID")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(vm.errorMessage != nil ? Color(hex: "#F87171") : Color.white.opacity(0.55))
                    }
                }

                // Indicadores de PIN minimalistas
                HStack(spacing: 18) {
                    ForEach(0..<4, id: \.self) { index in
                        let isFilled = index < enteredPin.count
                        Circle()
                            .fill(isFilled ? Color.white : Color.white.opacity(0.14))
                            .frame(width: 14, height: 14)
                            .scaleEffect(isFilled ? 1.18 : 1.0)
                            .shadow(color: isFilled ? Color.white.opacity(0.45) : .clear, radius: 6)
                            .animation(.spring(response: 0.24, dampingFraction: 0.65), value: enteredPin.count)
                    }
                }
                .offset(x: shakeOffset)
                .padding(.vertical, 6)

                // Teclado Numérico Circular Liquid Glass
                VStack(spacing: 16) {
                    ForEach(0..<keypadRows.count, id: \.self) { rowIdx in
                        HStack(spacing: 24) {
                            ForEach(keypadRows[rowIdx]) { key in
                                LiquidKeypadButton(digit: key.digit, letters: key.letters) {
                                    appendDigit(key.digit)
                                }
                            }
                        }
                    }

                    HStack(spacing: 24) {
                        Button {
                            vm.triggerHaptic(.light)
                            vm.authenticateWithBiometrics()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.08))
                                    .frame(width: 74, height: 74)
                                Circle()
                                    .strokeBorder(Color.white.opacity(0.15), lineWidth: 1)
                                    .frame(width: 74, height: 74)
                                Image(systemName: "faceid")
                                    .font(.system(size: 26, weight: .medium))
                                    .foregroundColor(.white)
                            }
                        }
                        .buttonStyle(LiquidScaleButtonStyle())

                        LiquidKeypadButton(digit: "0", letters: "+") {
                            appendDigit("0")
                        }

                        Button {
                            guard !enteredPin.isEmpty else { return }
                            vm.triggerHaptic(.light)
                            enteredPin.removeLast()
                            vm.errorMessage = nil
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.08))
                                    .frame(width: 74, height: 74)
                                Circle()
                                    .strokeBorder(Color.white.opacity(0.15), lineWidth: 1)
                                    .frame(width: 74, height: 74)
                                Image(systemName: enteredPin.isEmpty ? "lock.shield" : "delete.left")
                                    .font(.system(size: 22, weight: .medium))
                                    .foregroundColor(.white.opacity(0.85))
                            }
                        }
                        .buttonStyle(LiquidScaleButtonStyle())
                    }
                }
                .padding(.top, 4)

                Spacer(minLength: 20)
            }
            .padding(.horizontal, 28)
        }
        .onAppear {
            vm.errorMessage = nil
        }
    }

    private func appendDigit(_ digit: String) {
        guard enteredPin.count < 4 else { return }
        vm.triggerHaptic(.light)
        vm.errorMessage = nil
        enteredPin.append(digit)

        if enteredPin.count == 4 {
            let code = enteredPin
            Task {
                try? await Task.sleep(nanoseconds: 110_000_000)
                let ok = await vm.unlockWithPin(code)
                if !ok {
                    triggerShake()
                    enteredPin = ""
                }
            }
        }
    }

    private func triggerShake() {
        withAnimation(.default) { shakeOffset = 14 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.default) { shakeOffset = -14 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) { shakeOffset = 0 }
        }
    }
}

struct LiquidKeypadButton: View {
    let digit: String
    let letters: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.09))
                    .frame(width: 74, height: 74)

                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.24), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                    .frame(width: 74, height: 74)

                VStack(spacing: 0) {
                    Text(digit)
                        .font(.system(size: 28, weight: .medium, design: .rounded))
                        .foregroundColor(.white)

                    if !letters.trimmingCharacters(in: .whitespaces).isEmpty {
                        Text(letters)
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .tracking(1.4)
                            .foregroundColor(.white.opacity(0.45))
                    }
                }
            }
        }
        .buttonStyle(LiquidScaleButtonStyle())
    }
}
