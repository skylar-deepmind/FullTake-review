import SwiftUI

struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(policyText)
                        .lineSpacing(4)
                        .foregroundStyle(Palette.journalInk)

                    if let url = publicURL(for: "FullTakePrivacyPolicyURL") {
                        Link("网页隐私政策", destination: localizedWebURL(url))
                    }
                    if let url = publicURL(for: "FullTakeSupportURL") {
                        Link("技术支持", destination: localizedWebURL(url))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
            }
            .background(Palette.journalCanvas.ignoresSafeArea())
            .navigationTitle("隐私政策")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private var policyText: AttributedString {
        guard let url = Bundle.main.url(forResource: "PrivacyPolicy", withExtension: "md"),
              let content = try? String(contentsOf: url, encoding: .utf8) else {
            return AttributedString(String(localized: "暂时无法读取隐私政策。"))
        }
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: content, options: options)) ?? AttributedString(content)
    }

    private func localizedWebURL(_ url: URL) -> URL {
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return url }
        components.queryItems = [URLQueryItem(name: "lang", value: Bundle.main.preferredLocalizations.first)]
        return components.url ?? url
    }

    private func publicURL(for key: String) -> URL? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String,
              let url = URL(string: value), url.scheme == "https", url.host != nil else { return nil }
        return url
    }
}
