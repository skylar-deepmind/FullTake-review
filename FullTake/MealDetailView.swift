import SwiftUI

struct MealDetailView: View {
    let store: MealStore
    let meal: Meal
    let onFollowUp: () -> Void

    @State private var showsOriginal = false

    private var dayTitle: String {
        meal.capturedAt.formatted(Date.VerbatimFormatStyle(
            format: "\(month: .defaultDigits)月\(day: .defaultDigits)日",
            locale: Locale(identifier: "zh_CN"), timeZone: meal.captureTimeZone, calendar: Calendar(identifier: .gregorian)
        ))
    }

    var body: some View {
        VStack(spacing: 14) {
            MealPhotoView(asset: store.photoAsset(for: meal), maxPixels: 1440, originalOnly: showsOriginal, onCloth: true)
                .overlay(alignment: .bottomTrailing) {
                    if meal.vessel != nil {
                        Button(showsOriginal ? "看装盘" : "看原图") { showsOriginal.toggle() }
                            .font(.footnote.weight(.medium))
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .background(.regularMaterial, in: Capsule())
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("toggle-meal-photo")
                    }
                }
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(meal.fullness?.title ?? "待补记").font(.headline)
                    Text("\(meal.kind.title) · \(meal.timeLabel)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Palette.journalMuted)
                }
                Spacer()
                if let fullness = meal.fullness {
                    CatArt(fullness: fullness).frame(width: 74, height: 62)
                } else {
                    Button(action: onFollowUp) {
                        JournalPaw().frame(width: 48, height: 42)
                            .frame(width: 54, height: 48)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("饭后补记，\(meal.kind.title)")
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
        .navigationTitle(dayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(Palette.archiveCanvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .accessibilityIdentifier("meal-detail")
    }
}
