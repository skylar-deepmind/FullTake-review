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

struct HomeFullnessScrub {
    static let pitch: CGFloat = 48

    let meals: [Meal]
    let anchor: CGRect
    private(set) var mealIndex: Int
    private(set) var step = 0
    private(set) var drag: CGFloat = 0
    private(set) var hasSelected = false
    private var horizontalOrigin: CGFloat = 0

    init(meals: [Meal], anchor: CGRect) {
        self.meals = meals
        self.anchor = anchor
        mealIndex = meals.count - 1
    }

    var meal: Meal { meals[mealIndex] }
    var position: Int { (meal.fullness ?? .stillHungry).carouselIndex + step }
    var fullness: Fullness { .atCarouselPosition(position) }

    mutating func move(_ translation: CGSize) {
        let distance = translation.width - horizontalOrigin
        if !hasSelected, meals.count > 1, abs(translation.height) > abs(distance) * 1.25 {
            let rows = Int((translation.height / 42).rounded())
            let nextMeal = min(meals.count - 1, max(0, meals.count - 1 + rows))
            if nextMeal != mealIndex {
                mealIndex = nextMeal
                horizontalOrigin = translation.width
            }
            drag = 0
            return
        }

        let fraction = min(2, max(-2, -distance / Self.pitch))
        let next = Int(fraction.rounded())
        if next != step, abs(fraction - CGFloat(step)) >= 0.57 {
            step = next
            hasSelected = true
        }
        drag = (CGFloat(step) - fraction) * Self.pitch
    }
}

struct HomeFullnessPicker: View {
    let scrub: HomeFullnessScrub

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            let width = min(272, geometry.size.width - 24)
            let trackWidth = max(1, width - 20)
            let trackHeight = trackWidth / 3 * 1.05
            let trackDrag = scrub.drag / HomeFullnessScrub.pitch * (trackWidth / 3)
            let height = trackHeight + (scrub.meals.count > 1 ? 58 : 38)
            let x = min(geometry.size.width - width / 2 - 12, max(width / 2 + 12, scrub.anchor.midX))
            let halfHeight = height / 2
            let above = scrub.anchor.minY - halfHeight - 7
            let below = scrub.anchor.maxY + halfHeight + 7
            let y = above >= halfHeight + 6 ? above : min(below, geometry.size.height - halfHeight - 6)
            VStack(spacing: 3) {
                if scrub.meals.count > 1 {
                    Label("\(scrub.meal.kind.title) · \(scrub.meal.timeLabel)", systemImage: "chevron.up.chevron.down")
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .foregroundStyle(Palette.journalMuted)
                        .padding(.bottom, 3)
                }
                FullnessTrack(position: scrub.position, style: .journalPicker, drag: reduceMotion ? 0 : trackDrag)
                    .frame(width: trackWidth, height: trackHeight)
                Text(scrub.fullness.title)
                    .font(.subheadline.weight(.semibold))
                    .contentTransition(reduceMotion ? .identity : .opacity)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: scrub.fullness)
            }
            .frame(width: width, height: height)
            .background(Palette.journalCanvas, in: .rect(cornerRadius: 19))
            .overlay { RoundedRectangle(cornerRadius: 19).strokeBorder(Palette.journalWash) }
            .shadow(color: .black.opacity(0.20), radius: 10, y: 4)
            .position(x: x, y: y)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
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
