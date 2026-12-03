import SwiftUI
import UIKit

// MARK: - Sistema de Diseño Premium "Liquid Glass Titanium" (iOS 26 / iOS 27)
// Cero morado · Paleta Apple Titanium, Obsidiana, Esmeralda y Carmesí AW

enum FintechPalette {
    static let canvasLight = Color(hex: "#F6F7F9")
    static let canvasDark = Color(hex: "#08090C")
    static let jetBlack = Color(hex: "#111318")
    static let titaniumSlate = Color(hex: "#475569")
    static let brandAccent = Color(hex: "#10B981")       // Esmeralda Apple
    static let cobaltAccent = Color(hex: "#0EA5E9")      // Cobalto limpio
    static let crimsonBrand = Color(hex: "#DC2626")      // Rojo insignia AW
    static let emeraldBright = Color(hex: "#22C55E")
    static let emeraldDeep = Color(hex: "#10B981")
    static let coralDanger = Color(hex: "#EF4444")
    static let warmAmber = Color(hex: "#F59E0B")
}

struct LiquidGlassBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            // Base porcelana Apple limpia (sin ningún tinte morado)
            (colorScheme == .dark ? FintechPalette.canvasDark : FintechPalette.canvasLight)
                .ignoresSafeArea()

            // Reflejos ambientales sutiles en Perla Titanio + Esmeralda suave + Brillo cálido AW
            GeometryReader { geo in
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(hex: "#CBD5E1").opacity(colorScheme == .dark ? 0.14 : 0.32),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 10,
                                endRadius: geo.size.width * 0.65
                            )
                        )
                        .frame(width: geo.size.width * 1.15, height: geo.size.width * 1.15)
                        .offset(x: -geo.size.width * 0.28, y: -geo.size.height * 0.20)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(hex: "#10B981").opacity(colorScheme == .dark ? 0.14 : 0.08),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 10,
                                endRadius: geo.size.width * 0.55
                            )
                        )
                        .frame(width: geo.size.width * 0.95, height: geo.size.width * 0.95)
                        .offset(x: geo.size.width * 0.38, y: geo.size.height * 0.14)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(hex: "#0EA5E9").opacity(colorScheme == .dark ? 0.10 : 0.06),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 10,
                                endRadius: geo.size.width * 0.55
                            )
                        )
                        .frame(width: geo.size.width * 0.85, height: geo.size.width * 0.85)
                        .offset(x: -geo.size.width * 0.18, y: geo.size.height * 0.56)
                }
                .blur(radius: 50)
            }
            .ignoresSafeArea()
        }
    }
}

// MARK: - Tarjeta Liquid Glass Minimalista (Borde Especular Fino + Elevación Suave)
struct LiquidGlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 26
    var tint: Color = .clear
    var tintOpacity: Double = 0.08
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            colorScheme == .dark
                                ? Color(hex: "#14161D").opacity(0.86)
                                : Color.white.opacity(0.90)
                        )

                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .opacity(colorScheme == .dark ? 0.52 : 0.42)

                    if tint != .clear {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        tint.opacity(colorScheme == .dark ? tintOpacity : tintOpacity * 0.7),
                                        tint.opacity(0.01)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }

                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(colorScheme == .dark ? 0.07 : 0.78),
                                    Color.white.opacity(0.0)
                                ],
                                startPoint: .topLeading,
                                endPoint: .center
                            )
                        )
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(colorScheme == .dark ? 0.22 : 0.96),
                                Color.white.opacity(colorScheme == .dark ? 0.06 : 0.38),
                                tint == .clear
                                    ? Color.black.opacity(colorScheme == .dark ? 0.0 : 0.045)
                                    : tint.opacity(0.24)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.0
                    )
            )
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.36 : 0.045),
                radius: 18,
                x: 0,
                y: 8
            )
    }
}

extension View {
    func liquidGlass(
        cornerRadius: CGFloat = 26,
        tint: Color = .clear,
        tintOpacity: Double = 0.09
    ) -> some View {
        modifier(LiquidGlassCardModifier(cornerRadius: cornerRadius, tint: tint, tintOpacity: tintOpacity))
    }
}

// MARK: - Ícono Apple SF Symbols Jerárquico (Estilo iOS 26 / iOS 27)
struct AppleIconBadge: View {
    let symbol: String
    var color: Color = FintechPalette.jetBlack
    var size: CGFloat = 42
    var iconSize: CGFloat = 17
    var shapeCorner: CGFloat = 14
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: shapeCorner, style: .continuous)
                .fill(
                    colorScheme == .dark
                        ? color.opacity(0.18)
                        : color.opacity(0.10)
                )
                .frame(width: size, height: size)
                .overlay(
                    RoundedRectangle(cornerRadius: shapeCorner, style: .continuous)
                        .strokeBorder(color.opacity(colorScheme == .dark ? 0.25 : 0.14), lineWidth: 0.8)
                )

            Image(systemName: symbol)
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(colorScheme == .dark && color == FintechPalette.jetBlack ? Color.white : color)
        }
    }
}

// MARK: - Botones Cápsula Signature (Negro Obsidiana + Cristal Blanco)
struct PrimaryPillButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let icon = icon {
                    Image(systemName: icon)
                        .symbolRenderingMode(.hierarchical)
                        .font(.system(size: 13, weight: .bold))
                }
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .padding(.horizontal, 14)
            .background(colorScheme == .dark ? Color.white : FintechPalette.jetBlack)
            .foregroundColor(colorScheme == .dark ? FintechPalette.jetBlack : .white)
            .clipShape(Capsule())
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.15 : 0.12), radius: 10, y: 5)
        }
        .buttonStyle(LiquidScaleButtonStyle())
    }
}

struct SecondaryGlassPillButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let icon = icon {
                    Image(systemName: icon)
                        .symbolRenderingMode(.hierarchical)
                        .font(.system(size: 13, weight: .bold))
                }
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .padding(.horizontal, 14)
            .background(
                ZStack {
                    Capsule()
                        .fill(colorScheme == .dark ? Color(hex: "#1B1E28") : Color.white.opacity(0.94))
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .opacity(0.45)
                }
            )
            .overlay(
                Capsule()
                    .strokeBorder(
                        colorScheme == .dark ? Color.white.opacity(0.14) : Color.black.opacity(0.065),
                        lineWidth: 1
                    )
            )
            .foregroundColor(.primary)
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.25 : 0.04), radius: 10, y: 4)
        }
        .buttonStyle(LiquidScaleButtonStyle())
    }
}

// MARK: - Segmented Toggle Moderno (Cápsula Negro Obsidiana)
struct ModernSegmentedToggle: View {
    let options: [String]
    @Binding var selection: Int
    @Namespace private var pillNamespace
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(options.enumerated()), id: \.offset) { idx, label in
                let isSelected = selection == idx
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                        selection = idx
                    }
                } label: {
                    Text(label)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(colorScheme == .dark ? Color.white : FintechPalette.jetBlack)
                                    .matchedGeometryEffect(id: "segPill", in: pillNamespace)
                                    .shadow(color: Color.black.opacity(0.12), radius: 6, y: 3)
                            }
                        }
                        .foregroundColor(
                            isSelected
                                ? (colorScheme == .dark ? FintechPalette.jetBlack : .white)
                                : .secondary
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            Capsule()
                .fill(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.055))
        )
    }
}

// MARK: - Banner de Insight Suave (Sin Morado · Titanio / Esmeralda / Cobalto)
struct SoftInsightBanner: View {
    let icon: String
    let title: String
    let subtitle: String
    var accent: Color = FintechPalette.emeraldDeep
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(colorScheme == .dark ? accent.opacity(0.20) : Color.white)
                        .frame(width: 42, height: 42)
                        .shadow(color: accent.opacity(0.12), radius: 6, y: 2)
                    Image(systemName: icon)
                        .symbolRenderingMode(.hierarchical)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(accent)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary.opacity(0.7))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        colorScheme == .dark
                            ? accent.opacity(0.14)
                            : accent.opacity(0.085)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(accent.opacity(colorScheme == .dark ? 0.24 : 0.14), lineWidth: 1)
            )
        }
        .buttonStyle(LiquidScaleButtonStyle())
    }
}

// MARK: - Física Elástica de Botones
struct LiquidScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

// MARK: - Barra de Progreso Ultrafina Moderna (Titanio / Esmeralda)
struct LiquidProgressBar: View {
    let progress: Double
    var colors: [Color] = [Color(hex: "#111318"), Color(hex: "#475569")]
    var height: CGFloat = 7

    var body: some View {
        GeometryReader { geo in
            let clamped = min(1.0, max(0.0, progress))
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.08))

                if clamped > 0 {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: colors,
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(height, geo.size.width * clamped))
                        .animation(.spring(response: 0.55, dampingFraction: 0.8), value: clamped)
                }
            }
        }
        .frame(height: height)
    }
}

// MARK: - Anillo Circular Liquid Glass
struct LiquidCircularRing: View {
    let progress: Double
    var color: Color = FintechPalette.emeraldDeep
    var size: CGFloat = 52
    var lineWidth: CGFloat = 6

    var body: some View {
        let clamped = min(1.0, max(0.0, progress))
        ZStack {
            Circle()
                .stroke(color.opacity(0.14), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: clamped)
                .stroke(
                    AngularGradient(
                        colors: [color.opacity(0.75), color, color.opacity(0.95)],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: clamped)

            Text("\(Int(round(clamped * 100)))%")
                .font(.system(size: size * 0.24, weight: .heavy, design: .rounded))
                .foregroundColor(.primary)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Saludo Dinámico por Hora del Día
enum DynamicGreeting {
    static var text: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Buenos días, Andrés"
        case 12..<19: return "Buenas tardes, Andrés"
        default: return "Buenas noches, Andrés"
        }
    }
}

// MARK: - Logo Oficial AW Premium (Lee el nuevo AppIcon HD del Bundle)
struct AWLogoView: View {
    var size: CGFloat = 78
    var cornerRadius: CGFloat = 24

    private var logoUIImage: UIImage? {
        if let path = Bundle.main.path(forResource: "AppIcon", ofType: "png"),
           let img = UIImage(contentsOfFile: path) {
            return img
        }
        if let path = Bundle.main.path(forResource: "AppIcon60x60@3x", ofType: "png"),
           let img = UIImage(contentsOfFile: path) {
            return img
        }
        return nil
    }

    var body: some View {
        ZStack {
            if let uiImage = logoUIImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.55), Color.white.opacity(0.12)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: max(0.9, size * 0.016)
                            )
                    )
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(FintechPalette.jetBlack)
                    .frame(width: size, height: size)
                    .overlay(
                        Text("AW")
                            .font(.system(size: size * 0.40, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                    )
            }
        }
    }
}

struct AWDesignBannerView: View {
    var height: CGFloat = 22

    var body: some View {
        HStack(spacing: 6) {
            AWLogoView(size: height, cornerRadius: height * 0.28)
            Text("AW Finance")
                .font(.system(size: height * 0.65, weight: .heavy, design: .rounded))
        }
    }
}
