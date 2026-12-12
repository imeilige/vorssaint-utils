import Foundation
import Security

struct YouDaoTranslationCredentials: Codable {
    let appKey: String
    let secret: String

    private static let service = "com.vorssaint.utils.youdao-translation"
    private static let account = "nmt"

    enum KeychainError: Error {
        case status(OSStatus)
        case invalidData
    }

    private static var item: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }

    static func load() throws -> Self? {
        var query = item
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw KeychainError.status(status) }
        guard let data = result as? Data,
              let credentials = try? JSONDecoder().decode(Self.self, from: data),
              !credentials.appKey.isEmpty, !credentials.secret.isEmpty else { throw KeychainError.invalidData }
        return credentials
    }

    func save() throws {
        guard !appKey.isEmpty, !secret.isEmpty else { throw KeychainError.invalidData }
        let attributes: [String: Any] = [kSecValueData as String: try JSONEncoder().encode(self),
                                       kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        let status = SecItemUpdate(Self.item as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            let status = SecItemAdd(Self.item.merging(attributes) { _, new in new } as CFDictionary, nil)
            guard status == errSecSuccess else { throw KeychainError.status(status) }
        } else if status != errSecSuccess {
            throw KeychainError.status(status)
        }
    }

    static func delete() throws {
        let status = SecItemDelete(item as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeychainError.status(status) }
    }
}
