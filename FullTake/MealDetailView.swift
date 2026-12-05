import SwiftUI

struct MealDetailView: View {
    let store: MealStore
    let meal: Meal
    let onFollowUp: () -> Void

    @State private var saveFailed = false

    var body: some View {
        let current = store.meals.first(where: { $0.id == meal.id }) ?? meal
        VStack(spacing: 14) {
            if store.hasPlatedPhoto(for: current) {
                Text(AppLanguage.current.text(current.photoStyle.title))
                    .font(.subheadline.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                MealPhotoPager(style: Binding(get: { current.photoStyle }, set: updatePhotoStyle)) {
                    photo(current, style: .plated)
                } original: {
                    photo(current, style: .original)
                }
            } else {
                photo(current, style: .original)
            }
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(current.fullness?.title ?? AppLanguage.current.text("待补记")).font(.headline)
                    Text("\(current.kind.title) · \(current.timeLabel)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Palette.journalMuted)
                }
                Spacer()
                if let fullness = current.fullness {
                    CatArt(fullness: fullness).frame(width: 74, height: 62)
                } else {
                    Button(action: onFollowUp) {
                        JournalPaw().frame(width: 48, height: 42)
                            .frame(width: 54, height: 48)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("饭后补记，\(current.kind.title)")
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 100)
            .background(Palette.journalWash, in: RoundedRectangle(cornerRadius: 12))
            .accessibilityElement(children: .contain)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 10)
        .foregroundStyle(Palette.journalInk)
        .background(Palette.archiveCanvas.ignoresSafeArea())
        .navigationTitle(meal.monthAndDayLabel)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(Palette.archiveCanvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("meal-detail")
        .alert("照片保存失败", isPresented: $saveFailed) {
            Button("好", role: .cancel) {}
        } message: {
            Text("无法保存用餐记录，请重试。")
        }
    }

    private func photo(_ meal: Meal, style: MealPhotoStyle) -> some View {
        MealPhotoView(asset: store.photoAsset(for: meal, style: style), maxPixels: 1440, onCloth: true)
    }

    private func updatePhotoStyle(_ style: MealPhotoStyle) {
        do {
            try store.updatePhotoStyle(style, for: meal.id)
        } catch {
            saveFailed = true
        }
    }
}
