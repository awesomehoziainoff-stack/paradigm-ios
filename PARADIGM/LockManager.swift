import Foundation
import Security
import CryptoKit
import SwiftUI

final class LockManager: ObservableObject {
    @Published private(set) var isEnabled: Bool
    @Published private(set) var isLocked: Bool

    private let defaults = UserDefaults.standard
    private let enabledKey = "paradigm.pin.enabled"
    private let saltKey = "paradigm.pin.salt"
    private let hashKey = "paradigm.pin.hash"

    init() {
        let enabled = UserDefaults.standard.bool(forKey: enabledKey)
            && UserDefaults.standard.string(forKey: saltKey) != nil
            && UserDefaults.standard.string(forKey: hashKey) != nil
        isEnabled = enabled
        isLocked = enabled
    }

    func setPin(_ pin: String) -> Bool {
        guard pin.count == 4, pin.allSatisfy({ $0.isNumber }) else { return false }
        var bytes = [UInt8](repeating: 0, count: 16)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        let salt = Data(bytes)
        let hash = derive(pin: pin, salt: salt)
        defaults.set(true, forKey: enabledKey)
        defaults.set(salt.base64EncodedString(), forKey: saltKey)
        defaults.set(hash.base64EncodedString(), forKey: hashKey)
        isEnabled = true
        isLocked = false
        return true
    }

    func verify(_ pin: String) -> Bool {
        guard isEnabled,
              let saltString = defaults.string(forKey: saltKey),
              let hashString = defaults.string(forKey: hashKey),
              let salt = Data(base64Encoded: saltString),
              let expected = Data(base64Encoded: hashString) else { return false }
        return derive(pin: pin, salt: salt) == expected
    }

    func unlock(_ pin: String) -> Bool {
        guard verify(pin) else { return false }
        isLocked = false
        return true
    }

    func disable(pin: String) -> Bool {
        guard verify(pin) else { return false }
        defaults.removeObject(forKey: enabledKey)
        defaults.removeObject(forKey: saltKey)
        defaults.removeObject(forKey: hashKey)
        isEnabled = false
        isLocked = false
        return true
    }

    func changePin(current: String, newPin: String) -> Bool {
        guard verify(current), newPin.count == 4, newPin.allSatisfy({ $0.isNumber }) else {
            return false
        }
        return setPin(newPin)
    }

    func lockNow() {
        if isEnabled { isLocked = true }
    }

    private func derive(pin: String, salt: Data) -> Data {
        let input = Data(pin.utf8) + salt
        return Data(SHA256.hash(data: input))
    }
}
