import Foundation
import Security

enum KeychainTokenStore {
    private static let accessTokenAccount = "auth.token"
    private static let refreshTokenAccount = "auth.refreshToken"

    private static var service: String {
        if let bundleIdentifier = Bundle.main.bundleIdentifier, !bundleIdentifier.isEmpty {
            return "\(bundleIdentifier).session"
        }
        return "com.poolbright.app.session"
    }

    private static func baseQuery(account: String) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account
        ]
    }

    private static func readValue(account: String) -> String? {
        var query = baseQuery(account: account)
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8),
              !value.isEmpty else {
            return nil
        }

        return value
    }

    @discardableResult
    private static func saveValue(_ value: String, account: String) -> Bool {
        let data = Data(value.utf8)
        let attributes: [CFString: Any] = [
            kSecValueData: data,
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let query = baseQuery(account: account)
        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecSuccess {
            return true
        }

        if updateStatus == errSecItemNotFound {
            var addQuery = query
            attributes.forEach { key, value in
                addQuery[key] = value
            }
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            return addStatus == errSecSuccess
        }

        return false
    }

    private static func deleteValue(account: String) {
        SecItemDelete(baseQuery(account: account) as CFDictionary)
    }

    static func readToken() -> String? {
        readValue(account: accessTokenAccount)
    }

    @discardableResult
    static func saveToken(_ token: String) -> Bool {
        saveValue(token, account: accessTokenAccount)
    }

    static func deleteToken() {
        deleteValue(account: accessTokenAccount)
    }

    static func readRefreshToken() -> String? {
        readValue(account: refreshTokenAccount)
    }

    @discardableResult
    static func saveRefreshToken(_ token: String) -> Bool {
        saveValue(token, account: refreshTokenAccount)
    }

    static func deleteRefreshToken() {
        deleteValue(account: refreshTokenAccount)
    }

    static func clearSessionTokens() {
        deleteToken()
        deleteRefreshToken()
    }
}
