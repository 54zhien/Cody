#!/usr/bin/env swift
// [T-ios-codyurl-cross-session-isolation] A local HTML preview must only be
// able to read files from the conversation that owns it.
//
// Before: WebPreviewSheet registered the process-wide `cody://` handler and
// set `allowUniversalAccessFromFileURLs`, so JS in a previewed file could
// fetch any other session's attachments. The handler called
// `resolveCodyURL(url)` with no session, which fell back to the frontmost
// session and then scanned EVERY session directory.
//
// Fix: each WebViewHolder / browser tab builds a handler bound to its session;
// `resolveCodyURL` requires explicit scope flags and rejects any candidate
// outside the root (which is what stops `../`). The universal file-access
// preference is gone; same-directory relative assets still load because
// `loadFileRequest` is scoped with `allowingReadAccessTo:`.
//
// Run: swift CodyURLScopeTests.swift
import Foundation

var failures = 0
func check(_ label: String, _ actual: Bool, _ expected: Bool = true) {
    if actual == expected { print("  ✅ \(label)") }
    else { print("  ❌ \(label) — expected \(expected), got \(actual)"); failures += 1 }
}

let repo = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
func read(_ rel: String) -> String {
    (try? String(contentsOf: repo.appendingPathComponent(rel), encoding: .utf8)) ?? ""
}

// MARK: - 1. containment (ported from CodyURLScope.isContained)
print("▶️  1. containment rejects traversal and absolute escapes")
func isContained(path candidatePath: String, in rootPath: String) -> Bool {
    let root = URL(fileURLWithPath: rootPath).standardizedFileURL.path
    let candidate = URL(fileURLWithPath: candidatePath).standardizedFileURL.path
    guard !root.isEmpty else { return false }
    if candidate == root { return true }
    let prefix = root.hasSuffix("/") ? root : root + "/"
    return candidate.hasPrefix(prefix)
}
let sessionRoot = "/var/mobile/Containers/Data/Application/X/Library/CodyChat/cody/SESSION-A"
check("own file", isContained(path: sessionRoot + "/attachments/a.png", in: sessionRoot))
check("nested own file", isContained(path: sessionRoot + "/workspace/deep/x.html", in: sessionRoot))
check("the root itself", isContained(path: sessionRoot, in: sessionRoot))
check("traversal out is rejected",
      !isContained(path: sessionRoot + "/../SESSION-B/attachments/a.png", in: sessionRoot))
check("plain traversal is rejected",
      !isContained(path: sessionRoot + "/../../etc/passwd", in: sessionRoot))
check("sibling session is rejected",
      !isContained(path: "/var/mobile/Containers/Data/Application/X/Library/CodyChat/cody/SESSION-B/attachments/a.png",
                   in: sessionRoot))
check("name-prefix sibling is rejected", !isContained(path: sessionRoot + "-evil/x", in: sessionRoot))

print("\n▶️  2. host segment rules (ported from isSafeHostSegment)")
func isSafeHostSegment(_ host: String) -> Bool {
    !host.isEmpty && host != "." && host != ".." && !host.contains("/")
}
check("attachments ok", isSafeHostSegment("attachments"))
check("empty rejected", !isSafeHostSegment(""))
check("dot rejected", !isSafeHostSegment("."))
check("dot-dot rejected", !isSafeHostSegment(".."))
check("slash rejected", !isSafeHostSegment("a/b"))

// MARK: - 3. wiring in the shipping source
print("\n▶️  3. handler is session-bound and has no cross-session fallback")
let scope = read("src/ios/Agent/Chat/CodyURLScope.swift")
check("shared scope helper exists", scope.contains("enum CodyURLScope"))
check("global hosts are an explicit whitelist",
      scope.contains("static let globalHosts: Set<String> = [\"skills\", \"memory\", \"shared\"]"))
check("containment is standardized-path based",
      scope.contains("URL(fileURLWithPath: candidatePath).standardizedFileURL.path")
      && scope.contains("URL(fileURLWithPath: rootPath).standardizedFileURL.path"))

let manager = read("src/ios/Agent/Chat/AIChatViewModel+RequestBudget.swift")
check("resolveCodyURL takes explicit scope flags",
      manager.contains("allowActiveSessionFallback: Bool = true")
      && manager.contains("allowGlobalDirs: Bool = true")
      && manager.contains("allowCrossSessionFallback: Bool = false"))
check("cross-session scan is opt-in only",
      manager.contains("if allowCrossSessionFallback,"))
check("every session candidate is containment-checked",
      manager.contains("CodyURLScope.firstExisting(host: host, subPaths: subPaths, under: sessionRoot)"))

let browser = read("src/ios/Agent/BrowserUse/BrowserUseManager.swift")
check("handler carries a session scope", browser.contains("var sessionId: String?"))
check("handler resolves with strict flags",
      browser.contains("sessionId: sessionId,")
      && browser.contains("allowActiveSessionFallback: false")
      && browser.contains("allowGlobalDirs: false")
      && browser.contains("allowCrossSessionFallback: false"))
check("no process-wide shared handler remains",
      !read("src/ios/Views/Chat/WebPreviewSheet.swift").contains("sharedCodySchemeHandler")
      && !browser.contains("sharedCodySchemeHandler"))

let preview = read("src/ios/Views/Chat/WebPreviewSheet.swift")
check("universal file access is no longer enabled",
      !preview.contains("allowUniversalAccessFromFileURLs"))
check("same-directory file access remains for relative assets",
      preview.contains("allowFileAccessFromFileURLs"))
check("read access stays scoped to the file's directory",
      preview.contains("allowingReadAccessTo: readAccess"))
check("preview holder binds a session",
      preview.contains("WebViewHolder(url: url, localFile: localFile, sessionId: sessionId)"))

print("")
if failures == 0 { print("✅ ALL PASSED") } else { print("❌ \(failures) FAILURE(S)") }
exit(failures == 0 ? 0 : 1)
