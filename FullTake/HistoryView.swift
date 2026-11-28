import SwiftUI

struct HistoryView: View {
    let store: MealStore

    @State private var showsCamera = false
    @State private var saveFailed = false
    @State private var unsavedPhoto: CapturedPhoto?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                Text("FullTake")
                    .font(.system(.largeTitle, design: .serif, weight: .bold))
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 22)
                    .padding(.top, 12)
                    .padding(.bottom, 20)

                if store.loadFailed {
                    ContentUnavailableView {
                        Label("无法读取记录", systemImage: "exclamationmark.circle")
                    } actions: {
                        Button("重试") { store.reload() }
                            .buttonStyle(.bordered)
                    }
                } else if store.meals.isEmpty {
                    emptyState
                } else {
                    history
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Palette.canvas.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) { cameraBar }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Meal.ID.self) { id in
                if let meal = store.meals.first(where: { $0.id == id }) {
                    MealDetailView(store: store, meal: meal)
                }
            }
            .fullScreenCover(isPresented: $showsCamera, onDismiss: {
                saveFailed = unsavedPhoto != nil
            }) {
                CameraScreen { photo in
                    save(photo)
                    showsCamera = false
                }
            }
            .alert("照片保存失败", isPresented: $saveFailed) {
                Button("重试") {
                    if let unsavedPhoto { save(unsavedPhoto) }
                }
                Button("放弃照片", role: .cancel) { unsavedPhoto = nil }
            } message: {
                Text("这张餐照还未保存到本机。")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            CatArt(fullness: .stillHungry)
                .frame(width: 176, height: 140)
                .background {
                    Circle()
                        .fill(Palette.blush)
                        .frame(width: 152, height: 152)
                }
                .padding(.vertical, 12)
            Text("还没有用餐记录")
                .font(.title3.bold())
                .foregroundStyle(Palette.ink)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 20)
    }

    private var history: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(store.meals.enumerated()), id: \.element.id) { index, meal in
                        if index == 0 || store.meals[index - 1].dateLabel != meal.dateLabel {
                            Text(meal.dateLabel)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Palette.muted)
                                .accessibilityAddTraits(.isHeader)
                                .padding(.top, index == 0 ? 0 : 10)
                        }
                        NavigationLink(value: meal.id) {
                            MealRow(meal: meal, url: store.photoURL(for: meal))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("meal-\(meal.shareDateLabel)-\(meal.kind.rawValue)")
                        .id(meal.id)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 14)
            }
            .onChange(of: store.meals.last?.id, initial: true) { _, newest in
                if let newest { proxy.scrollTo(newest, anchor: .bottom) }
            }
        }
    }

    private var cameraBar: some View {
        VStack(spacing: 0) {
            Button {
                showsCamera = true
            } label: {
                Label("拍一餐", systemImage: "camera.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(store.loadFailed)
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 4)
        .background(Palette.canvas.ignoresSafeArea(edges: .bottom))
    }

    private func save(_ photo: CapturedPhoto) {
        do {
            try store.add(photo)
            unsavedPhoto = nil
        } catch {
            unsavedPhoto = photo
            if !showsCamera { saveFailed = true }
        }
    }
}

private struct MealRow: View {
    let meal: Meal
    let url: URL

    @ScaledMetric(relativeTo: .body) private var thumbnailWidth = 88

    var body: some View {
        HStack(spacing: 13) {
            MealPhotoView(url: url, maxPixels: 440)
                .frame(width: min(thumbnailWidth, 104), height: 72)
                .clipShape(.rect(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 7) {
                Label(meal.kind.title, systemImage: meal.kind.symbol)
                    .font(.headline)
                    .foregroundStyle(Palette.ink)
                Text(meal.timeLabel)
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(Palette.muted)
            }
            Spacer(minLength: 0)
            VStack(spacing: 1) {
                if let fullness = meal.fullness {
                    CatArt(fullness: fullness)
                        .frame(width: 45, height: 33)
                }
                Text(meal.fullness?.title ?? "待补记")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.accent)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(Palette.blush, in: .rect(cornerRadius: 11))
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.muted)
                .accessibilityHidden(true)
        }
        .padding(9)
        .padding(.trailing, 4)
        .background(Palette.surface, in: .rect(cornerRadius: 18))
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(Palette.line) }
        .contentShape(.rect(cornerRadius: 18))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(meal.dateLabel)，\(meal.timeLabel)，\(meal.kind.title)，\(meal.fullness?.title ?? "待补记")")
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isEnabled ? .white : Palette.muted)
            .background(isEnabled ? Palette.button : Palette.blush, in: .rect(cornerRadius: 17))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}
