import SwiftUI
import GameCore

/// Edit the room: pick a category, then buy/equip a decoration variant.
/// The room behind reflects equips live (it reads the same store).
struct DecorationEditorView: View {
    @ObservedObject var store: ProgressStore
    var onClose: () -> Void = {}

    @State private var category: DecorationCategory = .room

    var body: some View {
        ZStack(alignment: .bottom) {
            RoomCanvasView(store: store)
                .ignoresSafeArea()
            // Top bar (lives/currency) is intentionally hidden in decorate mode.
            CloseButton(action: onClose)
                .padding(Theme.Spacing.lg)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            panel
        }
    }

    private var panel: some View {
        VStack(spacing: Theme.Spacing.md) {
            categoryTabs
            variantRow
        }
        .padding(Theme.Spacing.md)
        .background(Theme.purple.opacity(0.96), in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .stroke(Theme.purpleBorder, lineWidth: Theme.Stroke.thin)
        )
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.bottom, Theme.Spacing.xl)
    }

    private var categoryTabs: some View {
        HStack(spacing: Theme.Spacing.sm) {
            ForEach(Catalog.editableCategories, id: \.self) { cat in
                Button {
                    AudioManager.shared.play(.button)
                    category = cat
                } label: {
                    Text(label(cat))
                        .font(Theme.TextStyle.caption)
                        .foregroundStyle(category == cat ? Theme.purple : Theme.textPrimary)
                        .padding(.vertical, Theme.Spacing.xs)
                        .frame(maxWidth: .infinity)
                        .background(category == cat ? Theme.gold : Theme.surface,
                                    in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var variantRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.md) {
                // Props can be turned off; the room background is mandatory.
                if category != .room {
                    noneCell
                }
                ForEach(store.catalog.variants(for: category)) { item in
                    thumbnail(item)
                }
            }
            .padding(.horizontal, Theme.Spacing.xs)
        }
    }

    /// "Off" cell for prop categories — clears the slot.
    private var noneCell: some View {
        let isOff = store.progress.equippedDecorations[category] == nil
        return Button {
            AudioManager.shared.play(.button); HapticManager.shared.play(.button)
            store.unequipDecoration(category)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: "nosign")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 72, height: 72)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radius.sm)
                            .stroke(isOff ? Theme.selectGreen : .clear, lineWidth: Theme.Stroke.select)
                    )
                Text("None")
                    .font(Theme.TextStyle.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .buttonStyle(.plain)
    }

    private func thumbnail(_ item: DecorationItem) -> some View {
        let owned = store.isDecorationUnlocked(item.id)
        let equipped = store.progress.equippedDecorations[item.category] == item.id
        let affordable = store.canAfford(item.unlock)
        return Button {
            tap(item, owned: owned, affordable: affordable)
        } label: {
            VStack(spacing: 4) {
                Image(item.thumbnail)
                    .resizable().scaledToFit()
                    .frame(width: 72, height: 72)
                    .padding(6)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radius.sm)
                            .stroke(equipped ? Theme.selectGreen : .clear,
                                    lineWidth: Theme.Stroke.select)
                    )
                    .overlay(alignment: .topTrailing) {
                        if !owned {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(5)
                                .background(Theme.badge, in: Circle())
                                .offset(x: 4, y: -4)
                        }
                    }
                Text(priceLabel(item, owned: owned))
                    .font(Theme.TextStyle.footnote)
                    .foregroundStyle(owned ? Theme.textSecondary
                                     : (affordable ? Theme.highlight : Theme.textMuted))
            }
            .opacity(owned || affordable ? 1 : Theme.Opacity.disabled)
        }
        .buttonStyle(.plain)
        .disabled(!owned && !affordable)
    }

    private func tap(_ item: DecorationItem, owned: Bool, affordable: Bool) {
        AudioManager.shared.play(.button); HapticManager.shared.play(.button)
        if owned {
            store.equipDecoration(item)
        } else if affordable, store.unlockDecoration(item) {
            store.equipDecoration(item)
        }
    }

    private func label(_ c: DecorationCategory) -> String {
        switch c {
        case .room: return "Room"
        case .picture: return "Picture"
        case .chair: return "Chair"
        case .carpet: return "Carpet"
        }
    }

    private func priceLabel(_ item: DecorationItem, owned: Bool) -> String {
        if owned { return "Owned" }
        switch item.unlock {
        case .default: return "Free"
        case let .price(coins, gems): return gems > 0 ? "\(gems) 💎" : "\(coins) 🪙"
        case let .stars(n): return "\(n) ★"
        }
    }
}

#Preview {
    DecorationEditorView(store: ProgressStore())
}
