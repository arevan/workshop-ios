import SwiftUI

// MARK: - Флоу выпуска новой карты
// Модальный флоу по макетам Figma (nodes 23:39548, 23:39537):
// шаг 1 «Для кого вы хотите выпустить допкарту?» → пуш → шаг 2 «Выберите тип карты».
// Навигация нативная: sheet + NavigationStack, крестик закрывает флоу.

struct CardIssueFlowView: View {
    /// Вызывается по кнопке выпуска на шаге дизайна; передаёт имя ассета карты.
    let onIssue: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            IssueRecipientStepView(onIssue: onIssue)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .tint(.white)
                    }
                }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Шаг 1: для кого карта

private struct IssueRecipientStepView: View {
    let onIssue: (String) -> Void

    @State private var selection = 0
    @State private var showCardType = false

    var body: some View {
        IssueOptionsStep(
            title: "Для кого вы хотите\nвыпустить допкарту?",
            titleTopPadding: 2,
            options: [
                IssueOption(
                    title: "Для себя",
                    subtitle: "Например, для покупок в интернете — чтобы не переживать о безопасности"
                ),
                IssueOption(
                    title: "Для другого человека",
                    subtitle: "Сможет тратить деньги с вашего счета, а вы — получать уведомления о тратах"
                ),
            ],
            selection: $selection
        ) {
            showCardType = true
        }
        .navigationDestination(isPresented: $showCardType) {
            IssueCardTypeStepView(isForSelf: selection == 0, onIssue: onIssue)
        }
    }
}

// MARK: - Шаг 2: тип карты

private struct IssueCardTypeStepView: View {
    let isForSelf: Bool
    let onIssue: (String) -> Void

    @State private var selection = 0
    @State private var showDesign = false

    var body: some View {
        IssueOptionsStep(
            title: "Выберите тип карты",
            titleTopPadding: 8,
            options: [
                IssueOption(
                    title: "Виртуальная карта",
                    subtitle: "Можно платить онлайн, не нужна доставка. Реквизиты будут в приложении"
                ),
                IssueOption(
                    title: "Пластиковая карта",
                    subtitle: "Чтобы платить где угодно"
                ),
                IssueOption(
                    title: "Металлическая карта",
                    subtitle: "Премиальная карта для клиентов с сервисом Premium или Private"
                ),
                IssueOption(
                    title: "Стикер T-Pay",
                    subtitle: "Наклейте на телефон и сможете платить им на кассе магазина"
                ),
            ],
            selection: $selection
        ) {
            // Дизайн выбирают только для своей виртуальной или пластиковой карты.
            if isForSelf && selection < 2 {
                showDesign = true
            }
        }
        .navigationDestination(isPresented: $showDesign) {
            IssueDesignStepView(onIssue: onIssue)
        }
    }
}

// MARK: - Общий каркас шага

private struct IssueOption {
    let title: String
    let subtitle: String
}

private struct IssueOptionsStep: View {
    let title: String
    let titleTopPadding: CGFloat
    let options: [IssueOption]
    @Binding var selection: Int
    let onContinue: () -> Void

    var body: some View {
        ZStack {
            Color.tuiBackgroundBase.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .font(.system(size: 30, weight: .bold))
                        .tracking(0.36)
                        .foregroundStyle(Color.tuiTextPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, titleTopPadding)
                        .padding(.bottom, 24)

                    VStack(spacing: 24) {
                        ForEach(options.indices, id: \.self) { index in
                            IssueOptionCard(option: options[index], isSelected: selection == index) {
                                selection = index
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: onContinue) {
                    Text("Продолжить")
                        .font(.system(size: 17))
                        .tracking(-0.41)
                        .foregroundStyle(Color(hex: 0x333333))
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(
                            Color.tuiAccentYellow,
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
    }
}

// MARK: - Карточка-опция с чекбоксом

private struct IssueOptionCard: View {
    let option: IssueOption
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(option.title)
                        .font(.system(size: 20, weight: .bold))
                        .tracking(0.38)
                        .foregroundStyle(Color.tuiTextPrimary)
                    Text(option.subtitle)
                        .font(.system(size: 15))
                        .tracking(-0.24)
                        .foregroundStyle(Color.tuiTextSecondary)
                        .padding(.bottom, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                checkbox
            }
            .padding(.top, 16)
            .padding(.bottom, 16)
            .padding(.leading, 20)
            .padding(.trailing, 16)
            .background(Color.tuiElevation1)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    /// Системный чекбокс из макета: заполненный круг с галкой либо контур.
    private var checkbox: some View {
        ZStack {
            if isSelected {
                Circle()
                    .fill(Color(hex: 0x428BF9))
                Image("IcCheckIOS")
                    .foregroundStyle(.white)
            } else {
                Circle()
                    .strokeBorder(Color.white.opacity(0.3), lineWidth: 1)
            }
        }
        .frame(width: 22, height: 22)
    }
}


// MARK: - Шаг 3: выбор дизайна

private struct CardDesign: Identifiable {
    let id: Int
    let asset: String
    let name: String
    let subtitle: String
    let buttonTitle: String
    let chipIndex: Int
}

private let cardDesigns: [CardDesign] = [
    CardDesign(id: 0, asset: "CardDogBlack", name: "Собачий Black",
               subtitle: "Пес устал и желает прилечь",
               buttonTitle: "Выпустить бесплатно", chipIndex: 0),
    CardDesign(id: 1, asset: "CardDuckBlack", name: "Утиный Black",
               subtitle: "Все утки разные, найди отличия",
               buttonTitle: "Выпустить бесплатно", chipIndex: 0),
    CardDesign(id: 2, asset: "CardCatBlack", name: "Котятский Black",
               subtitle: "У котика глаза загораются при оплате",
               buttonTitle: "Выпустить за 799 ₽", chipIndex: 1),
]

private let designChips = ["Новая коллекция", "Со светодиодами", "Ностальгия", "Аромакарты"]

private struct IssueDesignStepView: View {
    let onIssue: (String) -> Void

    @State private var activeID: Int? = 0

    private var active: CardDesign { cardDesigns[activeID ?? 0] }

    var body: some View {
        ZStack {
            Color.tuiBackgroundBase.ignoresSafeArea()

            VStack(spacing: 0) {
                chipsRow
                    .padding(.top, 28)

                carousel
                    .padding(.top, 66)

                VStack(spacing: 8) {
                    Text(active.name)
                        .font(.system(size: 30, weight: .bold))
                        .tracking(0.36)
                        .foregroundStyle(Color.tuiTextPrimary)
                    Text(active.subtitle)
                        .font(.system(size: 15))
                        .tracking(-0.24)
                        .foregroundStyle(Color.tuiTextSecondary)
                }
                .multilineTextAlignment(.center)
                .padding(.top, 58)
                .padding(.horizontal, 16)

                Spacer(minLength: 16)

                pager
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                onIssue(active.asset)
            } label: {
                Text(active.buttonTitle)
                    .font(.system(size: 17))
                    .tracking(-0.41)
                    .foregroundStyle(Color.black.opacity(0.9))
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.top, 68)
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    // MARK: Чипы коллекций

    /// Лента чипов: активный подъезжает в центр экрана пружиной.
    /// Центрирование делает сам скролл — измерять чипы в @State нельзя,
    /// иначе запись геометрии снова меняет раскладку и та зацикливается.
    private var chipsRow: some View {
        GeometryReader { geo in
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(designChips.indices, id: \.self) { index in
                            chip(designChips[index], isActive: index == active.chipIndex)
                                .id(index)
                        }
                    }
                    // Запас по краям, чтобы крайние чипы доезжали до центра.
                    .padding(.horizontal, geo.size.width / 2)
                }
                .scrollDisabled(true)
                .onAppear {
                    proxy.scrollTo(active.chipIndex, anchor: .center)
                }
                .onChange(of: activeID) {
                    withAnimation(.spring(duration: 0.45)) {
                        proxy.scrollTo(active.chipIndex, anchor: .center)
                    }
                }
            }
        }
        .frame(height: 36)
    }

    private func chip(_ label: String, isActive: Bool) -> some View {
        Text(label)
            .font(.system(size: 13, weight: .semibold))
            .tracking(-0.08)
            .foregroundStyle(Color.tuiTextPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(isActive ? Color.tuiNeutral1 : .clear, in: .capsule)
            .overlay(
                Capsule().strokeBorder(isActive ? Color.tuiBorderDark : .clear, lineWidth: 1)
            )
    }

    // MARK: Карусель карт

    private var carousel: some View {
        GeometryReader { geo in
            ZStack {
                // Свечение позади активной карты
                Image(active.asset)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 315, height: 202)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .rotationEffect(.degrees(-2))
                    .blur(radius: 50)
                    .opacity(0.55)
                    .animation(.easeInOut(duration: 0.35), value: activeID)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 23) {
                        ForEach(cardDesigns) { design in
                            designCard(design)
                                .scrollTransition(.interactive) { content, phase in
                                    content.opacity(1 - 0.45 * min(abs(phase.value), 1))
                                }
                        }
                    }
                    .scrollTargetLayout()
                }
                .contentMargins(.horizontal, (geo.size.width - 295) / 2, for: .scrollContent)
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $activeID, anchor: .center)
                .scrollClipDisabled()
            }
        }
        .frame(height: 200)
    }

    private func designCard(_ design: CardDesign) -> some View {
        let isActive = design.id == (activeID ?? 0)
        return Image(design.asset)
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(width: 295, height: 189)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.tuiBorderDark, lineWidth: isActive ? 2 : 1)
            )
            .rotationEffect(.degrees(-2))
            .shadow(color: .black.opacity(0.25), radius: 24, y: 12)
            .animation(.easeInOut(duration: 0.2), value: isActive)
    }

    // MARK: Пейджер

    private var pager: some View {
        HStack(spacing: 7) {
            ForEach(cardDesigns) { design in
                Circle()
                    .fill(Color.white.opacity(design.id == (activeID ?? 0) ? 1 : 0.5))
                    .frame(width: 6, height: 6)
            }
        }
        .frame(height: 16)
        .animation(.easeInOut(duration: 0.2), value: activeID)
    }
}

#Preview {
    CardIssueFlowView { _ in }
}
