import XCTest
@testable import Core

final class RedactionEngineTests: XCTestCase {
    func test_redactsBearerTokenAndSecretAssignment() {
        let input = "Authorization: Bearer abcdefghijklmnopqrstuvwxyz123456\napi_key=sk_test_ABC123456789"

        let result = RedactionEngine().redact(text: input)

        XCTAssertTrue(result.text.contains("Bearer [REDACTED:TOKEN]"))
        XCTAssertTrue(result.text.contains("api_key=[REDACTED:SECRET]"))
        XCTAssertGreaterThanOrEqual(result.findings.count, 2)
    }

    func test_redactsPrivateKeyBlock() {
        let input = """
        -----BEGIN PRIVATE KEY-----
        SUPER_SECRET_KEY_DATA
        -----END PRIVATE KEY-----
        """

        let result = RedactionEngine().redact(text: input)

        XCTAssertEqual(result.text, "[REDACTED:PRIVATE_KEY]")
        XCTAssertTrue(result.findings.contains(where: { $0.type == "private_key" }))
    }

    func test_redactsDotEnvSensitiveLinesWhenSourceIsDotEnv() {
        let input = "PUBLIC_URL=https://example.com\nGEMINI_API_KEY=123456789\nAPP_TOKEN=abcdef"

        let result = RedactionEngine().redact(text: input, sourcePath: "/tmp/.env")

        XCTAssertTrue(result.text.contains("GEMINI_API_KEY=[REDACTED:ENV]"))
        XCTAssertTrue(result.text.contains("APP_TOKEN=[REDACTED:ENV]"))
        XCTAssertTrue(result.text.contains("PUBLIC_URL=https://example.com"))
        XCTAssertTrue(result.findings.contains(where: { $0.type == "dotenv_secret" }))
    }
}
