import Testing
@testable import RedditRuCore
@Test func leadingLink() {
    let url = "https://example.org/test?a=5&b=3"
    let body = url + "\n\nFirst paragraph here.\n\nSecond paragraph."
    let parts = Segments(body)
    #expect(TranslationFilter.shouldTranslate(body, source: .richBody))
    #expect(!TranslationFilter.shouldTranslate(url, source: .richBody))
    #expect(parts.requests == ["First paragraph here.", "Second paragraph."])
    #expect(parts.joined(["First paragraph here.":"Первый абзац."]) == url + "\n\nПервый абзац.\n\nSecond paragraph.")
}
@Test func longAndRepeated() {
    let body = String(repeating: "word 👋   ", count: 1200) + "\r\n\r\nA reply.  https://example.com  A reply."
    let parts = Segments(body)
    #expect(parts.joined([:]) == body)
    #expect(parts.requests.allSatisfy { $0.count <= 750 })
    #expect(parts.joined(["A reply.":"Ответ."]).hasSuffix("Ответ.  https://example.com  Ответ."))
}
@Test func taggedTitle() {
    let title = "[Team][Normal][NA]Moonrise Harbor | Friendly team for casual players | Game Club"
    #expect(TranslationFilter.shouldTranslate(title, source: .label))
    let plan = Segments(title)
    #expect(plan.requests == ["Moonrise Harbor", "Friendly team for casual players", "Game Club"])
    let value = plan.joined(["Friendly team for casual players":"Гильдия для новичков"])
    #expect(value == "[Team][Normal][NA]Moonrise Harbor | Гильдия для новичков | Game Club")
}
