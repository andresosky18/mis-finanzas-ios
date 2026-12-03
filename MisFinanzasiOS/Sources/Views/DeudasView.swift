import SwiftUI
import UIKit

struct DeudasView: View {
    @EnvironmentObject var vm: FinanzasViewModel
    @AppStorage("finanzas_privacy_mode") private var privacyHidden = false
    @Environment(\.colorScheme) private var colorScheme

    @State private var deudaSeleccionada: DeudaItem?
    @State private var montoAbono: String = ""
    @State private var showNuevaDeuda = false
    @State private var deudaEditar: DeudaItem?

    @State private var formNombre = ""
    @State private var formTotal = ""
    @State private var formPendiente = ""
    @State private var formCuota = ""
    @State private var formIcono = "credit-card"

    private func formatAmount(_ val: Double) -> String {
        privacyHidden ? "$ •••••••" : val.copFormatted
    }

    var body: some View {
        let f = vm.finanzas
        let totalInicial = f.deudasLista.reduce(0.0) { $0 + $1.total }
        let totalPagado = max(0, totalInicial - f.totalDeudaPendiente)
        let progresoGlobal = totalInicial > 0 ? totalPagado / totalInicial : 0

        ZStack {
            LiquidGlassBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {

                    // 1. RESUMEN DE DEUDA ESTILO LUMA (Limpio, Cristal Líquido + Barra de Avance)
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Saldo pendiente total")
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundColor(.secondary)
                                Text(formatAmount(f.totalDeudaPendiente))
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                    .tracking(-0.8)
                                    .minimumScaleFactor(0.75)
                                    .lineLimit(1)
                            }

                            Spacer()

                            Text("\(String(format: "%.1f%%", progresoGlobal * 100)) PAGADO")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(FintechPalette.emeraldDeep.opacity(0.14))
                                .foregroundColor(FintechPalette.emeraldDeep)
                                .clipShape(Capsule())
                        }

                        LiquidProgressBar(
                            progress: progresoGlobal,
                            colors: [FintechPalette.jetBlack, FintechPalette.emeraldDeep],
                            height: 7
                        )

                        HStack {
                            Text("Pagado: \(formatAmount(totalPagado))")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("Original: \(formatAmount(totalInicial))")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                        }
                    }
                    .padding(20)
                    .liquidGlass(cornerRadius: 26)

                    // 2. DUAL PILL ACTIONS ESTILO LUMA ("Abonar cuota" Negro + "Nueva deuda" Blanco)
                    HStack(spacing: 12) {
                        if let primera = f.deudasLista.first {
                            PrimaryPillButton(title: "Abonar cuota", icon: "checkmark.circle.fill") {
                                montoAbono = String(Int(primera.cuota))
                                deudaSeleccionada = primera
                            }
                        }

                        SecondaryGlassPillButton(title: "Nueva deuda", icon: "plus") {
                            formNombre = ""
                            formTotal = ""
                            formCuota = ""
                            formIcono = "credit-card"
                            showNuevaDeuda = true
                        }
                    }

                    // 3. ENCABEZADO DE CRÉDITOS ACTIVOS
                    HStack {
                        Text("Créditos activos (\(f.deudasLista.count))")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                        Spacer()
                        Text("Toca + Abonar")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 2)

                    // 4. TARJETAS INDIVIDUALES MINIMALISTAS CON LIQUID GLASS
                    ForEach(f.deudasLista) { deuda in
                        let accent = SFIconMapper.accentColor(for: deuda.nombre)

                        VStack(spacing: 14) {
                            HStack(spacing: 13) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                                        .fill(accent.opacity(0.13))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: SFIconMapper.symbol(for: deuda.icono))
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundColor(accent)
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(deuda.nombre)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .lineLimit(1)

                                    HStack(spacing: 6) {
                                        Text("\(String(format: "%.0f%%", deuda.porcentaje * 100)) pagado")
                                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                                            .foregroundColor(accent)
                                        Text("·")
                                            .foregroundColor(.secondary)
                                        Text("Cuota \(formatAmount(deuda.cuota))")
                                            .font(.system(size: 11, weight: .medium, design: .rounded))
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    }
                                }

                                Spacer()

                                VStack(alignment: .trailing, spacing: 3) {
                                    Text(formatAmount(deuda.pendiente))
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                    Text(deuda.etaTexto)
                                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                                        .foregroundColor(.secondary)
                                }
                            }

                            LiquidProgressBar(
                                progress: deuda.porcentaje,
                                colors: [accent, accent.opacity(0.7)],
                                height: 6
                            )

                            HStack(spacing: 8) {
                                Text("Total: \(formatAmount(deuda.total))")
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .foregroundColor(.secondary)

                                Spacer()

                                Button {
                                    formNombre = deuda.nombre
                                    formTotal = String(Int(deuda.total))
                                    formPendiente = String(Int(deuda.pendiente))
                                    formCuota = String(Int(deuda.cuota))
                                    formIcono = deuda.icono
                                    deudaEditar = deuda
                                } label: {
                                    Image(systemName: "pencil")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(.secondary)
                                        .frame(width: 30, height: 30)
                                        .background(Color.primary.opacity(0.06))
                                        .clipShape(Circle())
                                }
                                .buttonStyle(.plain)

                                if deuda.pendiente > 0 {
                                    Button {
                                        vm.triggerHaptic(.light)
                                        montoAbono = String(Int(deuda.cuota))
                                        deudaSeleccionada = deuda
                                    } label: {
                                        Text("+ Abonar")
                                            .font(.system(size: 12, weight: .bold, design: .rounded))
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 7)
                                            .background(colorScheme == .dark ? Color.white : FintechPalette.jetBlack)
                                            .foregroundColor(colorScheme == .dark ? FintechPalette.jetBlack : .white)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(LiquidScaleButtonStyle())
                                }
                            }
                        }
                        .padding(18)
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
        // SHEET ABONAR A DEUDA
        .sheet(item: $deudaSeleccionada) { d in
            NavigationStack {
                Form {
                    Section("Abonar a \(d.nombre)") {
                        LabeledContent("Saldo Pendiente", value: d.pendiente.copFormatted)
                        TextField("Monto a descontar ($)", text: $montoAbono)
                            .keyboardType(.numberPad)
                            .font(.system(size: 20, weight: .heavy, design: .rounded))

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                QuickAmountChip(title: "Cuota (\(d.cuota.copFormatted))") {
                                    montoAbono = String(Int(d.cuota))
                                }
                                QuickAmountChip(title: "$100.000") {
                                    montoAbono = "100000"
                                }
                                QuickAmountChip(title: "Liquidar Total") {
                                    montoAbono = String(Int(d.pendiente))
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    Section {
                        Button {
                            guard let val = Double(montoAbono), val > 0 else { return }
                            Task {
                                await vm.sendAction([
                                    "accion": "abonar_deuda",
                                    "deuda": d.nombre,
                                    "monto": val
                                ])
                                deudaSeleccionada = nil
                            }
                        } label: {
                            HStack {
                                Spacer()
                                Label("Confirmar Abono", systemImage: "checkmark.seal.fill")
                                    .fontWeight(.bold)
                                    .foregroundColor(FintechPalette.emeraldDeep)
                                Spacer()
                            }
                        }
                    }
                }
                .navigationTitle("Registrar Abono")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { deudaSeleccionada = nil }
                    }
                }
            }
            .presentationDetents([.medium])
        }
        // SHEET EDITAR DEUDA
        .sheet(item: $deudaEditar) { d in
            NavigationStack {
                Form {
                    Section("Editar \(d.nombre)") {
                        LabeledContent("Nombre") {
                            TextField("Nombre", text: $formNombre)
                                .multilineTextAlignment(.trailing)
                        }
                        LabeledContent("Total Inicial ($)") {
                            TextField("Total", text: $formTotal)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                        LabeledContent("Saldo Pendiente ($)") {
                            TextField("Pendiente", text: $formPendiente)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                        LabeledContent("Cuota Mensual ($)") {
                            TextField("Cuota", text: $formCuota)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    Section {
                        Button("Guardar Cambios") {
                            Task {
                                await vm.sendAction([
                                    "accion": "editar_deuda",
                                    "nombre_original": d.nombre,
                                    "nombre_deuda_nuevo": formNombre,
                                    "total_deuda": Double(formTotal) ?? d.total,
                                    "pendiente_deuda": Double(formPendiente) ?? d.pendiente,
                                    "cuota_deuda": Double(formCuota) ?? d.cuota,
                                    "icono_deuda": formIcono
                                ])
                                deudaEditar = nil
                            }
                        }
                        .fontWeight(.bold)

                        Button("Eliminar Deuda", role: .destructive) {
                            Task {
                                await vm.sendAction([
                                    "accion": "eliminar_deuda",
                                    "deuda_eliminar": d.nombre
                                ])
                                deudaEditar = nil
                            }
                        }
                    }
                }
                .navigationTitle("Editar Deuda")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cerrar") { deudaEditar = nil }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
        // SHEET NUEVA DEUDA
        .sheet(isPresented: $showNuevaDeuda) {
            NavigationStack {
                Form {
                    Section("Añadir Deuda Activa") {
                        TextField("Nombre del crédito (ej. Tarjeta o TV)", text: $formNombre)
                        TextField("Deuda Total Inicial ($)", text: $formTotal)
                            .keyboardType(.numberPad)
                        TextField("Cuota Mensual ($)", text: $formCuota)
                            .keyboardType(.numberPad)
                        Picker("Ícono", selection: $formIcono) {
                            Label("Motocicleta", systemImage: "bicycle").tag("bike")
                            Label("Celular", systemImage: "iphone").tag("phone")
                            Label("Televisor", systemImage: "tv.fill").tag("tv")
                            Label("Universidad", systemImage: "graduationcap.fill").tag("graduation-cap")
                            Label("Consola / Juegos", systemImage: "gamecontroller.fill").tag("gamepad-2")
                            Label("Crédito / Tarjeta", systemImage: "creditcard.fill").tag("credit-card")
                        }
                    }
                    Section {
                        Button("Añadir Deuda") {
                            guard !formNombre.isEmpty, let tot = Double(formTotal), tot > 0 else { return }
                            Task {
                                await vm.sendAction([
                                    "accion": "agregar_deuda",
                                    "nombre_deuda": formNombre,
                                    "total_deuda": tot,
                                    "cuota_deuda": Double(formCuota) ?? 0,
                                    "icono_deuda": formIcono
                                ])
                                showNuevaDeuda = false
                            }
                        }
                        .fontWeight(.bold)
                    }
                }
                .navigationTitle("Nueva Deuda")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { showNuevaDeuda = false }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}

struct QuickAmountChip: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(FintechPalette.emeraldDeep.opacity(0.14))
                .foregroundColor(FintechPalette.emeraldDeep)
                .clipShape(Capsule())
        }
        .buttonStyle(LiquidScaleButtonStyle())
    }
}
