// Copyright (c) 2026 Steve Flinter. MIT License.

import Foundation

/// The currency aggregate values such as net worth are converted into.
///
/// Set with the `BANKTIVITY_REPORTING_CURRENCY` environment variable (an
/// ISO 4217 code such as `USD`). Unset, empty or unknown values fall back to
/// EUR, which is what aggregate amounts were always labelled with.
public enum ReportingCurrency {
    public static let defaultCode = "EUR"
    public static let environmentKey = "BANKTIVITY_REPORTING_CURRENCY"

    /// Environment variable both executables read the reporting currency from.
    public static let environmentVariable = "BANKTIVITY_REPORTING_CURRENCY"

    /// A resolved reporting currency, with a warning when the value it came
    /// from was not a known currency code and the default was used instead.
    public struct Configuration: Equatable, Sendable {
        public let code: String
        public let warning: String?
    }

    /// Whether `rawValue` names a known ISO 4217 currency, ignoring case and
    /// surrounding whitespace.
    public static func isKnown(_ rawValue: String) -> Bool {
        Locale.commonISOCurrencyCodes.contains(
            rawValue.trimmingCharacters(in: .whitespacesAndNewlines).uppercased())
    }

    /// The reporting currency for this process. An explicit value (the CLI's
    /// `--reporting-currency`) wins over `BANKTIVITY_REPORTING_CURRENCY`; with
    /// neither, or with an unknown code, the default applies.
    public static func configuration(
        explicit: String? = nil,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> Configuration {
        func given(_ value: String?) -> String? {
            guard let value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return value
        }
        let source: (name: String, value: String)
        if let value = given(explicit) {
            source = ("--reporting-currency", value)
        } else if let value = given(environment[environmentVariable]) {
            source = (environmentVariable, value)
        } else {
            return Configuration(code: defaultCode, warning: nil)
        }
        let code = resolve(source.value)
        let warning = isKnown(source.value)
            ? nil : "Warning: Unknown \(source.name) '\(source.value)'; falling back to \(code)"
        return Configuration(code: code, warning: warning)
    }

    /// Normalize and validate an optional ISO 4217 currency code.
    /// Unknown or empty values fall back to the default, EUR.
    public static func resolve(_ rawValue: String?) -> String {
        guard let code = normalized(rawValue) else { return defaultCode }
        return Locale.commonISOCurrencyCodes.contains(code) ? code : defaultCode
    }

    /// The configured code, plus a warning when a value was set but not recognised.
    public static func fromEnvironment(
        _ environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> (code: String, warning: String?) {
        let raw = environment[environmentKey]
        let code = resolve(raw)
        if let given = normalized(raw), given != code {
            return (code, "Unknown \(environmentKey) '\(raw ?? "")'; using \(code)")
        }
        return (code, nil)
    }

    private static func normalized(_ rawValue: String?) -> String? {
        guard let rawValue else { return nil }
        let code = rawValue.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return code.isEmpty ? nil : code
    }
}
