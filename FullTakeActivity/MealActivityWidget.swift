import ActivityKit
import SwiftUI
import WidgetKit

@main
struct MealActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: MealActivityAttributes.self) { context in
            VStack(alignment: .leading, spacing: 8) {
                if !context.state.saved {
                    HStack {
                        Text("饭后补记").font(.headline)
                        Spacer()
                        Text(context.attributes.timeLabel).font(.caption.monospacedDigit())
                    }
                }
                MealActivityContent(context: context)
            }
            .padding(14)
            .activityBackgroundTint(.black)
            .activitySystemActionForegroundColor(.white)
            .foregroundStyle(.white)
            .widgetURL(context.attributes.mealURL)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    if !context.state.saved {
                        Text("饭后补记")
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if !context.state.saved {
                        Text(context.attributes.timeLabel)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    MealActivityContent(context: context)
                        .padding(.top, 3)
                }
            } compactLeading: {
                ActivityMealPhoto(data: context.attributes.photo)
                    .frame(width: 24, height: 24)
                    .padding(.leading, 4)
            } compactTrailing: {
                if context.state.saved {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(MealActivityContent.badgeColor)
                        .accessibilityLabel("已补记")
                        .padding(.trailing, 4)
                } else {
                    Text("待补记")
                        .font(.system(size: 10, weight: .semibold))
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.trailing, 4)
                }
            } minimal: {
                if context.state.saved {
                    Image(systemName: "checkmark")
                        .foregroundStyle(MealActivityContent.badgeColor)
                        .accessibilityLabel("已补记")
                } else {
                    ActivityMealPhoto(data: context.attributes.photo)
                        .frame(width: 24, height: 24)
                }
            }
            .widgetURL(context.attributes.mealURL)
        }
    }
}

private struct MealActivityContent: View {
    let context: ActivityViewContext<MealActivityAttributes>
    static let badgeColor = Color(red: 1, green: 0.835, blue: 0.722)

    var body: some View {
        HStack(spacing: 10) {
            ActivityMealPhoto(data: context.attributes.photo)
                .frame(minWidth: 54, idealWidth: 110, maxWidth: 116)
                .frame(height: 72)
            HStack(spacing: 2) {
                side(.previous)
                    .opacity(context.state.saved ? 0 : 1)
                    .allowsHitTesting(!context.state.saved)
                    .accessibilityHidden(context.state.saved)
                if context.state.saved {
                    currentCat
                        .accessibilityLabel("已补记，\(context.state.fullness.title)")
                } else {
                    Button(intent: SaveMealCatIntent(activityID: context.activityID, fullness: context.state.fullness)) {
                        currentCat
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(context.state.fullness.title)
                    .accessibilityHint("保存这餐的饱腹感")
                }
                side(.next)
                    .opacity(context.state.saved ? 0 : 1)
                    .allowsHitTesting(!context.state.saved)
                    .accessibilityHidden(context.state.saved)
            }
            .frame(maxWidth: .infinity)
            .layoutPriority(1)
        }
        .frame(maxWidth: .infinity)
        .animation(.easeOut(duration: 0.22), value: context.state)
    }

    private var currentCat: some View {
        CatArt(fullness: context.state.fullness)
            .frame(width: 64, height: 51)
            .id(context.state.fullness)
            .transition(.opacity)
            .overlay(alignment: .bottomTrailing) {
                if context.state.saved {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Color(red: 0.21, green: 0.13, blue: 0.1))
                        .frame(width: 18, height: 18)
                        .background(Self.badgeColor, in: Circle())
                        .padding(.trailing, 10)
                        .padding(.bottom, 3)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(minWidth: 64, minHeight: 58)
            .contentShape(Rectangle())
    }

    private func side(_ direction: Fullness.Direction) -> some View {
        let neighbor = context.state.fullness.adjacent(direction)
        return Button(intent: ShiftMealCatIntent(activityID: context.activityID, direction: direction)) {
            CatArt(fullness: neighbor)
                .frame(width: 38, height: 32)
                .opacity(0.6)
                .id(neighbor)
                .transition(.opacity)
                .frame(width: 44, height: 58)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("切换到\(neighbor.title)")
    }
}

private struct ActivityMealPhoto: View {
    let data: Data?

    var body: some View {
        GeometryReader { proxy in
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
            } else {
                Image(systemName: "fork.knife")
                    .font(.caption)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .clipShape(.rect(cornerRadius: 10))
        .accessibilityLabel("餐照")
    }
}
