//
//  CodyURLScope.swift
//  CodyApp
//
//  [T-ios-codyurl-cross-session-isolation] One definition of what a `cody://`
//  URL is allowed to reach, shared by the UI resolver and the WKURLSchemeHandler.
//
//  Two resolvers existed with different rules: the image/link resolver had
//  already dropped the "scan every session directory" fallback, while
//  `AIChatViewModel.resolveCodyURL` — used by the browser's `cody://` scheme
//  handler — still fell back to the frontmost session and then to every session
//  on disk. A local HTML preview (`file://` with JS enabled) could therefore
//  fetch another conversation's attachments through `cody://attachments/...`.
//
//  Everything here is pure path math: callers supply the root(s), so the rules
//  are unit-testable without the App Group container, Keychain, or WebKit.
//

import Foundation

enum CodyURLScope {

    /// Hosts served from the app-global directories (shared by all sessions).
    /// Any other host is per-session and must resolve under a session root.
    static let globalHosts: Set<String> = ["skills", "memory", "shared"]

    /// True when `candidatePath` is `rootPath` itself or a descendant of it,
    /// after standardization. This is what rejects `../` traversal and absolute
    /// paths that would otherwise escape the scoped directory.
    static func isContained(path candidatePath: String, in rootPath: String) -> Bool {
        let root = URL(fileURLWithPath: rootPath).standardizedFileURL.path
        let candidate = URL(fileURLWithPath: candidatePath).standardizedFileURL.path
        guard !root.isEmpty else { return false }
        if candidate == root { return true }
        let prefix = root.hasSuffix("/") ? root : root + "/"
        return candidate.hasPrefix(prefix)
    }

    static func isContained(_ candidate: URL, in root: URL) -> Bool {
        isContained(path: candidate.path, in: root.path)
    }

    /// A host segment is a single path component. Rejecting empty/`.`/`..`/`/`
    /// closes `cody://../...` style spellings before they ever reach a root.
    static func isSafeHostSegment(_ host: String) -> Bool {
        !host.isEmpty && host != "." && host != ".." && !host.contains("/")
    }

    /// Build `<root>/<host>/<subPath>` and reject it unless it stays inside
    /// `root`. Returns nil for an unsafe host or an escaping subpath.
    static func candidate(host: String, subPath: String, under root: URL) -> URL? {
        guard isSafeHostSegment(host) else { return nil }
        let candidate = root
            .appendingPathComponent(host, isDirectory: true)
            .appendingPathComponent(subPath)
        guard isContained(candidate, in: root) else { return nil }
        return candidate
    }

    /// First existing candidate among the decoded spellings, scoped to `root`.
    /// `fileExists` is a synchronous filesystem query — callers on the UI hot
    /// path should already be off the main thread or accept that cost.
    static func firstExisting(host: String,
                              subPaths: [String],
                              under root: URL,
                              fileManager: FileManager = .default) -> URL? {
        for subPath in subPaths {
            guard let url = candidate(host: host, subPath: subPath, under: root) else {
                continue
            }
            if fileManager.fileExists(atPath: url.path) { return url }
        }
        return nil
    }

    /// The session id owning `fileURL` when it lives under one of the
    /// per-session buckets of `base` (`<base>/<sid>/<bucket>/...`).
    /// Used by previews that only receive a file URL.
    static func sessionId(containing fileURL: URL, under base: URL) -> String? {
        let basePath = base.standardizedFileURL.path
        let filePath = fileURL.standardizedFileURL.path
        let prefix = basePath.hasSuffix("/") ? basePath : basePath + "/"
        guard filePath.hasPrefix(prefix) else { return nil }
        let relative = filePath.dropFirst(prefix.count)
        guard let sid = relative.split(separator: "/", maxSplits: 1).first else { return nil }
        let id = String(sid)
        guard isSafeHostSegment(id) else { return nil }
        return id
    }
}
