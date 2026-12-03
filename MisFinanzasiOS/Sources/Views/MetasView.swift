import SwiftUI
import UIKit

struct MetasView: View {
    @EnvironmentObject var vm: FinanzasViewModel
    @AppStorage("finanzas_privacy_mode") private var privacyHidden = false
    @Environment(\.colorScheme) private var colorScheme

    @State private var showAbonoCorvanca = false
    @State private var montoCorvanca = "75000"
    @State private var selectedPeriodIndex = 2 // 0=3m, 1=6m, 2=1a, 3=2a

    // Metas / Wishlist
    @State private var showNuevaMeta = false
    @State private var nuevaMetaNombre = ""
    @State private var nuevaMetaTotal = ""
    @State private var nuevaMetaIcono = "target"
    @State private var metaParaAbonar: MetaItem? = nil
    @State private var montoAbonoMeta = "50000"

    private let periodLabels = ["3m", "6m", "1a", "2a"]
    private let periodMonths = [3, 6, 12, 24]

    private func formatAmount(_ val: Double) -> String {
        privacyHidden ? "$ •••••••" : val.copFormatted
    }

    private func projectedDateString(monthsAhead: Int) -> String {
        let cal = Calendar.current
        if let future = cal.date(byAdding: .month, value: monthsAhead, to: Date()) {
            let fmt = DateFormatter()
            fmt.locale = Locale(identifier: "es_CO")
            fmt.dateFormat = "MMM yyyy"
            return fmt.string(from: future).capitalized
        }
        return "+\(monthsAhead) meses"
    }

    var body: some View {
        let f = vm.finanzas
        let meses = periodMonths[selectedPeriodIndex]
        let aporteMensual: Double = 150_000 // $75.000 cada quincena
        let projectedBalance = f.ahorroCorvanca + (Double(meses) * aporteMensual)
        let targetDateText = projectedDateString(monthsAhead: meses)

        ZStack {
            LiquidGlassBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {

                    // 1. HERO CENTRADO ESTILO "EARN BALANCE" (Referencia #7)
                    VStack(spacing: 12) {
                        Text("Balance de ahorro")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)

                        Text(formatAmount(f.ahorroCorvanca))
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .tracking(-1.0)
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)

                        // Pill verde estilo "4.98% APY" de Referencia #7
                        HStack(spacing: 6) {
                            Image(systemName: "chart.bar.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(FintechPalette.emeraldBright)
                            Text("+$150.000 / mes")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.primary.opacity(0.85))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.primary.opacity(0.055))
                        .clipShape(Capsule())
                    }
                    .padding(.top, 10)

                    // 2. DUAL PILL ACTIONS (Exacto a "Earn more" / "Move to cash" de Referencia #7)
                    HStack(spacing: 12) {
                        PrimaryPillButton(title: "Abonar más", icon: "plus") {
                            vm.triggerHaptic(.light)
                            montoCorvanca = "75000"
                            showAbonoCorvanca = true
                        }

                        SecondaryGlassPillButton(title: "Nueva meta", icon: "target") {
                            vm.triggerHaptic(.light)
                            nuevaMetaNombre = ""
                            nuevaMetaTotal = ""
                            nuevaMetaIcono = "target"
                            showNuevaMeta = true
                        }
                    }

                    // 3. TARJETA "TU PROYECCIÓN DE AHORRO" CON 10 BARRAS VERDES ASCENDENTES (Exacto a Referencia #7!)
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Tu saldo proyectado")
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                            Text(formatAmount(projectedBalance))
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .tracking(-0.6)
                                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: projectedBalance)
                            Text(targetDateText)
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                        }

                        // 10 Barras Verdes Esmeralda Ascendentes con Gradiente (Firma visual de Referencia #7)
                        ZStack(alignment: .bottom) {
                            // Líneas guía punteadas muy suaves
                            VStack(spacing: 34) {
                                ForEach(0..<3, id: \.self) { _ in
                                    Rectangle()
                                        .fill(Color.primary.opacity(0.04))
                                        .frame(height: 1)
                                }
                            }
                            .padding(.bottom, 16)

                            HStack(alignment: .bottom, spacing: 7) {
                                ForEach(0..<10, id: \.self) { idx in
                                    let stepProgress = Double(idx + 1) / 10.0
                                    let periodScale = 0.65 + (Double(selectedPeriodIndex) * 0.11)
                                    let barRatio = min(1.0, max(0.10, (0.08 + stepProgress * 0.90) * periodScale))
                                    EarnGreenBar(ratio: barRatio, index: idx)
                                }
                            }
                            .frame(height: 148)
                        }
                        .padding(.top, 6)

                        HStack {
                            Text("Próximo mes")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(targetDateText)
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundColor(.secondary)
                        }

                        Divider()
                            .opacity(0.45)

                        // Selector de Periodo Estilo Referencia #7 ("1w | 1m | 3m | 1y")
                        HStack(spacing: 6) {
                            ForEach(Array(periodLabels.enumerated()), id: \.offset) { idx, label in
                                let active = selectedPeriodIndex == idx
                                Button {
                                    vm.triggerHaptic(.light)
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                                        selectedPeriodIndex = idx
                                    }
                                } label: {
                                    Text(label)
                                        .font(.system(size: 13, weight: active ? .bold : .medium, design: .rounded))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(
                                            active
                                                ? Color.primary.opacity(0.08)
                                                : Color.clear
                                        )
                                        .foregroundColor(active ? .primary : .secondary)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(20)
                    .liquidGlass(cornerRadius: 28, tint: FintechPalette.emeraldBright, tintOpacity: 0.06)

                    // 4. METAS PERSONALES (WISHLIST & METAS)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Mis metas (\(f.metasLista.count))")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                            Spacer()
                            Button {
                                nuevaMetaNombre = ""
                                nuevaMetaTotal = ""
                                showNuevaMeta = true
                            } label: {
                                Text("+ Crear")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundColor(FintechPalette.emeraldDeep)
                            }
                        }
                        .padding(.horizontal, 4)

                        if f.metasLista.isEmpty {
                            SoftInsightBanner(
                                icon: "target",
                                title: "Crea tu primera meta de ahorro",
                                subtitle: "Viajes, accesorios o fondo de emergencia",
                                accent: FintechPalette.emeraldDeep
                            ) {
                                nuevaMetaNombre = ""
                                nuevaMetaTotal = ""
                                showNuevaMeta = true
                            }
                        } else {
                            ForEach(f.metasLista) { meta in
                                VStack(spacing: 12) {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            Circle()
                                                .fill(FintechPalette.emeraldDeep.opacity(0.13))
                                                .frame(width: 42, height: 42)
                                            Image(systemName: SFIconMapper.symbol(for: meta.icono))
                                                .font(.system(size: 17, weight: .semibold))
                                                .foregroundColor(FintechPalette.emeraldDeep)
                                        }

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(meta.nombre)
                                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                            Text("\(formatAmount(meta.actual)) de \(formatAmount(meta.total))")
                                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                                .foregroundColor(.secondary)
                                        }

                                        Spacer()

                                        Button {
                                            montoAbonoMeta = "50000"
                                            metaParaAbonar = meta
                                        } label: {
                                            Text("+ Aportar")
                                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 6)
                                                .background(colorScheme == .dark ? Color.white : FintechPalette.jetBlack)
                                                .foregroundColor(colorScheme == .dark ? FintechPalette.jetBlack : .white)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(LiquidScaleButtonStyle())
                                    }

                                    LiquidProgressBar(
                                        progress: meta.porcentaje,
                                        colors: [Color(hex: "#4ADE80"), Color(hex: "#16A34A")],
                                        height: 6
                                    )
                                }
                                .padding(16)
                                .liquidGlass(cornerRadius: 24)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 130)
            }
            .refreshable {
                await vm.fetchAllData()
            }
        }
        .sheet(isPresented: $showAbonoCorvanca) {
            NavigationStack {
                Form {
                    Section("Aporte a Corvanca") {
                        TextField("Monto a sumar ($)", text: $montoCorvanca)
                            .keyboardType(.numberPad)
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                    }
                    Section {
                        Button("Confirmar Depósito") {
                            guard let val = Double(montoCorvanca), val > 0 else { return }
                            Task {
                                await vm.sendAction(["accion": "abonar_ahorro", "monto": val])
                                showAbonoCorvanca = false
                            }
                        }
                        .fontWeight(.bold)
                    }
                }
                .navigationTitle("Depósito Corvanca")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { showAbonoCorvanca = false }
                    }
                }
            }
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showNuevaMeta) {
            NavigationStack {
                Form {
                    Section("Nueva Meta de Ahorro") {
                        TextField("Nombre (ej. Viaje, Casco, Fondo)", text: $nuevaMetaNombre)
                        TextField("Valor objetivo ($)", text: $nuevaMetaTotal)
                            .keyboardType(.numberPad)
                        Picker("Ícono", selection: $nuevaMetaIcono) {
                            Label("Meta", systemImage: "target").tag("target")
                            Label("Viaje", systemImage: "airplane").tag("plane")
                            Label("Moto / Casco", systemImage: "shield.fill").tag("shield")
                            Label("Tecnología", systemImage: "iphone").tag("phone")
                        }
                    }
                    Section {
                        Button("Crear Meta") {
                            guard !nuevaMetaNombre.isEmpty, let tot = Double(nuevaMetaTotal), tot > 0 else { return }
                            Task {
                                await vm.sendAction([
                                    "accion": "agregar_meta",
                                    "nombre_meta": nuevaMetaNombre,
                                    "total_meta": tot,
                                    "icono_meta": nuevaMetaIcono
                                ])
                                showNuevaMeta = false
                            }
                        }
                        .fontWeight(.bold)
                    }
                }
                .navigationTitle("Nueva Meta")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { showNuevaMeta = false }
                    }
                }
            }
            .presentationDetents([.medium])
        }
        .sheet(item: $metaParaAbonar) { m in
            NavigationStack {
                Form {
                    Section("Aportar a \(m.nombre)") {
                        LabeledContent("Actual", value: m.actual.copFormatted)
                        LabeledContent("Objetivo", value: m.total.copFormatted)
                        TextField("Monto a aportar ($)", text: $montoAbonoMeta)
                            .keyboardType(.numberPad)
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                    }
                    Section {
                        Button("Confirmar Aporte") {
                            guard let val = Double(montoAbonoMeta), val > 0 else { return }
                            Task {
                                await vm.sendAction([
                                    "accion": "abonar_meta",
                                    "meta": m.nombre,
                                    "monto": val
                                ])
                                metaParaAbonar = nil
                            }
                        }
                        .fontWeight(.bold)

                        Button("Eliminar Meta", role: .destructive) {
                            Task {
                                await vm.sendAction([
                                    "accion": "eliminar_meta",
                                    "meta_eliminar": m.nombre
                                ])
                                metaParaAbonar = nil
                            }
                        }
                    }
                }
                .navigationTitle("Aportar a Meta")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cerrar") { metaParaAbonar = nil }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}

// MARK: - Barra Verde Esmeralda Estilo Referencia #7 ("Earn Balance")
struct EarnGreenBar: View {
    let ratio: Double
    let index: Int

    var body: some View {
        let intensity = 0.52 + (Double(index) / 9.0) * 0.48
        GeometryReader { geo in
            VStack {
                Spacer(minLength: 0)
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: "#22C55E").opacity(intensity),
                                Color(hex: "#4ADE80").opacity(max(0.45, intensity * 0.85))
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: max(12, geo.size.height * ratio))
                    .animation(.spring(response: 0.48, dampingFraction: 0.78).delay(Double(index) * 0.02), value: ratio)
            }
        }
        .frame(maxWidth: .infinity)
    }
}
