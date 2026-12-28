import Testing

@testable import DrIslandCore

@Suite struct PRChangeSpokenTests {
    private func spoken(_ kind: PRChange.Kind, _ title: String, ref: String = "#12") -> String {
        PRChange(prID: "x", ref: ref, title: title, kind: kind).spoken
    }

    @Test func saysWhatHappenedAndToWhat() {
        #expect(spoken(.ciFailed, "APP-512 Simulador") == "CI falhou: #12, APP-512 Simulador")
        #expect(spoken(.jiraNew, "Validar NIF", ref: "APP-1") == "Nova task: APP-1, Validar NIF")
    }

    /// Read by VoiceOver from the mini island, which shows the name too.
    @Test func saysWhichSession() {
        #expect(spoken(.sessionWaiting, "Fix login", ref: "shop") == "Sessão à tua espera: shop, Fix login")
        #expect(spoken(.sessionDone, "Fix login", ref: "shop") == "Sessão terminada: shop, Fix login")
        #expect(spoken(.sessionFailed, "", ref: "shop") == "Sessão falhou: shop")
    }

    @Test func doesNotRepeatATitleTheMessageAlreadyHas() {
        #expect(spoken(.merged, "APP-512 Simulador") == "PR merged: #12 APP-512 Simulador")
        #expect(spoken(.jiraStatus, "Em curso", ref: "APP-1") == "APP-1 passou a «Em curso»")
        #expect(spoken(.offline, "") == "Sem ligação à internet")
    }
}
