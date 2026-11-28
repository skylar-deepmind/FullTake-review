import SwiftUI

struct FollowUpView: View {
    let store: MealStore
    let meal: Meal
    let onDetail: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selected: Fullness
    @State private var saveFailed = false

    init(store: MealStore, meal: Meal, onDetail: @escaping () -> Void) {
        self.store = store
        self.meal = meal
        self.onDetail = onDetail
        _selected = State(initialValue: meal.fullness ?? .stillHungry)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                MealPhotoView(url: store.photoURL(for: meal), maxPixels: 1440)
                    .aspectRatio(382.0 / 282, contentMode: .fit)
                    .clipShape(.rect(cornerRadius: 24))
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

                FullnessCarousel(selection: $selected, onSave: save)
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
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onDetail) {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("用餐详情")
                .accessibilityIdentifier("open-meal-detail")
            }
        }
        .alert("补记失败", isPresented: $saveFailed) {
            Button("好", role: .cancel) {}
        } message: {
            Text("无法保存用餐记录，请重试。")
        }
    }

    private func save() {
        do {
            try store.update(meal.id, fullness: selected)
            Task { await MealActivityCoordinator.end(for: meal.id) }
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

private struct FullnessCarousel: View {
    @Binding var selection: Fullness
    let onSave: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState private var translation: CGFloat = 0

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 6) {
                neighbor(.previous)
                Button(action: onSave) {
                    VStack(spacing: 7) {
                        CatArt(fullness: selection)
                            .frame(height: 112)
                        Text(selection.title)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(Palette.journalInk)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                    .id(selection)
                    .transition(.opacity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(selection.title)
                .accessibilityHint("保存这餐的饱腹感")
                .accessibilityIdentifier("save-selected-fullness")
                neighbor(.next)
            }
            .offset(x: translation * 0.22)
            .contentShape(Rectangle())
            .highPriorityGesture(
                DragGesture(minimumDistance: 16)
                    .updating($translation) { gesture, state, _ in
                        if abs(gesture.translation.width) > abs(gesture.translation.height) {
                            state = gesture.translation.width
                        }
                    }
                    .onEnded { gesture in
                        let width = gesture.predictedEndTranslation.width
                        guard abs(width) > abs(gesture.predictedEndTranslation.height),
                              abs(width) >= 28 else { return }
                        select(width < 0 ? .next : .previous)
                    }
            )
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("fullness-carousel")

            HStack(spacing: 6) {
                ForEach(Fullness.allCases) { option in
                    Capsule()
                        .fill(option == selection ? Palette.journalInk : Palette.journalLine)
                        .frame(width: option == selection ? 14 : 5, height: 5)
                }
            }
            .accessibilityHidden(true)
        }
    }

    private func neighbor(_ direction: Fullness.Direction) -> some View {
        let option = selection.adjacent(direction)
        return Button {
            select(direction)
        } label: {
            CatArt(fullness: option)
                .frame(height: 56)
                .opacity(0.43)
                .frame(width: 74, height: 76)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("切换到\(option.title)")
        .accessibilityIdentifier(direction == .previous ? "fullness-previous" : "fullness-next")
    }

    private func select(_ direction: Fullness.Direction) {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
            selection = selection.adjacent(direction)
        }
    }
}
