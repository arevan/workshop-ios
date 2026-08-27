import SwiftUI

// MARK: - Кейс «Выпуск новой карты»
// Экран дебетового счёта по макету Figma (node 23:35675).
// Таб-бар и навигация — нативные (TabView / NavigationStack).

struct CardIssueView: View {
    var body: some View {
        TabView {
            Tab("Главная", systemImage: "diamond.fill") {
                AccountView()
            }
            Tab("Платежи", systemImage: "circle.fill") {
                Color.tuiBackgroundBase.ignoresSafeArea()
            }
            Tab("Город", systemImage: "triangle.fill") {
                Color.tuiBackgroundBase.ignoresSafeArea()
            }
            Tab("Чат", systemImage: "seal.fill") {
                Color.tuiBackgroundBase.ignoresSafeArea()
            }
            Tab("Витрина", systemImage: "square.fill") {
                Color.tuiBackgroundBase.ignoresSafeArea()
            }
        }
        .tint(Color(hex: 0x0088FF))
    }
}

// MARK: - Экран счёта

struct AccountView: View {
    private struct IssuedCard: Identifiable {
        let id = UUID()
        let asset: String
    }

    @State private var isIssuingCard = false
    @State private var issuedCards: [IssuedCard] = []

    var body: some View {
        ZStack {
            Color.tuiBackgroundBase.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    cardSlider
                        .padding(.top, 24)
                        .padding(.bottom, 32)

                    accountHeader
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)

                    actionPanel

                    VStack(spacing: 20) {
                        cashbackCard
                        operationsCard
                        detailsCard
                    }
                    .padding(.top, 20)
                    .padding(.bottom, 32)
                }
            }
        }
        .sheet(isPresented: $isIssuingCard) {
            CardIssueFlowView { asset in
                withAnimation(.spring(duration: 0.5)) {
                    issuedCards.append(IssuedCard(asset: asset))
                }
                isIssuingCard = false
            }
        }
    }

    // MARK: Лента карт

    private var cardSlider: some View {
        GeometryReader { geo in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 32) {
                    blackCard
                    ForEach(issuedCards) { card in
                        issuedCard(card.asset)
                    }
                    addCardPlaceholder
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, (geo.size.width - 242) / 2, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
        }
        .frame(height: 152)
    }

    private var blackCard: some View {
        Image("AccountCardBlack")
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(width: 242, height: 152)
            .overlay(
                LinearGradient(
                    colors: [Color(hex: 0x797979, alpha: 0.1), Color(hex: 0xA1A1A1, alpha: 0.1)],
                    startPoint: .bottomTrailing,
                    endPoint: .topLeading
                )
                .blendMode(.luminosity)
            )
            .overlay(alignment: .bottomTrailing) {
                Image("LogoMir")
                    .padding(.trailing, 15)
                    .padding(.bottom, 13)
            }
            .overlay(alignment: .bottomLeading) {
                Text("•1234")
                    .font(.system(size: 13, weight: .semibold))
                    .tracking(-0.08)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 28)
                    .background(Color.white.opacity(0.15), in: .capsule)
                    .padding(.leading, 11)
                    .padding(.bottom, 11)
            }
            .compositingGroup()
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.tuiBorderDark, lineWidth: 1)
            )
    }

    /// Выпущенная в этом сеансе допкарта.
    private func issuedCard(_ asset: String) -> some View {
        Image(asset)
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(width: 242, height: 152)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.tuiBorderDark, lineWidth: 1)
            )
    }

    /// Контурная карта с плюсом — открывает флоу выпуска новой карты.
    private var addCardPlaceholder: some View {
        Button {
            isIssuingCard = true
        } label: {
            addCardPlaceholderLabel
        }
        .buttonStyle(.plain)
    }

    private var addCardPlaceholderLabel: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(Color.tuiNeutral1)
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.tuiBorderNormal, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            )
            .overlay {
                VStack(spacing: 12) {
                    Image("IcPlus")
                        .resizable()
                        .frame(width: 18, height: 18)
                        .foregroundStyle(Color.tuiTextSecondary)
                        .frame(width: 24, height: 24)
                    Text("Добавить карту или счет")
                        .font(.system(size: 15))
                        .tracking(-0.24)
                        .foregroundStyle(Color.tuiTextSecondary)
                        .multilineTextAlignment(.center)
                        .frame(width: 113)
                }
            }
            .frame(width: 242, height: 152)
    }

    // MARK: Заголовок счёта

    private var accountHeader: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Text("Счет Black")
                    .font(.system(size: 17, weight: .semibold))
                    .tracking(-0.41)
                    .foregroundStyle(Color.tuiTextPrimary)
                Image("IcPencil")
                    .foregroundStyle(Color.tuiTextPrimary)
                    .frame(width: 16, height: 16)
                    .background(Color.tuiNeutral2, in: .circle)
                    .padding(4)
            }
            .padding(.leading, 12)

            Text("18 123,45 ₽")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .tracking(0.357)
                .foregroundStyle(Color.tuiTextPrimary)
        }
    }

    // MARK: Панель действий

    private var actionPanel: some View {
        HStack(spacing: 12) {
            actionItem(label: "Пополнить") {
                Image("IcPlus")
                    .resizable()
                    .frame(width: 21, height: 21)
            }
            actionItem(label: "Оплатить") {
                Image("IcQrScan")
            }
            actionItem(label: "Перевести") {
                Image("IcArrowRight")
            }
        }
        .padding(.top, 28)
        .padding(.bottom, 8)
        .padding(.horizontal, 12)
        .frame(height: 116)
    }

    private func actionItem(label: String, @ViewBuilder icon: () -> some View) -> some View {
        VStack(spacing: 8) {
            Circle()
                .fill(Color.tuiNeutral1)
                .overlay(Circle().strokeBorder(Color.tuiBorderDark, lineWidth: 1))
                .overlay(icon().foregroundStyle(Color.tuiTextPrimary))
                .frame(width: 56, height: 56)
            Text(label)
                .font(.system(size: 13))
                .tracking(-0.08)
                .foregroundStyle(Color.tuiTextPrimary)
        }
        .frame(width: 85)
    }

    // MARK: Кэшбэк

    private var cashbackCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 16) {
                Text("Кэшбэк в январе")
                    .font(.system(size: 20, weight: .bold))
                    .tracking(0.38)
                    .foregroundStyle(Color.tuiTextPrimary)
                Spacer()
                Text("Все")
                    .font(.system(size: 17))
                    .tracking(-0.41)
                    .foregroundStyle(Color.tuiTextAction)
            }
            .padding(.top, 16)
            .padding(.bottom, 12)
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 6) {
                    cashbackItem(icon: "IcShoppingBag", color: Color(hex: 0x7965D8),
                                 label: "Все покупки", percent: "1%", badge: .plain)
                    cashbackItem(icon: "IcRoller", color: Color(hex: 0x60C366),
                                 label: "Дом\nи ремонт", percent: "5%", badge: .plain)
                    cashbackItem(icon: "IcRestaurants", color: Color(hex: 0xFF9423),
                                 label: "Рестораны", percent: "5%", badge: .plain)
                    cashbackItem(icon: "IcFlower", color: Color(hex: 0xFF6BDA),
                                 label: "Цветы", percent: "10%", badge: .plain)
                    cashbackItem(icon: "IcTaxi", color: Color(hex: 0xFFCD33),
                                 label: "Такси", percent: "5%", badge: .whiteRingChecked)
                }
                .padding(.horizontal, 8)
            }
        }
        .padding(.bottom, 20)
        .padding(.horizontal, 5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.tuiElevation1)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 16)
    }

    private enum CashbackBadgeStyle {
        case plain, whiteRingChecked
    }

    private func cashbackItem(icon: String, color: Color, label: String,
                              percent: String, badge: CashbackBadgeStyle) -> some View {
        VStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 56, height: 56)
                .overlay(
                    Image(icon)
                        .resizable()
                        .frame(width: 34, height: 34)
                )
                .overlay(alignment: .topTrailing) {
                    percentBadge(percent, style: badge)
                }
                .overlay(alignment: .bottomTrailing) {
                    if case .whiteRingChecked = badge {
                        Circle()
                            .fill(Color.tuiTextAction)
                            .frame(width: 16, height: 16)
                            .overlay(Circle().strokeBorder(.white, lineWidth: 1))
                            .overlay(
                                Image("IcCheckSmall")
                                    .resizable()
                                    .frame(width: 11, height: 7.6)
                                    .foregroundStyle(.white)
                            )
                    }
                }
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(Color.tuiTextPrimary)
                .multilineTextAlignment(.center)
        }
        .frame(width: 72)
    }

    private func percentBadge(_ text: String, style: CashbackBadgeStyle) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .tracking(-0.1)
            .foregroundStyle(style == .whiteRingChecked ? Color.tuiTextPrimary : Color(hex: 0x333333))
            .padding(.horizontal, 4)
            .padding(.vertical, 1.5)
            .frame(minWidth: 16, minHeight: 16)
            .background(Color.tuiAccentYellow, in: .capsule)
            .overlay(
                Capsule().strokeBorder(
                    style == .whiteRingChecked ? Color.white : Color.tuiBorderOpaque,
                    lineWidth: 1
                )
            )
    }

    // MARK: Операции

    private var operationsCard: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Операции")
                    .font(.system(size: 20, weight: .bold))
                    .tracking(0.38)
                    .foregroundStyle(Color.tuiTextPrimary)
                Text("Траты в марте 26 257 ₽")
                    .font(.system(size: 15))
                    .tracking(-0.24)
                    .foregroundStyle(Color.tuiTextSecondary)
                    .padding(.bottom, 2)
            }
            Spacer()
            HStack(alignment: .bottom, spacing: 6) {
                diagramBar(icon: "IcGasStation", background: Color(hex: 0x197FC8, alpha: 0.08), topPadding: 4)
                diagramBar(icon: "IcRollerColored", background: Color(hex: 0x6ACB91, alpha: 0.15), topPadding: 16)
                diagramBar(icon: "IcForkKnife", background: Color(hex: 0xEF73A7, alpha: 0.1), topPadding: 28)
            }
        }
        .padding(.top, 16)
        .padding(.bottom, 16)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.tuiElevation1)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 16)
    }

    private func diagramBar(icon: String, background: Color, topPadding: CGFloat) -> some View {
        Image(icon)
            .padding(.top, topPadding)
            .padding([.horizontal, .bottom], 4)
            .background(background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    // MARK: Детали

    private var detailsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Детали")
                .font(.system(size: 20, weight: .bold))
                .tracking(0.38)
                .foregroundStyle(Color.tuiTextPrimary)
                .padding(.top, 16)
                .padding(.bottom, 12)
                .padding(.horizontal, 20)

            VStack(spacing: 0) {
                detailCell("Реквизиты счета")
                detailCell("Тариф")
                detailCell("Выписка по счету")
                detailCell("Заказать справку")
                detailCell("Заблокировать карту", color: .tuiTextNegative)
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.tuiElevation1)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 16)
    }

    private func detailCell(_ title: String, color: Color = .tuiTextPrimary) -> some View {
        HStack(spacing: 16) {
            Text(title)
                .font(.system(size: 17))
                .tracking(-0.41)
                .foregroundStyle(color)
            Spacer()
            Image("IcChevronRight")
                .foregroundStyle(Color.tuiTextTertiary)
        }
        .frame(height: 56)
        .padding(.horizontal, 16)
    }
}

// MARK: - Палитра из макета

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }

    static let tuiBackgroundBase = Color.black
    static let tuiElevation1 = Color(hex: 0x1C1C1E)
    static let tuiTextPrimary = Color(hex: 0xF6F7F8)
    static let tuiTextSecondary = Color(hex: 0x9299A2)
    static let tuiTextTertiary = Color.white.opacity(0.3)
    static let tuiTextAction = Color(hex: 0x66A3FF)
    static let tuiTextNegative = Color(hex: 0xFF4D4D)
    static let tuiAccentYellow = Color(hex: 0xFFDD2D)
    static let tuiBorderDark = Color.white.opacity(0.1)
    static let tuiBorderNormal = Color.white.opacity(0.19)
    static let tuiBorderOpaque = Color(hex: 0x303030)
    static let tuiNeutral1 = Color.white.opacity(0.1)
    static let tuiNeutral2 = Color.white.opacity(0.15)
}

#Preview {
    NavigationStack {
        CardIssueView()
    }
    .preferredColorScheme(.dark)
}
