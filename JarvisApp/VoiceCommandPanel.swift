import SwiftUI

struct VoiceCommandPanel: View {
    @EnvironmentObject private var store: TransactionStore
    @EnvironmentObject private var weather: WeatherViewModel
    @EnvironmentObject private var news: NewsViewModel

    @Binding var selectedTab: AppTab
    @Binding var selectedNewsCategory: NewsCategory

    @StateObject private var speech = SpeechManager()
    @State private var inputText = ""
    @State private var responseText: String?
    @AppStorage("voice.speechEnabled") private var speechEnabled = true

    private let examples = [
        "コンビニで850円使った",
        "残高教えて",
        "今日の支払いは？",
        "天気教えて",
        "ゲームのニュース開いて"
    ]

    var body: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    HUDSectionTitle(title: "音声指示", systemImage: "mic.fill")
                    Toggle("読み上げ", isOn: $speechEnabled)
                        .font(.caption)
                        .foregroundStyle(HUDTheme.textSecondary)
                        .tint(HUDTheme.accent)
                        .fixedSize()
                }

                HStack(spacing: 12) {
                    Button {
                        toggleVoice()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(speech.isListening ? Color.red.opacity(0.85) : HUDTheme.accent.opacity(0.22))
                                .frame(width: 56, height: 56)
                            Circle()
                                .stroke(speech.isListening ? Color.red : HUDTheme.accent, lineWidth: 1.5)
                                .frame(width: 56, height: 56)
                            Image(systemName: speech.isListening ? "stop.fill" : "mic.fill")
                                .font(.title3)
                                .foregroundStyle(.white)
                        }
                    }
                    .accessibilityLabel(speech.isListening ? "音声入力を停止して実行" : "音声入力を開始")

                    VStack(alignment: .leading, spacing: 3) {
                        Text(speech.isListening ? "聞き取り中… もう一度押すと実行します" : "マイクを押して話しかけてください")
                            .font(.subheadline)
                            .foregroundStyle(HUDTheme.textPrimary)
                        if !speech.transcript.isEmpty {
                            Text(speech.transcript)
                                .font(.caption)
                                .foregroundStyle(HUDTheme.textSecondary)
                        }
                    }
                    Spacer()
                }

                if let errorMessage = speech.errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }

                HStack(spacing: 8) {
                    TextField("文字でも指示できます", text: $inputText)
                        .textFieldStyle(.plain)
                        .foregroundStyle(HUDTheme.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .submitLabel(.send)
                        .onSubmit { runCommand(inputText) }

                    Button("実行") {
                        runCommand(inputText)
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(HUDTheme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(examples, id: \.self) { example in
                            Button(example) {
                                runCommand(example)
                            }
                            .font(.caption)
                            .foregroundStyle(HUDTheme.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .overlay(
                                Capsule().stroke(HUDTheme.accentDim, lineWidth: 1)
                            )
                        }
                    }
                }

                if let responseText {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "waveform")
                            .foregroundStyle(HUDTheme.accent)
                            .padding(.top, 2)
                        Text(responseText)
                            .font(.subheadline)
                            .foregroundStyle(HUDTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func toggleVoice() {
        if speech.isListening {
            let heard = speech.transcript
            speech.stopListening()
            if !heard.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                runCommand(heard)
            } else {
                responseText = "聞き取れませんでした。もう一度お試しください。"
            }
        } else {
            responseText = nil
            speech.startListening()
        }
    }

    private func runCommand(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let processor = CommandProcessor(store: store, weather: weather)
        let result = processor.process(trimmed)
        responseText = result.response
        inputText = ""

        if let category = result.newsCategory {
            selectedNewsCategory = category
            Task { await news.loadIfNeeded(category) }
        }
        if let tab = result.tabToOpen {
            selectedTab = tab
        }
        if speechEnabled {
            speech.speak(result.response)
        }
    }
}
