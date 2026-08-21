import Foundation

/// Minimal Claude Messages API client over URLSession.
///
/// Swift has no official Anthropic SDK, so this speaks raw HTTP against
/// `POST /v1/messages`, which is the whole API surface this app needs.
///
/// Key handling. Shipping an API key inside an app binary hands the key to
/// anyone who unzips the app, so the default configuration here points at a
/// relay you host, which holds the key and forwards the request. The direct
/// mode exists for running the demo off a laptop and is refused in release
/// builds on purpose.
struct ClaudeClient {

    struct Configuration {
        var endpoint: URL
        /// Nil when a relay is doing the authenticating.
        var apiKey: String?
        var model: String
        var maxTokens: Int
        /// `low` through `max`. Medium keeps a phone-sized wait honest while
        /// still letting the model reason about the budget arithmetic.
        var effort: String

        /// Talks to api.anthropic.com directly. Debug builds only.
        static func direct(apiKey: String) -> Configuration {
            Configuration(
                endpoint: URL(string: "https://api.anthropic.com/v1/messages")!,
                apiKey: apiKey,
                model: "claude-opus-5",
                maxTokens: 16000,
                effort: "medium"
            )
        }

        /// Talks to a relay you run, which adds the key server side.
        static func relay(_ url: URL) -> Configuration {
            Configuration(endpoint: url, apiKey: nil, model: "claude-opus-5", maxTokens: 16000, effort: "medium")
        }
    }

    enum Failure: LocalizedError {
        case notConfigured
        case http(status: Int, message: String)
        case refused(String)
        case truncated
        case noJSONInResponse
        case decoding(String)

        var errorDescription: String? {
            switch self {
            case .notConfigured:
                return "No planning service is set up yet, so the plan was built on your phone instead."
            case .http(let status, let message):
                return "The planning service answered with \(status). \(message)"
            case .refused(let explanation):
                return "The model declined this request. \(explanation)"
            case .truncated:
                return "The answer was cut off before it finished."
            case .noJSONInResponse:
                return "The answer did not contain a plan."
            case .decoding(let detail):
                return "The plan could not be read. \(detail)"
            }
        }
    }

    var configuration: Configuration
    var session: URLSession = .shared

    // MARK: Request

    /// Sends one message and decodes the reply against `schema`.
    ///
    /// `output_config.format` constrains the reply to the schema, so the first
    /// text block is guaranteed to be JSON that matches it.
    func structured<T: Decodable>(
        system: String,
        user: String,
        schema: JSONValue,
        as type: T.Type,
        decoder: JSONDecoder = ClaudeClient.snakeCaseDecoder
    ) async throws -> T {
        let body: JSONValue = .object([
            "model": .string(configuration.model),
            "max_tokens": .integer(configuration.maxTokens),
            // Adaptive thinking: the model decides how much to reason. Fitting
            // meals to a dollar figure is arithmetic worth thinking about.
            "thinking": .object(["type": .string("adaptive")]),
            "output_config": .object([
                "effort": .string(configuration.effort),
                "format": .object([
                    "type": .string("json_schema"),
                    "schema": schema
                ])
            ]),
            "system": .array([
                .object([
                    "type": .string("text"),
                    "text": .string(system),
                    // The system prompt is identical on every request, so it is
                    // worth caching. Prefixes under about 1024 tokens will not
                    // cache, which is fine: this is a hint, not a requirement.
                    "cache_control": .object(["type": .string("ephemeral")])
                ])
            ]),
            "messages": .array([
                .object([
                    "role": .string("user"),
                    "content": .string(user)
                ])
            ])
        ])

        let data = try await send(body: body)
        let response = try JSONDecoder().decode(MessagesResponse.self, from: data)

        if response.stopReason == "refusal" {
            throw Failure.refused(response.stopDetails?.explanation ?? "")
        }
        if response.stopReason == "max_tokens" {
            throw Failure.truncated
        }
        guard let text = response.content.first(where: { $0.type == "text" })?.text,
              let jsonData = text.data(using: .utf8) else {
            throw Failure.noJSONInResponse
        }
        do {
            return try decoder.decode(T.self, from: jsonData)
        } catch {
            throw Failure.decoding(String(describing: error))
        }
    }

    private func send(body: JSONValue) async throws -> Data {
        var request = URLRequest(url: configuration.endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let key = configuration.apiKey {
            request.setValue(key, forHTTPHeaderField: "x-api-key")
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        }
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw Failure.http(status: -1, message: "No HTTP response.")
        }
        guard (200..<300).contains(http.statusCode) else {
            let detail = (try? JSONDecoder().decode(APIErrorEnvelope.self, from: data))?.error.message
                ?? String(data: data, encoding: .utf8)
                ?? ""
            throw Failure.http(status: http.statusCode, message: detail)
        }
        return data
    }

    // MARK: Wire types

    struct MessagesResponse: Decodable {
        struct Block: Decodable {
            let type: String
            let text: String?
        }
        struct StopDetails: Decodable {
            let type: String?
            let category: String?
            let explanation: String?
        }
        struct Usage: Decodable {
            let inputTokens: Int?
            let outputTokens: Int?
            let cacheReadInputTokens: Int?

            private enum CodingKeys: String, CodingKey {
                case inputTokens = "input_tokens"
                case outputTokens = "output_tokens"
                case cacheReadInputTokens = "cache_read_input_tokens"
            }
        }

        let id: String?
        let model: String?
        let content: [Block]
        let stopReason: String?
        let stopDetails: StopDetails?
        let usage: Usage?

        private enum CodingKeys: String, CodingKey {
            case id, model, content, usage
            case stopReason = "stop_reason"
            case stopDetails = "stop_details"
        }
    }

    private struct APIErrorEnvelope: Decodable {
        struct Body: Decodable {
            let type: String?
            let message: String
        }
        let error: Body
    }

    static let snakeCaseDecoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()
}
