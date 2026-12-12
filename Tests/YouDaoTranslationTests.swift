import Foundation

enum YouDaoTranslationTests {
    static func run(_ suite: TestSuite) {
        suite.run("YouDao explicit command parsing") {
            suite.expect(YouDaoTranslationSupport.argument(for: "fy hello world") == "hello world", "explicit prefix extracts input")
            suite.expect(YouDaoTranslationSupport.argument(for: " FY  hello\nworld ") == "hello\nworld", "preserves internal whitespace")
            for query in ["fy", "fy  ", "fyi hello", "hello fy world", "hello"] {
                suite.expect(YouDaoTranslationSupport.argument(for: query) == nil, "ordinary and empty searches do not translate")
            }
        }

        suite.run("YouDao request encoding and limits") {
            let credentials = YouDaoTranslationCredentials(appKey: "test-app", secret: "test-secret")
            let request = YouDaoTranslationService.request(query: "a+b & 中文", credentials: credentials,
                                                           salt: "salt", curtime: "1700000000")
            suite.expect(request.httpMethod == "POST", "translation uses POST")
            suite.expect(request.url?.absoluteString == "https://openapi.youdao.com/api", "only the documented endpoint is used")
            suite.expect(request.timeoutInterval == 5, "request has a bounded timeout")
            var components = URLComponents()
            components.percentEncodedQuery = String(data: request.httpBody!, encoding: .utf8)
            let fields = Dictionary(uniqueKeysWithValues: components.queryItems!.map { ($0.name, $0.value ?? "") })
            suite.expect(fields["q"] == "a+b & 中文", "form encoding preserves special characters")
            suite.expect(!String(data: request.httpBody!, encoding: .utf8)!.contains("+"), "literal plus must be escaped in form bodies")
            suite.expect(fields["from"] == "auto" && fields["to"] == "auto" && fields["strict"] == "false", "uses automatic language detection")
            suite.expect(fields["appKey"] == "test-app" && fields["signType"] == "v3", "uses application credentials and v3")
            suite.expect(!fields.values.contains("test-secret"), "secret is never sent as a parameter")
            suite.expect(YouDaoTranslationSupport.validationFailure(for: String(repeating: "中", count: 5001)) == .inputTooLong, "oversized input is rejected locally")
        }

        suite.run("YouDao input truncation") {
            let long = String(repeating: "a", count: 25)
            suite.expect(YouDaoTranslationSupport.input(for: long) == "aaaaaaaaaa25aaaaaaaaaa",
                         "v3 input keeps ten leading characters, length, and ten trailing characters")
            suite.expect(YouDaoTranslationSupport.input(for: "hello") == "hello",
                         "short input is signed unchanged")
        }

        suite.run("YouDao v3 signature") {
            let signature = YouDaoTranslationSupport.signature(
                appKey: "app", query: "hello", salt: "salt", curtime: "1700000000", secret: "key")
            suite.expect(signature == "c15b62ec85545056afbe2ffb8832e4fec5728f86dd0c05693d52bd7608cfa9de",
                         "signature uses the documented SHA-256 input")
        }

        suite.run("YouDao response decoding") {
            let success = Data(#"{"errorCode":"0","translation":["你好"]}"#.utf8)
            let failure = Data(#"{"errorCode":"401","error":"invalid key"}"#.utf8)
            suite.expect(YouDaoTranslationSupport.decode(success) == .success("你好"),
                         "successful response returns the first translation")
            suite.expect(YouDaoTranslationSupport.decode(failure) == .failure(.api(code: "401")),
                         "API errors are retained as safe error categories")
            for malformed in ["{}", "not json", #"{"errorCode":"0","translation":[]}"#, #"{"errorCode":"0","translation":[" "]}"#] {
                suite.expect(YouDaoTranslationSupport.decode(Data(malformed.utf8)) == .failure(.invalidResponse), "malformed results are not answers")
            }
        }

        suite.run("YouDao runner debounce cache and session reset") {
            var requests: [String] = []
            var callbacks: [(YouDaoTranslationResult) -> Void] = []
            var cancellations = 0
            let runner = CommandBarTranslationRunner { query, completion in
                requests.append(query)
                callbacks.append(completion)
                return { cancellations += 1 }
            }
            var publications = 0
            runner.onResult = { publications += 1 }
            runner.schedule(query: "old")
            runner.schedule(query: "hello")
            RunLoop.main.run(until: Date().addingTimeInterval(0.4))
            suite.expect(requests == ["hello"], "only the last quiet query is requested")
            runner.schedule(query: "hello")
            RunLoop.main.run(until: Date().addingTimeInterval(0.4))
            suite.expect(requests.count == 1, "in-flight queries are deduplicated")
            callbacks[0](.success("你好"))
            RunLoop.main.run(until: Date().addingTimeInterval(0.02))
            suite.expect(runner.cachedResult(for: "hello") == .success("你好") && publications == 1, "result publishes and caches")
            runner.schedule(query: "discard")
            runner.schedule(query: "hello")
            RunLoop.main.run(until: Date().addingTimeInterval(0.4))
            suite.expect(requests.count == 1, "returning to cached query cancels pending work")
            runner.schedule(query: "later")
            RunLoop.main.run(until: Date().addingTimeInterval(0.4))
            runner.reset()
            callbacks.last?(.success("stale"))
            RunLoop.main.run(until: Date().addingTimeInterval(0.02))
            suite.expect(cancellations == 1, "reset cancels active requests")
            suite.expect(runner.cachedResult(for: "hello") == nil && runner.cachedResult(for: "later") == nil && publications == 1, "closed sessions cannot publish stale results")
            runner.schedule(query: "cancelled")
            runner.cancelPending()
            RunLoop.main.run(until: Date().addingTimeInterval(0.4))
            suite.expect(requests.count == 2 && !runner.isAwaiting, "leaving translation cancels the debounce")
        }

        suite.run("YouDao answer rows copy only successful translations") {
            let bar = FeatureStrings.commandBar(.zhHans)
            typealias Host = CommandBarFeatureTests.CopyAnswerHost
            Host.Pasteboard.general.accepts = true
            Host.Pasteboard.general.clearContents()
            let success = Host.translationAnswerEntry(result: .success("你好"), bar: bar, retry: {})
            suite.expect(success.isAnswer && !success.countsUsage && !success.keepsBarOpen, "successful answer follows copy-on-Return behavior")
            success.run(nil)
            suite.expect(Host.Pasteboard.general.string == "你好", "Return copies the displayed translation")
            var retries = 0
            let failure = Host.translationAnswerEntry(result: .failure(.network), bar: bar, retry: { retries += 1 })
            failure.run(nil)
            suite.expect(Host.Pasteboard.general.string == "你好" && retries == 1 && failure.keepsBarOpen, "errors retry without copying error text")
            let loading = Host.translationAnswerEntry(result: nil, bar: bar, retry: {})
            loading.run(nil)
            suite.expect(loading.keepsBarOpen && Host.Pasteboard.general.string == "你好", "Return while waiting never copies or dismisses")
        }
    }
}
