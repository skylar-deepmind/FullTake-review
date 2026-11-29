import SwiftUI

struct MealDetailView: View {
    let store: MealStore
    let meal: Meal

    @Environment(\.dismiss) private var dismiss
    @State private var shareImage: ShareImage?
    @State private var confirmsDeletion = false
    @State private var showsOriginal = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            header
                .padding(.horizontal, 22)
                .padding(.vertical, 8)
        }
        .background(Palette.canvas.ignoresSafeArea())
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
            MealPhotoView(asset: store.photoAsset(for: meal), maxPixels: 1440, originalOnly: showsOriginal,
                          showsAtFullHeight: meal.photoFormat != nil)
                .frame(height: meal.photoFormat == nil ? 220 : nil)
                .clipShape(.rect(cornerRadius: 20))
                .overlay(alignment: .bottomTrailing) {
                    if meal.vessel != nil {
                        Button(showsOriginal ? "看装盘" : "看原图") {
                            showsOriginal.toggle()
                        }
                        .font(.footnote.weight(.medium))
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(.regularMaterial, in: Capsule())
                        .padding(8)
                        .accessibilityIdentifier("toggle-meal-photo")
                    }
                }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    Text(meal.dateLabel)
                    Text(meal.timeLabel).monospacedDigit()
                    Text(meal.kind.title)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(meal.dateLabel)
                    Text(meal.timeLabel).monospacedDigit()
                    Text(meal.kind.title)
                }
            }
            .font(.subheadline)
            .foregroundStyle(Palette.muted)
            .accessibilityElement(children: .combine)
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
            shareImage = try ShareImage.prepare(meal: meal, original: store.photoURL(for: meal),
                                                artwork: showsOriginal ? nil : store.photoAsset(for: meal))
        } catch {
            errorMessage = "无法生成分享图片，请重试。"
        }
    }
}
