import SwiftUI
import GameCore

/// "CHOOSE your kitten" — browse cats, unlock or select the displayed one.
struct CatSelectView: View {
    @ObservedObject var store: ProgressStore
    var onClose: () -> Void = {}

    @State private var index: Int = 0

    private var cats: [Cat] { store.catalog.cats }
    private var cat: Cat { cats[index] }
    private var owned: Bool { store.isCatUnlocked(cat.id) }
    private var active: Bool { store.progress.activeCatId == cat.id }

    var body: some View {
        ZStack {
            Theme.purple.ignoresSafeArea()
            VStack(spacing: Theme.Spacing.lg) {
                header
                Spacer()
                carousel
                Spacer()
                nameRibbon
                perkLine
                actionButton
                Spacer().frame(height: Theme.Spacing.xxl)
            }
            .padding(.horizontal, Theme.Spacing.xl)
            CloseButton(action: onClose)
                .padding(Theme.Spacing.lg)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
        .onAppear { index = cats.firstIndex { $0.id == store.progress.activeCatId } ?? 0 }
    }

    private var header: some View {
        VStack(spacing: 0) {
            Text("CHOOSE").font(Theme.TextStyle.headingSmall)
                .foregroundStyle(Theme.textSecondary)
            Text("your kitten").font(Theme.TextStyle.title)
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(.top, Theme.Spacing.xxl)
    }

    private var carousel: some View {
        HStack {
            arrow("chevron.left") { step(-1) }
            Spacer()
            Image(cat.assetName).resizable().scaledToFit()
                .frame(maxHeight: 300)
                .id(cat.id)
                .transition(.opacity)
            Spacer()
            arrow("chevron.right") { step(1) }
        }
    }

    private func arrow(_ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button(action: { AudioManager.shared.play(.button); action() }) {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
        }
        .buttonStyle(.plain)
    }

    private var nameRibbon: some View {
        Text(cat.name)
            .font(Theme.TextStyle.title)
            .foregroundStyle(Theme.textPrimary)
            .padding(.horizontal, Theme.Spacing.xxl)
            .padding(.vertical, Theme.Spacing.sm)
            .background(Theme.ribbonPink, in: Capsule())
    }

    private var perkLine: some View {
        Text(perkText)
            .font(Theme.TextStyle.caption)
            .foregroundStyle(Theme.highlight)
            .multilineTextAlignment(.center)
    }

    private var perkText: String {
        switch cat.perk {
        case let .coins(n): return "Gives \(n) coins for start game"
        case let .gems(n):  return "Gives \(n) diamond for start game"
        case let .lives(n): return "Gives +\(n) lives for start game"
        }
    }

    @ViewBuilder private var actionButton: some View {
        if active {
            Button("LET'S PLAY", action: onClose).buttonStyle(.primary(.large))
        } else if owned {
            Button("SELECT") { store.selectCat(cat.id); onClose() }
                .buttonStyle(.primary(.large))
        } else {
            Button(buyTitle) {
                if store.unlockCat(cat) { store.selectCat(cat.id); onClose() }
            }
            .buttonStyle(.primary(.large, isEnabled: store.canAfford(cat.unlock)))
            .disabled(!store.canAfford(cat.unlock))
        }
    }

    private var buyTitle: String {
        switch cat.unlock {
        case .default: return "SELECT"
        case let .price(coins, gems):
            if gems > 0 { return "BUY · \(gems) 💎" }
            return "BUY · \(coins) 🪙"
        case let .stars(n): return "UNLOCK AT \(n) ★"
        }
    }

    private func step(_ delta: Int) {
        withAnimation(.snappy) {
            index = (index + delta + cats.count) % cats.count
        }
    }
}

#Preview {
    CatSelectView(store: ProgressStore())
}
