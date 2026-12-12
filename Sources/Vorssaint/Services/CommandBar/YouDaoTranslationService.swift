import Foundation

final class YouDaoTranslationService {
    private let session: URLSession
    private let credentials: () throws -> YouDaoTranslationCredentials?

    init(session: URLSession = URLSession(configuration: .ephemeral),
         credentials: @escaping () throws -> YouDaoTranslationCredentials? = YouDaoTranslationCredentials.load) {
        self.session = session
        self.credentials = credentials
    }

    static func request(query: String, credentials: YouDaoTranslationCredentials,
                        salt: String, curtime: String) -> URLRequest {
        var form = URLComponents()
        form.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "from", value: "auto"),
            URLQueryItem(name: "to", value: "auto"),
            URLQueryItem(name: "strict", value: "false"),
            URLQueryItem(name: "appKey", value: credentials.appKey),
            URLQueryItem(name: "salt", value: salt),
            URLQueryItem(name: "curtime", value: curtime),
            URLQueryItem(name: "signType", value: "v3"),
            URLQueryItem(name: "sign", value: YouDaoTranslationSupport.signature(
                appKey: credentials.appKey, query: query, salt: salt, curtime: curtime, secret: credentials.secret))
        ]
        var request = URLRequest(url: URL(string: "https://openapi.youdao.com/api")!, timeoutInterval: 5)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = form.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        return request
    }

    @discardableResult
    func translate(_ query: String, completion: @escaping (YouDaoTranslationResult) -> Void) -> () -> Void {
        if let failure = YouDaoTranslationSupport.validationFailure(for: query) {
            completion(.failure(failure))
            return {}
        }
        let loaded: YouDaoTranslationCredentials?
        do { loaded = try credentials() }
        catch {
            completion(.failure(.credentialsUnavailable))
            return {}
        }
        guard let loaded else {
            completion(.failure(.credentialsMissing))
            return {}
        }
        let request = Self.request(query: query, credentials: loaded, salt: UUID().uuidString,
                                   curtime: String(Int(Date().timeIntervalSince1970)))
        let task = session.dataTask(with: request) { data, response, error in
            if let error {
                completion(.failure((error as? URLError)?.code == .timedOut ? .timedOut : .network))
            } else if let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode), let data {
                completion(YouDaoTranslationSupport.decode(data))
            } else {
                completion(.failure(.invalidResponse))
            }
        }
        task.resume()
        return { task.cancel() }
    }
}
