import SwiftUI
import UIKit

struct QuincenaView: View {
    @EnvironmentObject var vm: FinanzasViewModel
    @AppStorage("finanzas_privacy_mode") private var privacyHidden = false
    @State private var showAddGasto = false
    @State private var gastoEditar: GastoQuincenalItem?
    @State private var nombreGasto = ""
    @State private var valorGasto = ""
    @State private var labelGasto = ""
    @State private var deudaVinculada = ""
    @State private var filtroEstado: Int = 0 // 0 = Todos, 1 = Pendientes, 2 = Pagados

    private func formatAmount(_ val: Double) -> String {
        privacyHidden ? "$ •••••" : val.copFormatted
    }

    var body: some View {
        let f = vm.finanzas
        let pagadosMonto = f.gastosLista.filter { $0.pagado }.reduce(0.0) { $0 + $1.valor }
        let porPagarMonto = max(0, f.totalGastosQuincena - pagadosMonto)
        let progreso = f.totalGastosQuincena > 0 ? pagadosMonto / f.totalGastosQuincena : 0

        let gastosFiltrados = f.gastosLista.filter { g in
            switch filtroEstado {
            case 1: return !g.pagado
            case 2: return g.pagado
            default: return true
            }
        }

        ZStack {
            LiquidGlassBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {

                    // 1. RESUMEN DE QUINCENA ESTILO LUMA ("Current balance + progress + DUE pill")
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Pagado esta quincena")
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundColor(.secondary)
                                Text(formatAmount(pagadosMonto))
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                                    .tracking(-0.6)
                            }
                            Spacer()
                            Text("\(Int(round(progreso * 100)))% CUBIERTO")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(FintechPalette.lavenderAccent.opacity(0.14))
                                .foregroundColor(FintechPalette.lavenderAccent)
                                .clipShape(Capsule())
                        }

                        LiquidProgressBar(
                            progress: progreso,
                            colors: [Color(hex: "#22C55E"), Color(hex: "#10B981")],
                            height: 7
                        )

                        HStack {
                            Text("Falta: \(formatAmount(porPagarMonto))")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("Total \(formatAmount(f.totalGastosQuincena))")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                        }
                    }
                    .padding(20)
                    .liquidGlass(cornerRadius: 26)

                    // 2. DUAL PILL ACTIONS (Negro Mate + Blanco Cristal)
                    HStack(spacing: 10) {
                        PrimaryPillButton(title: "Nuevo gasto", icon: "plus") {
                            nombreGasto = ""
                            valorGasto = ""
                            labelGasto = ""
                            deudaVinculada = ""
                            showAddGasto = true
                        }

                        SecondaryGlassPillButton(title: "Reiniciar", icon: "arrow.counterclockwise") {
                            vm.triggerHaptic(.medium)
                            Task { await vm.sendAction(["accion": "reset_quincena"]) }
                        }
                    }

                    // 3. SEGMENTED TOGGLE MODERNO (Estilo Referencia #2)
                    ModernSegmentedToggle(
                        options: [
                            "Todos (\(f.gastosLista.count))",
                            "Pendientes (\(f.gastosLista.filter { !$0.pagado }.count))",
                            "Pagados (\(f.gastosLista.filter { $0.pagado }.count))"
                        ],
                        selection: $filtroEstado
                    )

                    // 4. LISTA UNIFICADA ESTILO LUMA CON SEPARADORES FINOS
                    if gastosFiltrados.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 28))
                                .foregroundColor(FintechPalette.emeraldDeep)
                            Text("Todo al día en este filtro")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 30)
                        .liquidGlass(cornerRadius: 24)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(gastosFiltrados.enumerated()), id: \.element.id) { idx, gasto in
                                HStack(spacing: 14) {
                                    Button {
                                        vm.triggerHaptic(.light)
                                        Task {
                                            await vm.sendAction([
                                                "accion": "toggle_gasto",
                                                "gasto": gasto.nombre
                                            ])
                                        }
                                    } label: {
                                        HStack(spacing: 14) {
                                            ZStack {
                                                Circle()
                                                    .fill(
                                                        gasto.pagado
                                                            ? FintechPalette.emeraldDeep.opacity(0.14)
                                                            : Color.primary.opacity(0.055)
                                                    )
                                                    .frame(width: 40, height: 40)
                                                Image(systemName: gasto.pagado ? "checkmark" : "circle")
                                                    .font(.system(size: 15, weight: .bold))
                                                    .foregroundColor(gasto.pagado ? FintechPalette.emeraldDeep : .secondary)
                                            }

                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(gasto.nombre)
                                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                                    .strikethrough(gasto.pagado)
                                                    .foregroundColor(gasto.pagado ? .secondary : .primary)
                                                    .lineLimit(1)

                                                HStack(spacing: 6) {
                                                    Text(gasto.pagado ? "Pagado" : (gasto.label.isEmpty ? "Pendiente" : gasto.label))
                                                        .font(.system(size: 11, weight: .medium, design: .rounded))
                                                        .foregroundColor(gasto.pagado ? FintechPalette.emeraldDeep : .secondary)

                                                    if let deuda = gasto.deudaDetectada, !deuda.isEmpty {
                                                        Text("· \(deuda)")
                                                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                                                            .foregroundColor(FintechPalette.lavenderAccent)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)

                                    Spacer()

                                    HStack(spacing: 10) {
                                        Text(formatAmount(gasto.valor))
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundColor(gasto.pagado ? .secondary : .primary)

                                        Button {
                                            nombreGasto = gasto.nombre
                                            valorGasto = String(Int(gasto.valor))
                                            labelGasto = gasto.label
                                            deudaVinculada = gasto.deudaDetectada ?? ""
                                            gastoEditar = gasto
                                        } label: {
                                            Image(systemName: "pencil")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundColor(.secondary)
                                                .frame(width: 28, height: 28)
                                                .background(Color.primary.opacity(0.05))
                                                .clipShape(Circle())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)

                                if idx < gastosFiltrados.count - 1 {
                                    Divider()
                                        .padding(.leading, 70)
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
        .sheet(item: $gastoEditar) { g in
            NavigationStack {
                Form {
                    Section("Editar Gasto Quincenal") {
                        LabeledContent("Concepto") {
                            TextField("Concepto", text: $nombreGasto)
                                .multilineTextAlignment(.trailing)
                        }
                        LabeledContent("Valor ($)") {
                            TextField("Valor", text: $valorGasto)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                        LabeledContent("Etiqueta / Día") {
                            TextField("Día 10", text: $labelGasto)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    Section {
                        Button("Guardar Cambios") {
                            guard !nombreGasto.isEmpty, let val = Double(valorGasto), val > 0 else { return }
                            Task {
                                if nombreGasto != g.nombre {
                                    await vm.sendAction([
                                        "accion": "eliminar_gasto",
                                        "gasto_eliminar": g.nombre
                                    ])
                                }
                                await vm.sendAction([
                                    "accion": "agregar_gasto",
                                    "nombre_gasto": nombreGasto,
                                    "valor_gasto": val,
                                    "label_gasto": labelGasto,
                                    "deuda_vinculada": deudaVinculada
                                ])
                                gastoEditar = nil
                            }
                        }
                        .fontWeight(.bold)

                        Button("Eliminar Gasto", role: .destructive) {
                            Task {
                                await vm.sendAction([
                                    "accion": "eliminar_gasto",
                                    "gasto_eliminar": g.nombre
                                ])
                                gastoEditar = nil
                            }
                        }
                    }
                }
                .navigationTitle("Editar \(g.nombre)")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cerrar") { gastoEditar = nil }
                    }
                }
            }
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showAddGasto) {
            NavigationStack {
                Form {
                    Section("Nuevo Gasto Quincenal") {
                        TextField("Concepto (ej. Comida, Gasolina)", text: $nombreGasto)
                        TextField("Valor ($)", text: $valorGasto)
                            .keyboardType(.numberPad)
                        TextField("Día o etiqueta (ej. Vence Día 10)", text: $labelGasto)
                    }
                    Section {
                        Button("Guardar Gasto") {
                            guard !nombreGasto.isEmpty, let val = Double(valorGasto), val > 0 else { return }
                            Task {
                                await vm.sendAction([
                                    "accion": "agregar_gasto",
                                    "nombre_gasto": nombreGasto,
                                    "valor_gasto": val,
                                    "label_gasto": labelGasto,
                                    "deuda_vinculada": deudaVinculada
                                ])
                                showAddGasto = false
                            }
                        }
                        .fontWeight(.bold)
                    }
                }
                .navigationTitle("Añadir Gasto")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { showAddGasto = false }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}
