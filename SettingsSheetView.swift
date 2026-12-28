import SwiftUI

@MainActor
struct SettingsSheetView: View {
    typealias Engine = AppleTranslationEngine.Engine
    @ObservedObject private var store = SettingsStore.shared
    @ObservedObject private var engine = AppleTranslationEngine.shared
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            Form {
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
