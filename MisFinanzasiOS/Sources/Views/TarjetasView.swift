import SwiftUI
import UIKit
import PhotosUI

struct TarjetasView: View {
    @EnvironmentObject var vm: FinanzasViewModel
    @AppStorage("finanzas_privacy_mode") private var privacyHidden = false
    @Environment(\.colorScheme) private var colorScheme

    // 0 = Todas mis tarjetas, 1...N = Cada tarjeta individual del usuario en vm.misTarjetas
    @State private var selectedCardSlide: Int = 0
    @State private var selectedCategoryFilter: String = "Todas"

    // Sheets
    @State private var showAddCompraSheet = false
    @State private var showPasteBankTextSheet = false
    @State private var showShortcutGuideSheet = false
    @State private var showAddCardSheet = false

    // Selector de Captura de Pantalla (OCR Vision)
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isScanningScreenshot: Bool = false

    // Formulario nueva compra
    @State private var comercioInput = ""
    @State private var montoInput = ""
    @State private var categoriaSeleccionada: CategoriaTarjeta = .comida
    @State private var tarjetaSeleccionada = "Nu Débito ••3712"
    @State private var tarjetaPersonalizada = ""
    @State private var metodoSeleccionado = "Apple Watch"

    // Formulario nueva tarjeta en mi billetera
    @State private var nuevaCardNombre = ""
    @State private var nuevaCardUltimos4 = ""
    @State private var nuevaCardEsCredito = false
    @State private var nuevaCardEstilo = "obsidian"

    // Pegar SMS / Notificación bancaria
    @State private var bankMessageInput = ""

    private let estilosTarjeta: [(id: String, nombre: String)] = [
        ("obsidian", "Negro Titanio"),
        ("titanium", "Plata Cepillado"),
        ("emerald", "Esmeralda Metal"),
        ("crimson", "Carmesí AW"),
        ("cobalt", "Cobalto Profundo")
    ]

    private var tarjetasDisponiblesParaPago: [String] {
        var lista = vm.misTarjetas.map { $0.etiquetaCorta }
        let extras = ["Débito Bancolombia", "Crédito Bancolombia", "Crédito Nu", "Tarjeta Nequi", "Davivienda", "Lulo Bank", "RappiCard", "Otra Tarjeta..."]
        for e in extras where !lista.contains(e) {
            lista.append(e)
        }
        return lista
    }

    private let metodosDisponibles = [
        "Apple Watch",
        "Apple Pay (Celular)",
        "Tarjeta Física (Datáfono)",
        "Pago con QR / Transferencia"
    ]

    private func formatAmount(_ val: Double) -> String {
        privacyHidden ? "$ •••••" : val.copFormatted
    }

    private var tarjetaActivaEnCarrusel: MiTarjetaWallet? {
        guard selectedCardSlide > 0, (selectedCardSlide - 1) < vm.misTarjetas.count else { return nil }
        return vm.misTarjetas[selectedCardSlide - 1]
    }

    private func gastoParaTarjeta(_ card: MiTarjetaWallet) -> Double {
        vm.finanzas.gastosTarjeta
            .filter { movimientoPerteneceATarjeta($0, card: card) }
            .reduce(0.0) { $0 + $1.monto }
    }

    private func movimientoPerteneceATarjeta(_ mov: GastoTarjetaItem, card: MiTarjetaWallet) -> Bool {
        if !card.ultimos4.isEmpty && mov.tarjeta.contains(card.ultimos4) {
            return true
        }
        if mov.tarjeta.localizedCaseInsensitiveContains(card.nombre) ||
           card.nombre.localizedCaseInsensitiveContains(mov.tarjeta) {
            return true
        }
        if !card.marca.isEmpty && mov.tarjeta.localizedCaseInsensitiveContains(card.marca) {
            return mov.esCredito == card.esCredito
        }
        return false
    }

    private var filteredMovimientos: [GastoTarjetaItem] {
        vm.finanzas.gastosTarjeta.filter { item in
            let passCard: Bool
            if let activeCard = tarjetaActivaEnCarrusel {
                passCard = movimientoPerteneceATarjeta(item, card: activeCard)
            } else {
                passCard = true
            }
            let passCat = (selectedCategoryFilter == "Todas") ||
                          (item.categoriaEnum.rawValue == selectedCategoryFilter)
            return passCard && passCat
        }
    }

    private var totalSlideActual: Double {
        if let activeCard = tarjetaActivaEnCarrusel {
            return gastoParaTarjeta(activeCard)
        }
        return vm.finanzas.totalGastadoTarjetas
    }

    var body: some View {
        let f = vm.finanzas
        let totalSlides = 1 + vm.misTarjetas.count
        let presupuestoRef = max(1_000_000.0, totalSlideActual * 1.25)
        let ratioUso = min(1.0, totalSlideActual / presupuestoRef)

        ZStack {
            LiquidGlassBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {

                    // Toast en vivo diciendo EXACTAMENTE con qué tarjeta se pagó
                    if let toast = vm.lastApplePayToast {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.seal.fill")
                                .symbolRenderingMode(.hierarchical)
                                .font(.system(size: 18, weight: .bold))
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
                        .background(FintechPalette.jetBlack)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: Color.black.opacity(0.18), radius: 10, y: 4)
                    }

                    // Encabezado multi-tarjeta con botón "+ Tarjeta"
                    HStack {
                        Text(tarjetaActivaEnCarrusel == nil ? "Mis tarjetas (\(vm.misTarjetas.count))" : (tarjetaActivaEnCarrusel?.etiquetaCorta ?? ""))
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                        Spacer()
                        Button {
                            vm.triggerHaptic(.light)
                            nuevaCardNombre = ""
                            nuevaCardUltimos4 = ""
                            nuevaCardEsCredito = false
                            nuevaCardEstilo = "obsidian"
                            showAddCardSheet = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "plus.circle.fill")
                                    .symbolRenderingMode(.hierarchical)
                                Text("Añadir tarjeta")
                            }
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Color.primary.opacity(0.06))
                            .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, 4)

                    // 1. CARRUSEL MULTI-TARJETA METÁLICO 3D (Cero morado · Obsidiana, Titanio, Esmeralda, Carmesí)
                    VStack(spacing: 10) {
                        TabView(selection: $selectedCardSlide) {
                            // Slide 0: Resumen Todas tus Tarjetas
                            PremiumWalletCard(
                                brand: "AW Wallet",
                                tier: "\(vm.misTarjetas.count) TARJETAS",
                                last4: "ALL",
                                holder: "APPLE WATCH & CELULAR",
                                footerRight: formatAmount(f.totalGastadoTarjetas),
                                styleKey: "obsidian"
                            )
                            .padding(.horizontal, 2)
                            .tag(0)

                            // Slides 1...N: Cada Tarjeta Real del Usuario
                            ForEach(Array(vm.misTarjetas.enumerated()), id: \.element.id) { idx, card in
                                PremiumWalletCard(
                                    brand: card.nombre,
                                    tier: card.esCredito ? "CRÉDITO" : "DÉBITO",
                                    last4: card.ultimos4.isEmpty ? "••••" : card.ultimos4,
                                    holder: "ANDRÉS",
                                    footerRight: formatAmount(gastoParaTarjeta(card)),
                                    styleKey: card.estilo
                                )
                                .padding(.horizontal, 2)
                                .tag(idx + 1)
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .frame(height: 206)

                        // Indicador minimalista de tarjetas (píldoras)
                        HStack(spacing: 6) {
                            ForEach(0..<totalSlides, id: \.self) { idx in
                                Capsule()
                                    .fill(selectedCardSlide == idx ? Color.primary : Color.primary.opacity(0.18))
                                    .frame(width: selectedCardSlide == idx ? 20 : 6, height: 6)
                                    .animation(.spring(response: 0.3, dampingFraction: 0.78), value: selectedCardSlide)
                            }
                        }
                    }

                    // 2. BALANCE DE LA TARJETA SELECCIONADA (Limpio Titanio + Esmeralda)
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .center) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(tarjetaActivaEnCarrusel == nil ? "Gasto acumulado total" : "Gastado con \(tarjetaActivaEnCarrusel!.etiquetaCorta)")
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundColor(.secondary)
                                Text(formatAmount(totalSlideActual))
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                    .tracking(-0.7)
                            }
                            Spacer()
                            if let activeCard = tarjetaActivaEnCarrusel {
                                Button(role: .destructive) {
                                    selectedCardSlide = 0
                                    vm.removeTarjetaWallet(id: activeCard.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.secondary)
                                        .frame(width: 32, height: 32)
                                        .background(Color.primary.opacity(0.06))
                                        .clipShape(Circle())
                                }
                            } else {
                                HStack(spacing: 4) {
                                    Image(systemName: "applewatch.side.right")
                                        .symbolRenderingMode(.hierarchical)
                                    Text("WATCH & CEL")
                                }
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(FintechPalette.emeraldDeep.opacity(0.13))
                                .foregroundColor(FintechPalette.emeraldDeep)
                                .clipShape(Capsule())
                            }
                        }

                        LiquidProgressBar(
                            progress: totalSlideActual > 0 ? max(0.12, ratioUso) : 0.04,
                            colors: [FintechPalette.emeraldDeep, FintechPalette.cobaltAccent],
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

                    // 3. DUAL PILL ACTIONS (Negro Obsidiana + Cristal Blanco)
                    HStack(spacing: 12) {
                        PrimaryPillButton(title: "Nuevo pago", icon: "plus") {
                            vm.triggerHaptic(.light)
                            comercioInput = ""
                            montoInput = ""
                            categoriaSeleccionada = .comida
                            if let activeCard = tarjetaActivaEnCarrusel {
                                tarjetaSeleccionada = activeCard.etiquetaCorta
                            } else if let first = vm.misTarjetas.first {
                                tarjetaSeleccionada = first.etiquetaCorta
                            }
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

                    // 4. CATEGORÍAS CON ÍCONOS APPLE JERÁRQUICOS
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
                                .foregroundColor(FintechPalette.emeraldDeep)
                            }
                        }
                        .padding(.horizontal, 4)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(CategoriaTarjeta.allCases) { cat in
                                    let isSelected = selectedCategoryFilter == cat.rawValue
                                    let totalCat = filteredMovimientos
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
                                                RoundedRectangle(cornerRadius: 17, style: .continuous)
                                                    .fill(
                                                        isSelected
                                                            ? (colorScheme == .dark ? Color.white : FintechPalette.jetBlack)
                                                            : (colorScheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.95))
                                                    )
                                                    .frame(width: 56, height: 56)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                                                            .strokeBorder(
                                                                isSelected ? Color.clear : Color.primary.opacity(0.06),
                                                                lineWidth: 1
                                                            )
                                                    )
                                                    .shadow(color: Color.black.opacity(0.045), radius: 8, y: 4)

                                                Image(systemName: cat.sfSymbol)
                                                    .symbolRenderingMode(.hierarchical)
                                                    .font(.system(size: 20, weight: .semibold))
                                                    .foregroundStyle(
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
                                        .frame(width: 66)
                                    }
                                    .buttonStyle(LiquidScaleButtonStyle())
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    // 5. ACTIVIDAD RECIENTE CON ETIQUETA CLARA DE QUÉ TARJETA PAGÓ CADA COMPRA
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Actividad reciente")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                            Spacer()
                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                Text("Subir captura")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundColor(FintechPalette.emeraldDeep)
                            }
                        }
                        .padding(.horizontal, 4)

                        if filteredMovimientos.isEmpty {
                            VStack(spacing: 12) {
                                AppleIconBadge(
                                    symbol: "creditcard.and.123",
                                    color: FintechPalette.jetBlack,
                                    size: 54,
                                    iconSize: 22,
                                    shapeCorner: 18
                                )
                                Text(tarjetaActivaEnCarrusel == nil ? "Sin pagos registrados aún" : "Sin pagos en \(tarjetaActivaEnCarrusel!.etiquetaCorta)")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                Text("Cuando pagues con Apple Watch o celular, aquí verás exactamente con cuál tarjeta se realizó cada compra.")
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
                                        AppleIconBadge(
                                            symbol: cat.sfSymbol,
                                            color: cat.color,
                                            size: 42,
                                            iconSize: 16,
                                            shapeCorner: 14
                                        )

                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(mov.comercio)
                                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                                .lineLimit(1)

                                            // Píldora que dice exactamente QUÉ TARJETA hizo el pago
                                            HStack(spacing: 5) {
                                                HStack(spacing: 3) {
                                                    Image(systemName: "creditcard.fill")
                                                        .font(.system(size: 9, weight: .bold))
                                                    Text(mov.tarjeta)
                                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                                }
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 2.5)
                                                .background(Color.primary.opacity(0.065))
                                                .foregroundColor(.primary.opacity(0.85))
                                                .clipShape(Capsule())

                                                Text(mov.fecha)
                                                    .font(.system(size: 10, weight: .regular, design: .rounded))
                                                    .foregroundColor(.secondary)
                                                    .lineLimit(1)
                                            }
                                        }

                                        Spacer()

                                        VStack(alignment: .trailing, spacing: 4) {
                                            Text("-\(formatAmount(mov.monto))")
                                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                            HStack(spacing: 6) {
                                                Text(cat.rawValue)
                                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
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

                    // 6. BANNER ESMERALDA SUAVE PARA AUTO-REGISTRO CON DETECCIÓN DE TARJETA
                    SoftInsightBanner(
                        icon: "bolt.shield.fill",
                        title: "Aviso inteligente de tarjeta al pagar",
                        subtitle: "Te notifica qué tarjeta usaste incluso bloqueado",
                        accent: FintechPalette.emeraldDeep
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
        // MODAL AÑADIR NUEVA TARJETA A MI BILLETERA
        .sheet(isPresented: $showAddCardSheet) {
            NavigationStack {
                Form {
                    Section("Datos de tu tarjeta") {
                        TextField("Nombre (Ej: Nu Crédito, Bancolombia, Lulo)", text: $nuevaCardNombre)
                        TextField("Últimos 4 dígitos (Ej: 3712)", text: $nuevaCardUltimos4)
                            .keyboardType(.numberPad)
                        Toggle("Es tarjeta de Crédito", isOn: $nuevaCardEsCredito)
                    }

                    Section("Acabado metálico de la tarjeta") {
                        Picker("Color", selection: $nuevaCardEstilo) {
                            ForEach(estilosTarjeta, id: \.id) { est in
                                Text(est.nombre).tag(est.id)
                            }
                        }
                    }

                    Section {
                        Button("Guardar Tarjeta en mi Billetera") {
                            let cleanName = nuevaCardNombre.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !cleanName.isEmpty else { return }
                            let clean4 = String(nuevaCardUltimos4.filter { $0.isNumber }.prefix(4))
                            let card = MiTarjetaWallet(
                                nombre: cleanName,
                                marca: cleanName.lowercased(),
                                ultimos4: clean4,
                                esCredito: nuevaCardEsCredito,
                                estilo: nuevaCardEstilo
                            )
                            vm.addTarjetaWallet(card)
                            selectedCardSlide = vm.misTarjetas.count
                            showAddCardSheet = false
                        }
                        .fontWeight(.bold)
                    }
                }
                .navigationTitle("Añadir Tarjeta")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { showAddCardSheet = false }
                    }
                }
            }
            .presentationDetents([.medium])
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

                    Section("¿Con cuál de tus tarjetas pagaste?") {
                        Picker("Tarjeta", selection: $tarjetaSeleccionada) {
                            ForEach(tarjetasDisponiblesParaPago, id: \.self) { t in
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
                                    .symbolRenderingMode(.hierarchical)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(FintechPalette.emeraldDeep)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(isScanningScreenshot ? "Leyendo pagos de la imagen..." : "Elegir Captura de Pantalla de Fotos")
                                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                                    Text("Detecta comercio, valor y qué tarjeta exacta (ej. ••3712) realizó el pago.")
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
                        Text("Soporta Wallet ('Nu / Eds Coesco / COP 20,465') y Nubank incluso cortadas ('Compra aprobada por $3.9... terminada en 3712').")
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
                                        Text("💳 \(det.tarjeta) · \(cat.rawValue)")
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
        // MODAL 3: GUÍA AUTOMATIZACIÓN MULTI-TARJETA CON IPHONE BLOQUEADO
        .sheet(isPresented: $showShortcutGuideSheet) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack(spacing: 12) {
                            AppleIconBadge(
                                symbol: "applewatch.side.right",
                                color: FintechPalette.emeraldDeep,
                                size: 52,
                                iconSize: 22,
                                shapeCorner: 16
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Detección Automática de Tarjeta")
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                Text("Te avisa con cuál tarjeta pagaste al instante")
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundColor(.secondary)
                            }
                        }

                        VStack(alignment: .leading, spacing: 14) {
                            ShortcutStepRow(
                                step: "1",
                                title: "Atajos → Automatización → '+' → Transacción",
                                subtitle: "Marca TODAS tus tarjetas en Wallet (Nu, Bancolombia, Nequi, etc.) y elige 'Ejecutar inmediatamente'."
                            )
                            ShortcutStepRow(
                                step: "2",
                                title: "Agrega 'Registrar Pago con Tarjeta o Apple Watch'",
                                subtitle: "Búscala dentro de 'Mis Finanzas'. Funciona con el iPhone bloqueado sin abrir la pantalla."
                            )
                            ShortcutStepRow(
                                step: "3",
                                title: "Conecta Monto, Comercio y Tarjeta o pase",
                                subtitle: "Al pagar recibirás una alerta en tu Apple Watch y iPhone diciendo: '💳 Pagaste con Nu Débito ••3712' (o la tarjeta exacta que usaste)."
                            )
                        }
                        .padding(16)
                        .liquidGlass(cornerRadius: 22)

                        PrimaryPillButton(title: "Abrir App Atajos ahora", icon: "arrow.up.forward.app.fill") {
                            if let shortcutsURL = URL(string: "shortcuts://") {
                                UIApplication.shared.open(shortcutsURL)
                            }
                        }

                        // Diagnóstico en vivo del último evento recibido de Apple Watch / Atajos
                        VStack(alignment: .leading, spacing: 6) {
                            Text("DIAGNÓSTICO EN VIVO DE ATAJOS")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .tracking(1.0)
                                .foregroundColor(.secondary)
                            Text(UserDefaults.standard.string(forKey: RegistroPagosWalletEngine.debugLogKey) ?? "Aún no ha llegado ningún evento desde Atajos / Wallet. Verifica que tu automatización use la acción nativa 'Registrar Pago con Tarjeta o Apple Watch' de Mis Finanzas.")
                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                                .foregroundColor(.primary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(Color.primary.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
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

// MARK: - Tarjeta Virtual Metálica 3D Apple Titanium / Obsidian / Emerald / Crimson (Cero morado)
struct PremiumWalletCard: View {
    let brand: String
    let tier: String
    let last4: String
    let holder: String
    let footerRight: String
    let styleKey: String

    private var gradientColors: [Color] {
        switch styleKey {
        case "titanium":
            return [Color(hex: "#E2E8F0"), Color(hex: "#CBD5E1"), Color(hex: "#94A3B8"), Color(hex: "#CBD5E1")]
        case "emerald":
            return [Color(hex: "#065F46"), Color(hex: "#047857"), Color(hex: "#064E3B"), Color(hex: "#10B981")]
        case "crimson":
            return [Color(hex: "#991B1B"), Color(hex: "#B91C1C"), Color(hex: "#7F1D1D"), Color(hex: "#DC2626")]
        case "cobalt":
            return [Color(hex: "#0C4A6E"), Color(hex: "#0369A1"), Color(hex: "#082F49"), Color(hex: "#0284C7")]
        default: // obsidian
            return [Color(hex: "#272A34"), Color(hex: "#14161D"), Color(hex: "#0A0B0F"), Color(hex: "#1F222C")]
        }
    }

    private var isLightSurface: Bool {
        styleKey == "titanium"
    }

    private var foregroundPrimary: Color {
        isLightSurface ? Color(hex: "#0F172A") : .white
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: gradientColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Reflejo diagonal satinado metálico
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(isLightSurface ? 0.55 : 0.16),
                            Color.clear,
                            Color.black.opacity(isLightSurface ? 0.06 : 0.24),
                            Color.white.opacity(isLightSurface ? 0.35 : 0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Anillos concéntricos minimalistas
            GeometryReader { geo in
                ZStack {
                    ForEach(0..<3, id: \.self) { ring in
                        Circle()
                            .stroke(foregroundPrimary.opacity(0.11 - Double(ring) * 0.025), lineWidth: 1)
                            .frame(width: 150 + CGFloat(ring) * 34, height: 150 + CGFloat(ring) * 34)
                            .position(x: geo.size.width * 0.74, y: geo.size.height * 0.44)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    Text(brand)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .tracking(-0.6)
                        .foregroundColor(foregroundPrimary)
                        .lineLimit(1)
                    Spacer()
                    Text(tier)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(1.5)
                        .foregroundColor(foregroundPrimary.opacity(0.8))
                }

                Spacer()

                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.85), Color.white.opacity(0.42)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 38, height: 27)
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(foregroundPrimary.opacity(0.25), lineWidth: 0.8)
                        )

                    Image(systemName: "wave.3.right")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(foregroundPrimary.opacity(0.8))
                }

                Spacer()

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("••••  \(last4)")
                            .font(.system(size: 14, weight: .semibold, design: .monospaced))
                            .foregroundColor(foregroundPrimary.opacity(0.95))
                        Text(holder)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .tracking(1.2)
                            .foregroundColor(foregroundPrimary.opacity(0.70))
                    }
                    Spacer()
                    Text(footerRight)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(foregroundPrimary)
                }
            }
            .padding(22)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(isLightSurface ? 0.85 : 0.34), Color.white.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.1
                )
        )
        .shadow(
            color: Color.black.opacity(isLightSurface ? 0.10 : 0.24),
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
