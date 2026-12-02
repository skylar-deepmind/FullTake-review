import SwiftUI

struct FollowUpView: View {
    let store: MealStore
    let meal: Meal

    @Environment(\.dismiss) private var dismiss
    @State private var position = Fullness.stillHungry.carouselIndex
    @State private var saveFailed = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                MealPhotoView(asset: store.photoAsset(for: meal), maxPixels: 1440, onCloth: true)
                    .aspectRatio(382.0 / 300, contentMode: .fit)
                    .background { JournalCloth(kind: meal.kind) }
                    .clipShape(.rect(cornerRadius: 18))
                HStack {
                    Text(meal.kind.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.journalInk)
                    Spacer()
                    Text(meal.timeLabel)
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(Palette.journalMuted)
                }
                .padding(.top, 12)

                FullnessCarousel(position: $position, onSave: save)
                    .padding(.top, 36)
                    .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
        }
        .background(Palette.journalCanvas.ignoresSafeArea())
        .navigationTitle("饭后补记")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(Palette.journalCanvas, for: .navigationBar)
        .alert("补记失败", isPresented: $saveFailed) {
            Button("好", role: .cancel) {}
        } message: {
            Text("无法保存用餐记录，请重试。")
        }
    }

    private func save() {
        do {
            try store.recordFullness(.atCarouselPosition(position), for: meal.id)
            Task { await MealActivityCoordinator.end(for: meal.id) }
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

struct HomeFullnessEditor: View {
    struct Selection: Identifiable {
        let first: Meal
        let others: [Meal]
        var id: Meal.ID { first.id }
    }

    let selection: Selection
    let onSave: (Meal, Fullness) throws -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var meal: Meal
    @State private var position: Int
    @State private var failed = false

    init(selection: Selection, onSave: @escaping (Meal, Fullness) throws -> Void) {
        self.selection = selection
        self.onSave = onSave
        _meal = State(initialValue: selection.first)
        _position = State(initialValue: (selection.first.fullness ?? .stillHungry).carouselIndex)
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                if selection.others.isEmpty {
                    Text(mealLabel(meal)).accessibilityAddTraits(.isHeader)
                } else {
                    Menu {
                        ForEach(selection.others + [selection.first]) { option in
                            Button {
                                meal = option
                                withAnimation(reduceMotion ? nil : FullnessCarousel.settle) {
                                    position = (option.fullness ?? .stillHungry).carouselIndex
                                }
                            } label: {
                                if option.id == meal.id {
                                    Label(mealLabel(option), systemImage: "checkmark")
                                } else {
                                    Text(mealLabel(option))
                                }
                            }
                        }
                    } label: {
                        Label(mealLabel(meal), systemImage: "chevron.down")
                    }
                    .accessibilityIdentifier("fullness-edit-meal")
                }
                Spacer()
                Button("关闭", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly)
                    .frame(width: 44, height: 44)
                    .accessibilityIdentifier("close-fullness-editor")
            }
            .font(.headline)
            FullnessCarousel(position: $position, onSave: save)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(Palette.journalInk)
        .presentationDetents([.height(330)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.journalCanvas)
        .alert("无法保存饱腹感", isPresented: $failed) {
            Button("好", role: .cancel) {}
        }
    }

    private func mealLabel(_ meal: Meal) -> String { "\(meal.kind.title) · \(meal.timeLabel)" }

    private func save() {
        do {
            try onSave(meal, .atCarouselPosition(position))
            dismiss()
        } catch {
            failed = true
        }
    }
}

struct FullnessCarousel: View {
    static let settle = Animation.spring(response: 0.34, dampingFraction: 0.86)

    @Binding var position: Int
    let onSave: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var translation: CGFloat = 0

    private var selection: Fullness { .atCarouselPosition(position) }

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 7) {
                FullnessTrack(position: position, style: .screen, drag: reduceMotion ? 0 : translation)
                    .frame(height: 172)
                Text(selection.title)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Palette.journalInk)
                    .contentTransition(reduceMotion ? .identity : .opacity)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 8)
            .overlay {
                HStack(spacing: 0) {
                    neighbor(.previous)
                    Button(action: onSave) {
                        Color.clear
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(selection.title)
                    .accessibilityHint("保存这餐的饱腹感")
                    .accessibilityIdentifier("save-selected-fullness")
                    neighbor(.next)
                }
            }
            .contentShape(Rectangle())
            .overlay {
                JournalPanRegion { translation = $0 } onEnd: { distance, cancelled in
                    let direction: Fullness.Direction? = !cancelled && abs(distance) >= 24
                        ? (distance < 0 ? .next : .previous) : nil
                    select(direction)
                }
                .allowsHitTesting(false)
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("fullness-carousel")

            HStack(spacing: 0) {
                ForEach(Fullness.allCases) { option in
                    Capsule()
                        .fill(option == selection ? Palette.journalInk : Palette.journalLine)
                        .frame(width: option == selection ? 14 : 5, height: 5)
                        .frame(width: 14)
                }
            }
            .accessibilityHidden(true)
        }
    }

    private func neighbor(_ direction: Fullness.Direction) -> some View {
        Button {
            select(direction)
        } label: {
            Image(systemName: direction == .previous ? "chevron.left" : "chevron.right")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Palette.journalInk)
                .frame(width: 44, height: 44)
                .background(Palette.surface, in: Circle())
                .frame(width: 96)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("切换到\(selection.adjacent(direction).title)")
        .accessibilityIdentifier(direction == .previous ? "fullness-previous" : "fullness-next")
    }

    private func select(_ direction: Fullness.Direction?) {
        withAnimation(reduceMotion ? nil : Self.settle) {
            position += direction?.rawValue ?? 0
            translation = 0
        }
    }
}
