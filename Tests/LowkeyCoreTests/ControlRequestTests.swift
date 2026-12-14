import Foundation
import Testing
import LowkeyCore

@Suite struct ControlRequestTests {
    @Test(arguments: ["open", "hide", "toggle"]) func roundTrip(_ command: String) throws {
        let request = try #require(ControlRequest(["HA-1", command]))
        let decoded = try #require(ControlRequest(payload: request.payload))
        #expect(decoded.command == request.command)
        #expect(decoded.alias == "HA-1")
    }

    @Test func portNameKeepsTheV1Format() {
        #expect(ControlRequest.portName(pid: 4242) == "io.bobuk.lowkey.control.v1.4242")
    }

    @Test func pdfRoundTrip() throws {
        let request = try #require(ControlRequest(["HA", "save-pdf", "/tmp/Full page.pdf"]))
        #expect(request.command.isPDFExport)
        #expect(ControlRequest(payload: request.payload)?.command == request.command)
        for args in [[], ["relative.pdf"], ["/tmp/page.txt"], ["/tmp/page.pdf", "extra"], ["/tmp/bad\0.pdf"]] {
            #expect(ControlRequest(["HA", "save-pdf"] + args) == nil)
        }
    }

    @Test func uploadRoundTrip() throws {
        let file = Data([0, 255, 10, 0])
        let request = try #require(ControlRequest(alias: "HA", filename: "Файл 1.pdf", bytes: file))
        #expect(ControlRequest(payload: request.payload)?.command == .upload(name: "Файл 1.pdf", bytes: file))
        #expect(ControlRequest(payload: Data("upload HA /tmp/private.pdf".utf8)) == nil)
        #expect(ControlRequest(alias: "HA", filename: "../test.pdf", bytes: file) == nil)
        #expect(ControlRequest(["HA", "click", "Обновить"])?.command == .click("Обновить"))
    }

    @Test func backgroundScriptingRoundTrip() throws {
        let openBg = try #require(ControlRequest(["olx", "open-bg"]))
        #expect(openBg.command.launchesApp)
        #expect(ControlRequest(payload: openBg.payload)?.command == openBg.command)

        let goto = try #require(ControlRequest(["default", "goto", "https://www.olx.kz/favorites/"]))
        #expect(goto.command.launchesApp)
        #expect(ControlRequest(payload: goto.payload)?.command == goto.command)
        #expect(ControlRequest(["default", "goto", "javascript:alert(1)"]) == nil)
        #expect(ControlRequest(["default", "goto", "file:///etc/passwd"]) == nil)
        #expect(ControlRequest(["default", "goto"]) == nil)

        let eval = try #require(ControlRequest(["default", "eval", "document.title"]))
        #expect(eval.command.isEval)
        #expect(!eval.command.launchesApp)
        #expect(ControlRequest(payload: eval.payload)?.command == eval.command)
        #expect(ControlRequest(["default", "eval", "   "]) == nil)

        for verb in ["url", "reload"] {
            let req = try #require(ControlRequest(["default", verb]))
            #expect(!req.command.launchesApp)
            #expect(ControlRequest(payload: req.payload)?.command == req.command)
            #expect(ControlRequest(["default", verb, "extra"]) == nil)
        }
    }

    @Test(arguments: ["toggle", "toggle *", "open https://example.org", "reload HA", "open HA extra", "toggle HA\n"])
    func rejectsInvalidInput(_ text: String) {
        #expect(ControlRequest(payload: Data(text.utf8)) == nil)
    }
}
