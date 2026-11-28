import SwiftUI

struct MealDetailView: View {
    let store: MealStore
    let meal: Meal

    @Environment(\.dismiss) private var dismiss
    @State private var kind: MealKind
    @State private var fullness: Fullness?
    @State private var shareImage: ShareImage?
    @State private var confirmsDeletion = false
    @State private var errorMessage: String?

    init(store: MealStore, meal: Meal) {
        self.store = store
        self.meal = meal
        _kind = State(initialValue: meal.kind)
        _fullness = State(initialValue: meal.fullness)
    }

    private var canSave: Bool {
        fullness != nil && (meal.fullness != fullness || meal.kind != kind)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                fullnessPicker
                kindPicker
            }
            .padding(.horizontal, 22)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .background(Palette.canvas.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) { saveBar }
        .navigationTitle(meal.fullness?.title ?? "待补记")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(Palette.canvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(action: share) {
                    Label("分享", systemImage: "square.and.arrow.up")
                }
                .accessibilityIdentifier("share-meal")
                Button(role: .destructive) {
                    confirmsDeletion = true
                } label: {
                    Label("删除", systemImage: "trash")
                }
                .accessibilityIdentifier("delete-meal")
            }
        }
        .sheet(item: $shareImage) { item in
            SystemShareSheet(item: item)
        }
        .confirmationDialog("删除这餐？", isPresented: $confirmsDeletion, titleVisibility: .visible) {
            Button("删除这餐", role: .destructive, action: delete)
        } message: {
            Text("照片和用餐记录将一并删除。")
        }
        .alert("操作失败", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("好", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 9) {
            MealPhotoView(url: store.photoURL(for: meal), maxPixels: 1440)
                .frame(height: 220)
                .clipShape(.rect(cornerRadius: 20))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    Text(meal.dateLabel)
                    Text(meal.timeLabel).monospacedDigit()
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(meal.dateLabel)
                    Text(meal.timeLabel).monospacedDigit()
                }
            }
            .font(.subheadline)
            .foregroundStyle(Palette.muted)
            .accessibilityElement(children: .combine)
        }
    }

    private var fullnessPicker: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("饱腹感")
                .font(.headline)
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { fullnessOptions }
                VStack(spacing: 8) { fullnessOptions }
            }
        }
    }

    private var fullnessOptions: some View {
        ForEach(Fullness.allCases) { value in
            choice(value.title, id: "fullness-\(value.rawValue)", selected: fullness == value) {
                fullness = value
            } art: {
                CatArt(fullness: value)
                    .frame(height: 65)
            }
        }
    }

    private var kindPicker: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("餐别")
                .font(.headline)
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { kindOptions }
                VStack(spacing: 8) { kindOptions }
            }
        }
    }

    private var kindOptions: some View {
        ForEach(MealKind.allCases) { value in
            choice(value.title, id: "kind-\(value.rawValue)", selected: kind == value) {
                kind = value
            } art: {
                Image(systemName: value.symbol)
                    .font(.title3)
                    .frame(height: 25)
                    .accessibilityHidden(true)
            }
        }
    }

    private func choice<Art: View>(
        _ title: String, id: String, selected: Bool,
        action: @escaping () -> Void, @ViewBuilder art: () -> Art
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                art()
                Text(title)
                    .font(.subheadline.weight(selected ? .bold : .medium))
                    .fixedSize(horizontal: true, vertical: false)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
            .foregroundStyle(selected ? Palette.accent : Palette.ink)
            .background(selected ? Palette.blush : Palette.surface, in: .rect(cornerRadius: 15))
            .overlay {
                RoundedRectangle(cornerRadius: 15)
                    .strokeBorder(selected ? Palette.accent : Palette.line, lineWidth: selected ? 2 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private var saveBar: some View {
        Button(action: save) {
            Text("保存记录")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
        }
        .buttonStyle(PrimaryButtonStyle())
        .disabled(!canSave)
        .accessibilityIdentifier("save-meal")
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 4)
        .background(Palette.canvas.ignoresSafeArea(edges: .bottom))
    }

    private func save() {
        guard let fullness else { return }
        do {
            try store.update(meal.id, fullness: fullness, kind: kind)
            Task { await MealActivityCoordinator.end(for: meal.id) }
        } catch {
            errorMessage = "无法保存用餐记录，请重试。"
        }
    }

    private func delete() {
        do {
            try store.delete(meal.id)
            Task { await MealActivityCoordinator.end(for: meal.id) }
            dismiss()
        } catch {
            errorMessage = "无法删除用餐记录，请重试。"
        }
    }

    private func share() {
        do {
            shareImage = try ShareImage.prepare(meal: meal, original: store.photoURL(for: meal))
        } catch {
            errorMessage = "无法生成分享图片，请重试。"
        }
    }
}
