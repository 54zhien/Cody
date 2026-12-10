//
//  PsycheURLScope.swift
//  PsycheApp
//
//  [T-ios-psycheurl-cross-session-isolation] One definition of what a `psyche://`
//  URL is allowed to reach, shared by the UI resolver and the WKURLSchemeHandler.
//
//  Two resolvers existed with different rules: the image/link resolver had
//  already dropped the "scan every session directory" fallback, while
//  `AIChatViewModel.resolvePsycheURL` — used by the browser's `psyche://` scheme
//  handler — still fell back to the frontmost session and then to every session
//  on disk. A local HTML preview (`file://` with JS enabled) could therefore
//  fetch another conversation's attachments through `psyche://attachments/...`.
//
//  [T-psycheurl-symlink-scope] Containment is judged on symlink-RESOLVED paths:
//  a link inside one session must not vouch for a file in another. The helper
//  returns the resolved URL so the caller reads the same path that was
//  approved. Pure path math plus a symlink resolution — still testable without
//  the App Group container, Keychain, or WebKit.
//

import Foundation

enum PsycheURLScope {

    /// Hosts served from the app-global directories (shared by all sessions).
    /// Any other host is per-session and must resolve under a session root.
    static let globalHosts: Set<String> = ["skills", "memory", "shared"]

    /// True when `candidatePath` is `rootPath` itself or a descendant of it.
    /// Both sides are standardized AND resolved through symlinks first, so a
    /// link inside one session cannot vouch for a file in another; `../` and
    /// absolute escapes are rejected by the same prefix rule.
    static func isContained(path candidatePath: String, in rootPath: String) -> Bool {
        containedResolved(URL(fileURLWithPath: candidatePath),
                          in: URL(fileURLWithPath: rootPath)) != nil
    }

    static func isContained(_ candidate: URL, in root: URL) -> Bool {
        containedResolved(candidate, in: root) != nil
    }

    /// [T-psycheurl-symlink-scope] The one containment rule: standardize, resolve
    /// symlinks on BOTH the root and the candidate, then prefix-check. Returns
    /// the RESOLVED candidate so the caller reads exactly the path that was
    /// judged, not the unresolved spelling that may point elsewhere by the time
    /// of the read. Symlinks inside the same session keep working; a link whose
    /// target leaves `root` is rejected.
    ///
    /// Residual TOCTOU: a symlink swapped between this check and the eventual
    /// `Data(contentsOf:)` is not eliminated — the file is still opened by
    /// path, not by inode. Closing that fully needs `openat`/`O_NOFOLLOW`
    /// plumbing in the reader, which this scope helper cannot impose.
    static func containedResolved(_ candidate: URL, in root: URL) -> URL? {
        let resolvedRoot = root.standardizedFileURL.resolvingSymlinksInPath()
        let resolvedCandidate = candidate.standardizedFileURL.resolvingSymlinksInPath()
        let rootPath = resolvedRoot.standardizedFileURL.path
        let candidatePath = resolvedCandidate.standardizedFileURL.path
        guard !rootPath.isEmpty else { return nil }
        if candidatePath == rootPath { return resolvedCandidate }
        let prefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
        guard candidatePath.hasPrefix(prefix) else { return nil }
        return resolvedCandidate
    }

    /// A host segment is a single path component. Rejecting empty/`.`/`..`/`/`
    /// closes `psyche://../...` style spellings before they ever reach a root.
    static func isSafeHostSegment(_ host: String) -> Bool {
        !host.isEmpty && host != "." && host != ".." && !host.contains("/")
    }

    /// Build `<root>/<host>/<subPath>`, resolve symlinks, and return the
    /// resolved URL only when it stays inside `root`. `nil` for an unsafe host
    /// or an escaping subpath/link.
    static func candidate(host: String, subPath: String, under root: URL) -> URL? {
        guard isSafeHostSegment(host) else { return nil }
        let candidate = root
            .appendingPathComponent(host, isDirectory: true)
            .appendingPathComponent(subPath)
        return containedResolved(candidate, in: root)
    }

    /// Resolve `candidate` under `root` and return it only when the resolved
    /// path is still contained AND exists. Existence is checked on the resolved
    /// path, and the resolved URL is what the caller reads.
    static func resolvedExisting(_ candidate: URL,
                                 under root: URL,
                                 fileManager: FileManager = .default) -> URL? {
        guard let resolved = containedResolved(candidate, in: root) else { return nil }
        return fileManager.fileExists(atPath: resolved.path) ? resolved : nil
    }

    /// First existing candidate among the decoded spellings, scoped to `root`.
    /// Existence is checked on the symlink-resolved path and the resolved URL
    /// is returned, so the containment judgement and the read agree.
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
    /// Used by previews that only receive a file URL. Both sides are resolved
    /// through symlinks first, so a link into another session cannot borrow
    /// this session's id.
    static func sessionId(containing fileURL: URL, under base: URL) -> String? {
        let basePath = base.standardizedFileURL.resolvingSymlinksInPath().standardizedFileURL.path
        let filePath = fileURL.standardizedFileURL.resolvingSymlinksInPath().standardizedFileURL.path
        let prefix = basePath.hasSuffix("/") ? basePath : basePath + "/"
        guard filePath.hasPrefix(prefix) else { return nil }
        let relative = filePath.dropFirst(prefix.count)
        guard let sid = relative.split(separator: "/", maxSplits: 1).first else { return nil }
        let id = String(sid)
        guard isSafeHostSegment(id) else { return nil }
        return id
    }
}
