import CryptoKit
import Foundation

enum YouDaoTranslationFailure: Equatable {
    case credentialsMissing
    case api(code: String)
    case invalidResponse
    case network
    case timedOut
    case inputTooLong
    case credentialsUnavailable

    var message: String {
        switch self {
        case .credentialsMissing: return "请先配置有道翻译凭据"
        case .api(let code): return "有道翻译失败（错误码 \(code)）"
        case .invalidResponse: return "有道翻译返回了无效结果"
        case .network: return "有道翻译网络请求失败"
        case .timedOut: return "有道翻译请求超时"
        case .inputTooLong: return "翻译文本不能超过 5000 字符"
        case .credentialsUnavailable: return "无法读取有道翻译凭据，请检查钥匙串访问权限"
        }
    }
}

enum YouDaoTranslationResult: Equatable {
    case success(String)
    case failure(YouDaoTranslationFailure)

}

enum YouDaoTranslationSupport {
    static let commandName = "fy"

    static func argument(for query: String) -> String? {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let boundary = trimmed.firstIndex(where: \.isWhitespace),
              trimmed[..<boundary].caseInsensitiveCompare(commandName) == .orderedSame else { return nil }
        let argument = trimmed[boundary...].trimmingCharacters(in: .whitespacesAndNewlines)
        return argument.isEmpty ? nil : argument
    }

    static func validationFailure(for query: String) -> YouDaoTranslationFailure? {
        query.unicodeScalars.count > 5000 ? .inputTooLong : nil
    }

    static func input(for query: String) -> String {
        let scalars = query.unicodeScalars
        guard scalars.count > 20 else { return query }
        return String(scalars.prefix(10)) + String(scalars.count) + String(scalars.suffix(10))
    }

    static func signature(appKey: String, query: String, salt: String,
                          curtime: String, secret: String) -> String {
        let payload = appKey + input(for: query) + salt + curtime + secret
        return SHA256.hash(data: Data(payload.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }

    static func decode(_ data: Data) -> YouDaoTranslationResult {
        guard let response = try? JSONDecoder().decode(Response.self, from: data) else {
            return .failure(.invalidResponse)
        }
        guard response.errorCode == "0" else {
            return .failure(.api(code: response.errorCode))
        }
        guard let translation = response.translation?.first,
              !translation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return .failure(.invalidResponse)
        }
        return .success(translation)
    }

    private struct Response: Decodable {
        let errorCode: String
        let translation: [String]?
    }
}
