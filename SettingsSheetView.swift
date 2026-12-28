import SwiftUI

@MainActor
struct SettingsSheetView: View {
    typealias Engine = AppleTranslationEngine.Engine
    @ObservedObject private var store = SettingsStore.shared
    @ObservedObject private var engine = AppleTranslationEngine.shared
    let items: [ReadingSnapshot]
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                if !items.isEmpty {
                    Section("Текст на экране") {
                        NavigationLink("Читать перевод целиком") {
                            FullReader(items: items)
                        }
                    }
                }
                Section {
                    Toggle("Переводить посты и комментарии", isOn: $store.isAutoTranslateEnabled)
                    Toggle("Переводить заголовки", isOn: $store.translateTitles)
                    Picker("Показывать", selection: $store.isBilingualMode) {
                        Text("Только перевод").tag(false)
                        Text("Перевод и оригинал").tag(true)
                    }
                }
                Section {
                    Picker("Переводчик", selection: Binding(get: { engine.mode }, set: { engine.select($0) })) {
                        Text("Apple · быстрый").tag(Engine.standard)
                        if #available(iOS 26.4, *) {
                            Text("Apple Intelligence").tag(Engine.quality)
                        }
                        Text("Google ML Kit").tag(Engine.google)
                    }.pickerStyle(.inline)
                } header: { Text("Английский → русский") }
                footer: {
                    Text("Смена переводчика действует для новых карточек. Чтобы сравнить перевод, закрой и снова открой пост.")
                }
                Section {
                    if engine.mode == .google {
                        if engine.googleReady {
                            Label("Русская модель установлена", systemImage: "checkmark.circle")
                        } else {
                            Button("Скачать модель Google по Wi-Fi") { engine.downloadGoogle() }
                                .disabled(engine.googleBusy)
                            if engine.googleBusy { ProgressView("Загрузка модели") }
                        }
                        Text("Текст переводится на устройстве. Первичная загрузка модели требует Wi-Fi.").font(.footnote)
                    } else {
                        Text(engine.packStatus.displayTitle)
                        if engine.mode == .quality {
                            Text("Запрашивается улучшенный перевод. Если модель недоступна для этой пары языков или устройства, iOS может выбрать обычную.").font(.footnote)
                        }
                        if engine.packStatus != .installed {
                            Button("Подготовить модель Apple") { engine.requestLanguagePackDownload() }
                                .disabled(engine.isDownloadingPack)
                        }
                        if engine.isDownloadingPack { ProgressView() }
                    }
                    if let error = engine.lastErrorMessage {
                        Text(error).foregroundStyle(.red).font(.footnote)
                    }
                }
                Section {
                    Button("Очистить кеш этого переводчика", role: .destructive) { engine.clearCache() }
                }
            }
            .navigationTitle("Reddit RU · R3")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Готово", action: onClose) } }
            .task { _ = await engine.refreshPackStatus() }
        }
    }
}

import UIKit
import R3Bridge

struct ReadingSnapshot {
    let original: String
    let translated: String

    @MainActor static func capture(window: UIWindow) -> [ReadingSnapshot] {
        var rows: [(CGFloat, ReadingSnapshot)] = []
        var seen = Set<String>()
        @MainActor func walk(_ view: UIView, _ viewport: CGRect) {
            guard !view.isHidden, view.alpha > 0.01 else { return }
            let rect = view.convert(view.bounds, to: window)
            let visible = viewport.intersection(rect)
            if view.clipsToBounds && visible.isEmpty { return }
            if !visible.isEmpty, let original = RRTBGetOriginalText(view),
               let displayed = RRTBGetTranslatedText(view),
               let current = RRTBReadTextFromCustomView(view)?.trimmingCharacters(in: .whitespacesAndNewlines),
               current == displayed || current == original,
               seen.insert(original).inserted {
                let translated = displayed.components(separatedBy: "\n———\n").first ?? displayed
                rows.append((rect.minY, ReadingSnapshot(original: original, translated: translated)))
            }
            for child in view.subviews { walk(child, view.clipsToBounds ? visible : viewport) }
        }
        walk(window, window.bounds)
        return rows.sorted { $0.0 < $1.0 }.map { $0.1 }
    }
}

private struct FullReader: View {
    let items: [ReadingSnapshot]
    @State private var showOriginal = false
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                ForEach(items.indices, id: \.self) { index in
                    if index > 0 { Divider() }
                    Text(verbatim: showOriginal ? items[index].original : items[index].translated)
                        .font(.body).lineSpacing(4).textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }.padding()
        }
        .navigationTitle(showOriginal ? "Оригинал" : "Перевод")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(showOriginal ? "Перевод" : "Оригинал") { showOriginal.toggle() }
            }
        }
    }
}
