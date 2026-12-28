#!/usr/bin/env swift
import Foundation

let root = repositoryRoot()
let path = "scripts/config.swift"

func imageTag(_ key: String, matching pattern: String) throws -> String {
    let image = try requireCommand("swift", [path, key], currentDirectory: root)
        .stdout.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let colon = image.lastIndex(of: ":") else {
        throw ScriptError("Missing tag for \(key)")
    }
    let tag = String(image[image.index(after: colon)...])
    guard tag.range(of: pattern, options: .regularExpression) != nil else {
        throw ScriptError("Invalid tag for \(key): \(tag)")
    }
    return tag
}

do {
    let subject: String
    switch scriptArguments() {
    case ["--github-pages-image"]:
        let tag = try imageTag("github-pages-image", matching: #"^[0-9]+$"#)
        subject = "bump ProjectConfig.githubPagesImage to Docker Hub tag \(tag)"
    case ["--markdownlint-cli2-image"]:
        let tag = try imageTag("markdownlint-cli2-image", matching: #"^v[0-9]+(\.[0-9]+)*$"#)
        subject = "sync ProjectConfig.markdownlintCLI2Image with markdownlint-cli2-action (\(tag.dropFirst()))"
    default:
        throw ScriptError("usage: commit-and-push.swift --github-pages-image|--markdownlint-cli2-image")
    }
    let message = "chore(deps): \(subject)"

    let configuredName = try runCommand(
        "git",
        ["config", "user.name", "github-actions[bot]"],
        currentDirectory: root,
        inheritIO: true
    )
    guard configuredName.status == 0 else {
        throw ScriptError("git config user.name failed with exit status \(configuredName.status)")
    }
    let configuredEmail = try runCommand(
        "git",
        ["config", "user.email", "41898282+github-actions[bot]@users.noreply.github.com"],
        currentDirectory: root,
        inheritIO: true
    )
    guard configuredEmail.status == 0 else {
        throw ScriptError("git config user.email failed with exit status \(configuredEmail.status)")
    }
    let add = try runCommand("git", ["add", path], currentDirectory: root)
    guard add.status == 0 else {
        throw ScriptError(add.stderr.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    // git diff --quiet returns 0 when no staged change and 1 when a change is
    // present.  Treating only those two statuses specially preserves the
    // former shell branch while still surfacing real git errors.
    let staged = try runCommand(
        "git",
        ["diff", "--cached", "--quiet"],
        currentDirectory: root
    )
    if staged.status == 0 {
        print("No change to commit.")
        exit(0)
    }
    guard staged.status == 1 else {
        throw ScriptError(staged.stderr.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    let commit = try runCommand("git", ["commit", "-m", message], currentDirectory: root, inheritIO: true)
    guard commit.status == 0 else {
        throw ScriptError("git commit failed with exit status \(commit.status)")
    }
    let push = try runCommand("git", ["push"], currentDirectory: root, inheritIO: true)
    guard push.status == 0 else {
        throw ScriptError("git push failed with exit status \(push.status)")
    }
} catch {
    fputs("\(error)\n", stderr)
    exit(1)
}
