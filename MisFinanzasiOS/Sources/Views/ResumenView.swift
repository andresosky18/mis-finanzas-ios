import SwiftUI
import UIKit

struct ResumenView: View {
    @EnvironmentObject var vm: FinanzasViewModel
    @Binding var selectedTab: Int
    @AppStorage("finanzas_privacy_mode") private var privacyHidden = false
    @Environment(\.colorScheme) private var colorScheme

    @State private var selectedQuincena = 0 // 0 = Q1 (Día 10), 1 = Q2 (Día 30)
    @State private var showEditNomina = false
    @State private var showAllHistorial = false
    @State private var nuevoSueldo = ""
    @State private var nuevoBono = ""

    private func formatAmount(_ val: Double) -> String {
        privacyHidden ? "$ •••••••" : val.copFormatted
    }

    var body: some View {
        let f = vm.finanzas
        let totalInicialDeudas = f.deudasLista.reduce(0.0) { $0 + $1.total }
        let totalPagadoDeudas = max(0, totalInicialDeudas - f.totalDeudaPendiente)
        let pctDeudaPagada = totalInicialDeudas > 0 ? (totalPagadoDeudas / totalInicialDeudas) * 100 : 0

        let netoActual = selectedQuincena == 0 ? f.netoQ1 : f.netoQ2
        let libreActual = selectedQuincena == 0 ? f.flujoQ1 : f.flujoQ2
        let ratioGastoNeto = netoActual > 0 ? min(1.0, f.totalGastosQuincena / netoActual) : 0
        let ultimoPagoTarjeta = f.gastosTarjeta.first

        ZStack {
            LiquidGlassBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {

                    // 1. HERO BALANCE CENTRAL (Inspirado en tu referencia favorita con fondo blanco limpio + ojo + 3 tiles)
                    VStack(spacing: 14) {
                        HStack {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(FintechPalette.emeraldBright)
                                    .frame(width: 7, height: 7)
                                Text("COP · En vivo")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.primary.opacity(0.045))
                            .clipShape(Capsule())

                            Spacer()

                            Button {
                                vm.triggerHaptic(.light)
                                nuevoSueldo = String(Int(f.sueldoBase))
                                nuevoBono = String(Int(f.bonoQ1))
                                showEditNomina = true
                            } label: {
                                HStack(spacing: 5) {
                                    Text("Nómina")
                                    Image(systemName: "slider.horizontal.3")
                                }
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.primary.opacity(0.045))
                                .clipShape(Capsule())
                            }
                        }

                        VStack(spacing: 6) {
                            Text("Ingresos totales del mes")
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)

                            HStack(spacing: 10) {
                                Text(formatAmount(f.totalIngresosMensual))
                                    .font(.system(size: 38, weight: .bold, design: .rounded))
                                    .tracking(-0.8)
                                    .minimumScaleFactor(0.7)
                                    .lineLimit(1)

                                Button {
                                    vm.triggerHaptic(.light)
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        privacyHidden.toggle()
                                    }
                                } label: {
                                    Image(systemName: privacyHidden ? "eye.slash" : "eye")
                                        .symbolRenderingMode(.hierarchical)
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(.secondary)
                                }
                            }

                            HStack(spacing: 6) {
                                Image(systemName: "chart.bar.xaxis.ascending")
                                    .symbolRenderingMode(.hierarchical)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(FintechPalette.emeraldBright)
                                Text("\(String(format: "%.1f%%", pctDeudaPagada)) deudas pagadas")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(.primary.opacity(0.85))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.primary.opacity(0.055))
                            .clipShape(Capsule())
                        }
                        .padding(.vertical, 4)

                        // 3 Quick Actions Minimalistas (Tarjetas / Leer QR / Ahorrar)
                        HStack(spacing: 10) {
                            QuickActionTile(
                                title: "Tarjetas",
                                icon: "creditcard.and.123",
                                tint: FintechPalette.jetBlack
                            ) {
                                selectedTab = 2
                            }

                            QuickActionTile(
                                title: "Leer QR",
                                icon: "qrcode.viewfinder",
                                tint: FintechPalette.crimsonBrand
                            ) {
                                selectedTab = 2
                                vm.shouldOpenQuickScannerSheet = true
                            }

                            QuickActionTile(
                                title: "Ahorrar",
                                icon: "arrow.down.circle.fill",
                                tint: FintechPalette.emeraldDeep
                            ) {
                                selectedTab = 4
                            }
                        }
                    }
                    .padding(20)
                    .liquidGlass(cornerRadius: 28)

                    // 2. TARJETA DESTACADA OSCURA TITANIO (Inspirada en el banner de tu referencia: último pago + qué tarjeta usaste)
                    Button {
                        selectedTab = 2
                    } label: {
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 6) {
                                    Image(systemName: "applewatch.side.right")
                                        .symbolRenderingMode(.hierarchical)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(FintechPalette.emeraldBright)
                                    Text("MIS TARJETAS · \(vm.misTarjetas.count) ACTIVAS")
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                        .tracking(1.0)
                                        .foregroundColor(.white.opacity(0.72))
                                }

                                if let ultimo = ultimoPagoTarjeta {
                                    Text("Último: \(ultimo.tarjeta)")
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)
                                        .lineLimit(1)
                                    Text("\(ultimo.comercio) · \(formatAmount(ultimo.monto))")
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundColor(.white.opacity(0.75))
                                } else {
                                    Text("Gasto con tarjetas: \(formatAmount(f.totalGastadoTarjetas))")
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)
                                    Text("Toca para ver tus tarjetas y escanear pagos")
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundColor(.white.opacity(0.72))
                                }
                            }

                            Spacer()

                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.12))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                        .padding(18)
                        .background(
                            LinearGradient(
                                colors: [Color(hex: "#1B1E27"), Color(hex: "#0D0F14")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .shadow(color: Color.black.opacity(0.18), radius: 14, y: 7)
                    }
                    .buttonStyle(LiquidScaleButtonStyle())

                    // 3. FLUJO QUINCENAL CON TOGGLE NEGRO MODERNO (Sin morado)
                    VStack(alignment: .leading, spacing: 14) {
                        ModernSegmentedToggle(
                            options: ["Quincena 1 (Día 10)", "Quincena 2 (Día 30)"],
                            selection: $selectedQuincena
                        )

                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .firstTextBaseline) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(selectedQuincena == 0 ? "Ingreso neto Q1" : "Ingreso neto Q2")
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundColor(.secondary)
                                    Text(formatAmount(netoActual))
                                        .font(.system(size: 28, weight: .bold, design: .rounded))
                                        .tracking(-0.5)
                                }

                                Spacer()

                                Text("\(libreActual >= 0 ? "+" : "-")\(formatAmount(abs(libreActual)))")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(
                                        (libreActual >= 0 ? FintechPalette.emeraldDeep : FintechPalette.coralDanger)
                                            .opacity(0.13)
                                    )
                                    .foregroundColor(libreActual >= 0 ? FintechPalette.emeraldDeep : FintechPalette.coralDanger)
                                    .clipShape(Capsule())
                            }

                            LiquidProgressBar(
                                progress: ratioGastoNeto,
                                colors: libreActual >= 0
                                    ? [FintechPalette.jetBlack, FintechPalette.emeraldDeep]
                                    : [Color(hex: "#F97316"), Color(hex: "#EF4444")],
                                height: 7
                            )

                            HStack {
                                Text("Gastos fijos: \(formatAmount(f.totalGastosQuincena))")
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(libreActual >= 0 ? "Saldo libre" : "Déficit quincenal")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(libreActual >= 0 ? .primary : FintechPalette.coralDanger)
                            }
                        }
                        .padding(.top, 4)
                    }
                    .padding(18)
                    .liquidGlass(cornerRadius: 28)

                    // 4. BANNERS DE CORVANCA Y DEUDAS (Esmeralda y Cobalto · Cero morado)
                    VStack(spacing: 10) {
                        SoftInsightBanner(
                            icon: "building.columns.circle.fill",
                            title: "Ahorro Corvanca · \(formatAmount(f.ahorroCorvanca))",
                            subtitle: "+$150.000 mensuales · Ver proyección de crecimiento",
                            accent: FintechPalette.emeraldDeep
                        ) {
                            selectedTab = 4
                        }

                        SoftInsightBanner(
                            icon: "checkmark.shield.fill",
                            title: "Deuda pendiente · \(formatAmount(f.totalDeudaPendiente))",
                            subtitle: "\(f.deudasLista.count) créditos activos · \(String(format: "%.1f%%", pctDeudaPagada)) pagado",
                            accent: FintechPalette.cobaltAccent
                        ) {
                            selectedTab = 3
                        }
                    }

                    // 5. ACTIVIDAD RECIENTE UNIFICADA
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Actividad reciente")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                            Spacer()
                            Button {
                                vm.triggerHaptic(.light)
                                showAllHistorial = true
                            } label: {
                                Text("Ver todo")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundColor(FintechPalette.emeraldDeep)
                            }
                        }
                        .padding(.horizontal, 4)

                        VStack(spacing: 0) {
                            ForEach(Array(f.historial.prefix(4).enumerated()), id: \.offset) { idx, item in
                                HStack(spacing: 14) {
                                    AppleIconBadge(
                                        symbol: item.tipo == "ahorro" ? "arrow.down.left.circle.fill" : (item.tipo == "tarjeta" ? "creditcard.fill" : "checkmark.circle.fill"),
                                        color: item.tipo == "ahorro" ? FintechPalette.emeraldDeep : (item.tipo == "tarjeta" ? FintechPalette.cobaltAccent : FintechPalette.jetBlack),
                                        size: 42,
                                        iconSize: 17,
                                        shapeCorner: 14
                                    )

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.concepto)
                                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                                            .lineLimit(1)
                                        Text(item.fecha)
                                            .font(.system(size: 12, weight: .regular, design: .rounded))
                                            .foregroundColor(.secondary)
                                    }

                                    Spacer()

                                    VStack(alignment: .trailing, spacing: 3) {
                                        Text("\(item.tipo == "ahorro" ? "+" : "-")\(formatAmount(item.monto))")
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundColor(item.tipo == "ahorro" ? FintechPalette.emeraldDeep : .primary)
                                        Text(item.tipo == "ahorro" ? "Ahorro" : (item.tipo == "tarjeta" ? "Tarjeta" : "Abono"))
                                            .font(.system(size: 11, weight: .medium, design: .rounded))
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)

                                if idx < min(3, f.historial.count - 1) {
                                    Divider()
                                        .padding(.leading, 72)
                                        .opacity(0.45)
                                }
                            }
                        }
                        .liquidGlass(cornerRadius: 24)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 130)
            }
            .refreshable {
                await vm.fetchAllData()
            }
        }
        .sheet(isPresented: $showEditNomina) {
            NavigationStack {
                Form {
                    Section("Configurar Ingresos de Nómina") {
                        LabeledContent("Sueldo Base ($)") {
                            TextField("2500000", text: $nuevoSueldo)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                        LabeledContent("Bono Q1 ($)") {
                            TextField("160000", text: $nuevoBono)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    Section {
                        Button("Guardar Cambios") {
                            Task {
                                await vm.sendAction([
                                    "accion": "editar_sueldo",
                                    "nuevo_sueldo": Double(nuevoSueldo) ?? f.sueldoBase,
                                    "nuevo_bono": Double(nuevoBono) ?? f.bonoQ1
                                ])
                                showEditNomina = false
                            }
                        }
                        .fontWeight(.bold)
                    }
                }
                .navigationTitle("Configurar Nómina")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cerrar") { showEditNomina = false }
                    }
                }
            }
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showAllHistorial) {
            NavigationStack {
                List {
                    ForEach(Array(f.historial.enumerated()), id: \.offset) { idx, item in
                        HStack(spacing: 12) {
                            Image(systemName: item.tipo == "ahorro" ? "building.columns.circle.fill" : "checkmark.circle.fill")
                                .symbolRenderingMode(.hierarchical)
                                .font(.system(size: 22))
                                .foregroundStyle(item.tipo == "ahorro" ? FintechPalette.emeraldDeep : FintechPalette.cobaltAccent)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.concepto)
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                Text(item.fecha)
                                    .font(.system(size: 11, design: .rounded))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Text(item.monto.copFormatted)
                                .font(.system(size: 14, weight: .heavy, design: .rounded))
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                Task {
                                    await vm.sendAction(["accion": "reversar_historial", "index": idx])
                                }
                            } label: {
                                Label("Revertir", systemImage: "arrow.uturn.backward")
                            }
                        }
                    }
                }
                .navigationTitle("Actividad (\(f.historial.count))")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cerrar") { showAllHistorial = false }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }
}

struct QuickActionTile: View {
    let title: String
    let icon: String
    var tint: Color = .primary
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon)
                    .symbolRenderingMode(.hierarchical)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(colorScheme == .dark && tint == FintechPalette.jetBlack ? Color.white : tint)
                Text(title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(colorScheme == .dark ? Color.white.opacity(0.06) : Color.black.opacity(0.035))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
            )
        }
        .buttonStyle(LiquidScaleButtonStyle())
    }
}
