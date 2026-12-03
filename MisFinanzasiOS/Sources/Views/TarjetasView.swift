import SwiftUI
import UIKit
import PhotosUI

struct TarjetasView: View {
    @EnvironmentObject var vm: FinanzasViewModel
    @AppStorage("finanzas_privacy_mode") private var privacyHidden = false
    @Environment(\.colorScheme) private var colorScheme

    @State private var selectedCardSlide: Int = 0 // 0 = Nu Débito, 1 = Todas / Apple Pay
    @State private var selectedCategoryFilter: String = "Todas"

    // Sheets
    @State private var showAddCompraSheet = false
    @State private var showPasteBankTextSheet = false
    @State private var showShortcutGuideSheet = false

    // Selector de Captura de Pantalla (OCR Vision)
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isScanningScreenshot: Bool = false

    // Formulario nueva compra
    @State private var comercioInput = ""
    @State private var montoInput = ""
    @State private var categoriaSeleccionada: CategoriaTarjeta = .comida
    @State private var tarjetaSeleccionada = "Débito Nu"
    @State private var tarjetaPersonalizada = ""
    @State private var metodoSeleccionado = "Apple Watch"

    // Pegar SMS / Notificación bancaria
    @State private var bankMessageInput = ""

    private let tarjetasDisponibles = [
        "Débito Nu",
        "Crédito Nu",
        "Débito Bancolombia",
        "Crédito Bancolombia",
        "Tarjeta Nequi",
        "Débito Davivienda",
        "Crédito Davivienda",
        "Débito Lulo Bank",
        "RappiCard",
        "Tarjeta BBVA",
        "Banco de Bogotá",
        "Otra Tarjeta..."
    ]

    private let metodosDisponibles = [
        "Apple Watch",
        "Apple Pay (Celular)",
        "Tarjeta Física (Datáfono)",
        "Pago con QR / Transferencia"
    ]

    private func formatAmount(_ val: Double) -> String {
        privacyHidden ? "$ •••••" : val.copFormatted
    }

    private var filteredMovimientos: [GastoTarjetaItem] {
        vm.finanzas.gastosTarjeta.filter { item in
            let passSlide: Bool
            if selectedCardSlide == 0 {
                passSlide = true
            } else {
                passSlide = item.esCredito || item.metodo.localizedCaseInsensitiveContains("watch")
            }
            let passCat = (selectedCategoryFilter == "Todas") ||
                          (item.categoriaEnum.rawValue == selectedCategoryFilter)
            return passSlide && passCat
        }
    }

    var body: some View {
        let f = vm.finanzas
        let presupuestoMensualTarjetas = max(1_000_000.0, f.totalGastadoTarjetas * 1.25)
        let ratioUso = min(1.0, f.totalGastadoTarjetas / presupuestoMensualTarjetas)

        ZStack {
            LiquidGlassBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {

                    // Toast en vivo cuando entra un pago real
                    if let toast = vm.lastApplePayToast {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(.white)
                            Text(toast)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            Spacer()
                            Button {
                                withAnimation { vm.lastApplePayToast = nil }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.white.opacity(0.8))
                            }
                        }
                        .padding(14)
                        .background(FintechPalette.emeraldDeep)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }

                    // 1. TARJETA VIRTUAL 3D METÁLICA ESTILO LUMA (Referencias #4 y #5)
                    TabView(selection: $selectedCardSlide) {
                        LumaMetallicCard(
                            brand: "nu",
                            tier: "DÉBITO",
                            last4: "3712",
                            holder: "ANDRÉS",
                            footerRight: "apple pay",
                            style: .lumaPurple
                        )
                        .padding(.horizontal, 2)
                        .tag(0)

                        LumaMetallicCard(
                            brand: "wallet",
                            tier: "WATCH & CEL",
                            last4: "ALL",
                            holder: "TODAS MIS TARJETAS",
                            footerRight: "crédito / watch",
                            style: .apeexObsidian
                        )
                        .padding(.horizontal, 2)
                        .tag(1)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .frame(height: 208)

                    // 2. TARJETA DE BALANCE ESTILO LUMA ("Current balance + DUE pill + thin bar")
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .center) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Gasto acumulado")
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundColor(.secondary)
                                Text(formatAmount(f.totalGastadoTarjetas))
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                    .tracking(-0.7)
                            }
                            Spacer()
                            Text(selectedCardSlide == 0 ? "NU · 3712" : "WATCH & CEL")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(FintechPalette.lavenderAccent.opacity(0.14))
                                .foregroundColor(FintechPalette.lavenderAccent)
                                .clipShape(Capsule())
                        }

                        LiquidProgressBar(
                            progress: f.totalGastadoTarjetas > 0 ? max(0.14, ratioUso) : 0.04,
                            colors: [Color(hex: "#8B6FD1"), Color(hex: "#6D4FC7")],
                            height: 6
                        )

                        HStack {
                            Text("Débito \(formatAmount(f.totalGastadoDebito))")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("Crédito \(formatAmount(f.totalGastadoCredito))")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                        }
                    }
                    .padding(20)
                    .liquidGlass(cornerRadius: 26)

                    // 3. DUAL PILL ACTIONS ESTILO LUMA ("Pay card" Negro + "Details" Blanco)
                    HStack(spacing: 12) {
                        PrimaryPillButton(title: "Nuevo pago", icon: "plus") {
                            vm.triggerHaptic(.light)
                            comercioInput = ""
                            montoInput = ""
                            categoriaSeleccionada = .comida
                            showAddCompraSheet = true
                        }

                        SecondaryGlassPillButton(title: isScanningScreenshot ? "Leyendo..." : "Leer captura", icon: "qrcode.viewfinder") {
                            vm.triggerHaptic(.light)
                            if let clip = UIPasteboard.general.string, !clip.isEmpty {
                                bankMessageInput = clip
                            } else {
                                bankMessageInput = ""
                            }
                            showPasteBankTextSheet = true
                        }
                    }

                    // 4. CATEGORÍAS EN CUADROS SUAVES ESTILO REFERENCIA #2 (Gowns / Jeans / Shoes...)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Categorías")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                            Spacer()
                            if selectedCategoryFilter != "Todas" {
                                Button("Ver todas") {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                        selectedCategoryFilter = "Todas"
                                    }
                                }
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundColor(FintechPalette.lavenderAccent)
                            }
                        }
                        .padding(.horizontal, 4)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(CategoriaTarjeta.allCases) { cat in
                                    let isSelected = selectedCategoryFilter == cat.rawValue
                                    let totalCat = f.gastosTarjeta
                                        .filter { $0.categoriaEnum == cat }
                                        .reduce(0.0) { $0 + $1.monto }

                                    Button {
                                        vm.triggerHaptic(.light)
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                            selectedCategoryFilter = isSelected ? "Todas" : cat.rawValue
                                        }
                                    } label: {
                                        VStack(spacing: 7) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                    .fill(
                                                        isSelected
                                                            ? (colorScheme == .dark ? Color.white : FintechPalette.jetBlack)
                                                            : (colorScheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.9))
                                                    )
                                                    .frame(width: 56, height: 56)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                            .strokeBorder(
                                                                isSelected ? Color.clear : Color.primary.opacity(0.06),
                                                                lineWidth: 1
                                                            )
                                                    )
                                                    .shadow(color: Color.black.opacity(0.04), radius: 8, y: 4)

                                                Image(systemName: cat.sfSymbol)
                                                    .font(.system(size: 20, weight: .medium))
                                                    .foregroundColor(
                                                        isSelected
                                                            ? (colorScheme == .dark ? FintechPalette.jetBlack : .white)
                                                            : cat.color
                                                    )
                                            }

                                            Text(cat.rawValue)
                                                .font(.system(size: 11, weight: isSelected ? .bold : .medium, design: .rounded))
                                                .foregroundColor(isSelected ? .primary : .secondary)
                                                .lineLimit(1)

                                            if totalCat > 0 {
                                                Text(formatAmount(totalCat))
                                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                                    .foregroundColor(cat.color)
                                            }
                                        }
                                        .frame(width: 64)
                                    }
                                    .buttonStyle(LiquidScaleButtonStyle())
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    // 5. ACTIVIDAD RECIENTE ESTILO LUMA ("Studio Coffee / Whole Foods")
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Actividad reciente")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                            Spacer()
                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                Text("Subir captura")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundColor(FintechPalette.lavenderAccent)
                            }
                        }
                        .padding(.horizontal, 4)

                        if filteredMovimientos.isEmpty {
                            VStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(FintechPalette.lavenderAccent.opacity(0.12))
                                        .frame(width: 54, height: 54)
                                    Image(systemName: "applewatch.radiowaves.left.and.right")
                                        .font(.system(size: 22, weight: .semibold))
                                        .foregroundColor(FintechPalette.lavenderAccent)
                                }
                                Text("Sin pagos registrados aún")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                Text("Escanea una captura de tus notificaciones de Wallet o Nu, o usa la automatización con Apple Watch.")
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 12)

                                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "photo.badge.plus")
                                        Text("Escanear captura ahora")
                                    }
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 11)
                                    .background(colorScheme == .dark ? Color.white : FintechPalette.jetBlack)
                                    .foregroundColor(colorScheme == .dark ? FintechPalette.jetBlack : .white)
                                    .clipShape(Capsule())
                                }
                                .padding(.top, 2)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                            .liquidGlass(cornerRadius: 24)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(Array(filteredMovimientos.enumerated()), id: \.element.id) { idx, mov in
                                    let cat = mov.categoriaEnum
                                    HStack(spacing: 14) {
                                        ZStack {
                                            Circle()
                                                .fill(cat.color.opacity(0.13))
                                                .frame(width: 42, height: 42)
                                            Image(systemName: cat.sfSymbol)
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundColor(cat.color)
                                        }

                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(mov.comercio)
                                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                                .lineLimit(1)
                                            Text("\(mov.fecha) · \(mov.tarjeta)")
                                                .font(.system(size: 12, weight: .regular, design: .rounded))
                                                .foregroundColor(.secondary)
                                                .lineLimit(1)
                                        }

                                        Spacer()

                                        VStack(alignment: .trailing, spacing: 3) {
                                            Text("-\(formatAmount(mov.monto))")
                                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                            HStack(spacing: 6) {
                                                Text(cat.rawValue)
                                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                                    .foregroundColor(cat.color)
                                                Button(role: .destructive) {
                                                    Task {
                                                        await vm.sendAction([
                                                            "accion": "eliminar_gasto_tarjeta",
                                                            "id": mov.id
                                                        ])
                                                    }
                                                } label: {
                                                    Image(systemName: "trash")
                                                        .font(.system(size: 10, weight: .semibold))
                                                        .foregroundColor(.secondary.opacity(0.6))
                                                }
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 14)

                                    if idx < filteredMovimientos.count - 1 {
                                        Divider()
                                            .padding(.leading, 72)
                                            .opacity(0.45)
                                    }
                                }
                            }
                            .liquidGlass(cornerRadius: 24)
                        }
                    }

                    // 6. BANNER LAVANDA SUAVE ESTILO LUMA ("Your credit is looking good")
                    SoftInsightBanner(
                        icon: "applewatch.radiowaves.left.and.right",
                        title: "Auto-registro con Apple Watch y Nu",
                        subtitle: "Configurar acción nativa con iPhone bloqueado",
                        accent: FintechPalette.lavenderAccent
                    ) {
                        showShortcutGuideSheet = true
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 140)
            }
            .refreshable {
                await vm.fetchAllData()
            }
        }
        .onChange(of: vm.shouldOpenQuickScannerSheet) { abrir in
            if abrir {
                vm.shouldOpenQuickScannerSheet = false
                if let clip = UIPasteboard.general.string, !clip.isEmpty {
                    bankMessageInput = clip
                }
                showPasteBankTextSheet = true
            }
        }
        .onChange(of: selectedPhotoItem) { newItem in
            guard let item = newItem else { return }
            isScanningScreenshot = true
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    let textoExtraido = await FinanzasViewModel.extraerTextoOCR(de: uiImage)
                    bankMessageInput = textoExtraido
                    let detectados = RegistroPagosWalletEngine.extraerTodosLosPagosDeTexto(textoExtraido)
                    if !detectados.isEmpty {
                        await vm.registrarPagosDetectadosEnLote(detectados)
                        showPasteBankTextSheet = false
                    } else {
                        showPasteBankTextSheet = true
                    }
                }
                isScanningScreenshot = false
                selectedPhotoItem = nil
            }
        }
        // MODAL 1: REGISTRAR COMPRA MANUAL
        .sheet(isPresented: $showAddCompraSheet) {
            NavigationStack {
                Form {
                    Section("¿Dónde pagaste y cuánto fue?") {
                        TextField("Comercio (Ej: Terpel, D1, Oxxo, Sura, Uber...)", text: $comercioInput)
                            .onChange(of: comercioInput) { nuevo in
                                if !nuevo.isEmpty {
                                    categoriaSeleccionada = CategoriaTarjeta.detectar(desde: nuevo)
                                }
                            }
                        TextField("Monto en COP ($)", text: $montoInput)
                            .keyboardType(.numberPad)
                    }

                    Section("Categoría Detectada") {
                        Picker("Categoría", selection: $categoriaSeleccionada) {
                            ForEach(CategoriaTarjeta.allCases) { cat in
                                Label(cat.rawValue, systemImage: cat.sfSymbol)
                                    .tag(cat)
                            }
                        }
                    }

                    Section("Tarjeta y Método") {
                        Picker("Tarjeta", selection: $tarjetaSeleccionada) {
                            ForEach(tarjetasDisponibles, id: \.self) { t in
                                Text(t).tag(t)
                            }
                        }
                        if tarjetaSeleccionada == "Otra Tarjeta..." {
                            TextField("Escribe el nombre de tu tarjeta", text: $tarjetaPersonalizada)
                        }
                        Picker("Dispositivo", selection: $metodoSeleccionado) {
                            ForEach(metodosDisponibles, id: \.self) { m in
                                Text(m).tag(m)
                            }
                        }
                    }

                    Section {
                        Button("Guardar Movimiento") {
                            let valor = RegistroPagosWalletEngine.limpiarNumeroCOP(montoInput)
                            guard valor > 0 else { return }
                            let comercioFinal = comercioInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? "Compra \(categoriaSeleccionada.rawValue)"
                                : comercioInput
                            let tarjetaFinal = (tarjetaSeleccionada == "Otra Tarjeta..." && !tarjetaPersonalizada.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                                ? tarjetaPersonalizada.trimmingCharacters(in: .whitespacesAndNewlines)
                                : tarjetaSeleccionada

                            Task {
                                await vm.sendAction([
                                    "accion": "registrar_gasto_tarjeta",
                                    "comercio": comercioFinal,
                                    "monto": valor,
                                    "categoria": categoriaSeleccionada.rawValue,
                                    "tarjeta": tarjetaFinal,
                                    "metodo": metodoSeleccionado,
                                    "es_credito": tarjetaFinal.localizedCaseInsensitiveContains("crédito") ||
                                                  tarjetaFinal.localizedCaseInsensitiveContains("credito") ||
                                                  tarjetaFinal.localizedCaseInsensitiveContains("rappicard")
                                ])
                                showAddCompraSheet = false
                            }
                        }
                        .fontWeight(.bold)
                    }
                }
                .navigationTitle("Registrar Pago")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cerrar") { showAddCompraSheet = false }
                    }
                }
            }
            .presentationDetents([.large])
        }
        // MODAL 2: ESCÁNER DE CAPTURAS Y LECTOR DE PUSH / QR / SMS
        .sheet(isPresented: $showPasteBankTextSheet) {
            NavigationStack {
                Form {
                    Section("1. Escanear Captura de Pantalla (Wallet / Nu / Banco)") {
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            HStack(spacing: 10) {
                                Image(systemName: isScanningScreenshot ? "hourglass" : "photo.on.rectangle.angled")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(FintechPalette.emeraldDeep)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(isScanningScreenshot ? "Leyendo pagos de la imagen..." : "Elegir Captura de Pantalla de Fotos")
                                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                                    Text("Detecta todas las compras de Wallet, Nu, Bancolombia o Nequi de una sola vez.")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    Section("2. O pega el texto de la notificación / SMS") {
                        TextEditor(text: $bankMessageInput)
                            .frame(minHeight: 100)
                        Text("Soporta Wallet ('Nu / Eds Coesco / COP 20,465') y Nubank incluso cortadas ('Compra aprobada por $3.9...').")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }

                    let pagosDetectados = RegistroPagosWalletEngine.extraerTodosLosPagosDeTexto(bankMessageInput)
                    if !pagosDetectados.isEmpty {
                        Section("Compras Detectadas (\(pagosDetectados.count))") {
                            ForEach(Array(pagosDetectados.enumerated()), id: \.offset) { _, det in
                                let cat = CategoriaTarjeta.detectar(desde: det.comercio)
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(det.comercio)
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                        Text("\(cat.rawValue) • \(det.tarjeta)")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(cat.color)
                                    }
                                    Spacer()
                                    Text(det.monto.copFormatted)
                                        .font(.system(size: 14, weight: .black, design: .rounded))
                                }
                            }
                        }

                        Section {
                            Button("Guardar \(pagosDetectados.count) Compra(s) Ahora") {
                                Task {
                                    await vm.registrarPagosDetectadosEnLote(pagosDetectados)
                                    showPasteBankTextSheet = false
                                }
                            }
                            .fontWeight(.bold)
                            .foregroundColor(FintechPalette.emeraldDeep)
                        }
                    }
                }
                .navigationTitle("Leer Push / Captura / QR")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cerrar") { showPasteBankTextSheet = false }
                    }
                }
            }
            .presentationDetents([.large])
        }
        // MODAL 3: GUÍA AUTOMATIZACIÓN CON IPHONE BLOQUEADO
        .sheet(isPresented: $showShortcutGuideSheet) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(FintechPalette.lavenderAccent.opacity(0.15))
                                    .frame(width: 52, height: 52)
                                Image(systemName: "applewatch.radiowaves.left.and.right")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(FintechPalette.lavenderAccent)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Apple Watch y iPhone Bloqueado")
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                Text("Acción nativa integrada en iOS Atajos")
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundColor(.secondary)
                            }
                        }

                        VStack(alignment: .leading, spacing: 14) {
                            ShortcutStepRow(
                                step: "1",
                                title: "Atajos → Automatización → '+' → Transacción",
                                subtitle: "Marca tus tarjetas (Nu, etc.) y elige 'Ejecutar inmediatamente'."
                            )
                            ShortcutStepRow(
                                step: "2",
                                title: "Busca 'Mis Finanzas' y agrega 'Registrar Pago con Tarjeta o Apple Watch'",
                                subtitle: "Esta acción nativa funciona en segundo plano aunque el iPhone esté bloqueado en tu bolsillo."
                            )
                            ShortcutStepRow(
                                step: "3",
                                title: "Conecta Monto, Comercio y Tarjeta desde 'Entrada del atajo'",
                                subtitle: "Te llegará una notificación al Apple Watch y iPhone confirmando la categoría guardada."
                            )
                        }
                        .padding(16)
                        .liquidGlass(cornerRadius: 22)

                        PrimaryPillButton(title: "Abrir App Atajos ahora", icon: "arrow.up.forward.app.fill") {
                            if let shortcutsURL = URL(string: "shortcuts://") {
                                UIApplication.shared.open(shortcutsURL)
                            }
                        }
                    }
                    .padding(20)
                }
                .navigationTitle("Conectar Mis Tarjetas")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cerrar") { showShortcutGuideSheet = false }
                    }
                }
            }
            .presentationDetents([.large])
        }
    }
}

// MARK: - Tarjeta Virtual Metálica 3D Estilo Luma / Apeex
struct LumaMetallicCard: View {
    enum CardStyle { case lumaPurple, apeexObsidian }

    let brand: String
    let tier: String
    let last4: String
    let holder: String
    let footerRight: String
    let style: CardStyle

    var body: some View {
        ZStack {
            // Base metálica con reflejo diagonal
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    style == .lumaPurple
                        ? LinearGradient(
                            colors: [
                                Color(hex: "#9B7DE0"),
                                Color(hex: "#785BC2"),
                                Color(hex: "#583E9E"),
                                Color(hex: "#8F70D6")
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        : LinearGradient(
                            colors: [
                                Color(hex: "#252732"),
                                Color(hex: "#131419"),
                                Color(hex: "#090A0E"),
                                Color(hex: "#1E202B")
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                )

            // Brillo diagonal satinado
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(style == .lumaPurple ? 0.24 : 0.14),
                            Color.clear,
                            Color.black.opacity(0.22),
                            Color.white.opacity(0.10)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Anillos concéntricos geométricos finos (Firma visual exacta de Luma)
            GeometryReader { geo in
                ZStack {
                    ForEach(0..<3, id: \.self) { ring in
                        Circle()
                            .stroke(Color.white.opacity(0.14 - Double(ring) * 0.03), lineWidth: 1)
                            .frame(width: 150 + CGFloat(ring) * 34, height: 150 + CGFloat(ring) * 34)
                            .position(x: geo.size.width * 0.72, y: geo.size.height * 0.45)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))

            // Contenido de la Tarjeta
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    Text(brand)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .tracking(-0.8)
                        .foregroundColor(.white)
                    Spacer()
                    Text(tier)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(1.6)
                        .foregroundColor(.white.opacity(0.85))
                }

                Spacer()

                // Chip EMV metálico + NFC
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.85), Color.white.opacity(0.45)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 38, height: 28)
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.5), lineWidth: 0.8)
                        )

                    Image(systemName: "wave.3.right")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                }

                Spacer()

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("••••  \(last4)")
                            .font(.system(size: 14, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.95))
                        Text(holder)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .tracking(1.2)
                            .foregroundColor(.white.opacity(0.75))
                    }
                    Spacer()
                    Text(footerRight)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.95))
                }
            }
            .padding(22)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.45), Color.white.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.1
                )
        )
        .shadow(
            color: (style == .lumaPurple ? Color(hex: "#6D4FC7") : Color.black).opacity(0.28),
            radius: 18,
            x: 0,
            y: 10
        )
    }
}

struct ShortcutStepRow: View {
    let step: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(step)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .frame(width: 24, height: 24)
                .background(FintechPalette.jetBlack)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                Text(subtitle)
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundColor(.secondary)
            }
        }
    }
}
