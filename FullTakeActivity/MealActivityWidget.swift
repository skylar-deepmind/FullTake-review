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
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 10) {
                        if !context.state.saved {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text("饭后补记")
                                    .font(.subheadline.weight(.semibold))
                                    .minimumScaleFactor(0.8)
                                Spacer(minLength: 8)
                                Text(context.attributes.timeLabel)
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .lineLimit(1)
                            .padding(.horizontal, 4)
                            .offset(y: -8)
                        }
                        MealActivityContent(context: context, inExpandedIsland: true)
                    }
                    .padding(.top, context.state.saved ? 3 : 0)
                }
            } compactLeading: {
                ActivityMealPhoto(data: context.attributes.photo)
                    .frame(width: 24, height: 24)
                    .clipShape(Circle())
                    .padding(.leading, 4)
            } compactTrailing: {
                if context.state.saved {
                    HStack(spacing: 3) {
                        Text(context.state.fullness.title)
                            .font(.system(size: 9, weight: .semibold))
                            .lineLimit(1)
                            .fixedSize()
                        CatArt(fullness: context.state.fullness)
                            .frame(width: 17, height: 23)
                    }
                    .accessibilityLabel("已补记，\(context.state.fullness.title)")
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
    var inExpandedIsland = false
    static let badgeColor = Color(red: 1, green: 0.835, blue: 0.722)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if inExpandedIsland {
                expandedContent
            } else {
                lockScreenContent
            }
        }
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: context.state.saved)
    }

    private var lockScreenContent: some View {
        HStack(spacing: 10) {
            ActivityMealPhoto(data: context.attributes.photo)
                .frame(minWidth: 54, idealWidth: 110, maxWidth: 116)
                .frame(height: 72)
            track(.liveActivity)
                .overlay {
                    if context.state.saved {
                        checkmark.offset(x: 15, y: 20)
                    } else {
                        controls(pitch: 64, hitWidth: 64)
                    }
                }
                .frame(width: 192, height: 68)
                .frame(maxWidth: .infinity)
                .layoutPriority(1)
        }
    }

    private var expandedContent: some View {
        GeometryReader { bounds in
            let width = ExpandedIslandCats.photoWidth(in: bounds.size.width)
            let height = width / 2
            let baseline = bounds.size.height / 2 + ExpandedIslandCats.baselineOffset

            ActivityMealPhoto(data: context.attributes.photo)
                .frame(width: width, height: height)
                .position(x: width / 2, y: baseline - height / 2)
        }
        .frame(height: 72)
        .overlay { expandedTrack }
    }

    private var expandedTrack: some View {
        GeometryReader { bounds in
            let centerX = ExpandedIslandCats.centerX(in: bounds.size.width)
            let centerY = bounds.size.height / 2 + ExpandedIslandCats.verticalOffset

            track(.expandedIsland)
                .overlay {
                    if context.state.saved {
                        checkmark.position(x: centerX + 15 * ExpandedIslandCats.scale, y: centerY + 20)
                    } else {
                        controls(pitch: ExpandedIslandCats.pitch, hitWidth: 72)
                            .fixedSize()
                            .position(x: centerX, y: centerY)
                    }
                }
        }
        .frame(height: ExpandedIslandCats.height)
    }

    private func track(_ style: FullnessTrack.Style) -> some View {
        FullnessTrack(position: context.state.position, style: style, showsNeighbors: !context.state.saved)
            .animation(reduceMotion ? nil : .easeOut(duration: inExpandedIsland ? 0.24 : 0.16), value: context.state.position)
            .invalidatableContent(!inExpandedIsland && !context.state.saved)
    }

    private func controls(pitch: CGFloat, hitWidth: CGFloat) -> some View {
        HStack(spacing: pitch - hitWidth) {
            side(.previous, hitWidth: hitWidth)
            Button(intent: SaveMealCatIntent(activityID: context.activityID, fullness: context.state.fullness,
                                             revision: context.state.revision)) {
                hitArea(width: hitWidth)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(context.state.fullness.title)
            .accessibilityHint("保存这餐的饱腹感")
            side(.next, hitWidth: hitWidth)
        }
        .transition(.identity)
    }

    private var checkmark: some View {
        Image(systemName: "checkmark")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(Color(red: 0.21, green: 0.13, blue: 0.1))
            .frame(width: 18, height: 18)
            .background(Self.badgeColor, in: Circle())
            .transition(.scale.combined(with: .opacity))
            .accessibilityLabel("已补记，\(context.state.fullness.title)")
    }

    private func hitArea(width: CGFloat) -> some View {
        Color.clear
            .frame(width: width, height: 68)
            .contentShape(Rectangle())
    }

    private func side(_ direction: Fullness.Direction, hitWidth: CGFloat) -> some View {
        let intent = ShiftMealCatIntent(activityID: context.activityID, direction: direction, revision: context.state.revision)
        return Button(intent: intent) { hitArea(width: hitWidth) }
            .buttonStyle(.plain)
            .accessibilityLabel("切换到\(context.state.fullness.adjacent(direction).title)")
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
