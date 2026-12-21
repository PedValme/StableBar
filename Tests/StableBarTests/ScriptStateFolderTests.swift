import Foundation
import Testing
@testable import StableBar

@Test func scriptStateStaysInApplicationSupportOutsideTheConfigurationFolder() {
    let home = FileManager.default.homeDirectoryForCurrentUser
    #expect(ScriptStateFolder.root.path == home.appending(path: "Library/Application Support/StableBar/State").path)
}

@Test func eachConfigurationFileKeepsItsOwnScriptState() {
    let root = URL(filePath: "/tmp/State", directoryHint: .isDirectory)
    let main = ScriptStateFolder(configuration: URL(filePath: "/Users/me/.config/stablebar/config.json"), root: root)
    #expect(main.url.deletingLastPathComponent().path == root.path)
    #expect(main.url == ScriptStateFolder(configuration: URL(filePath: "/Users/me/.config/stablebar/../stablebar/config.json"), root: root).url)
    #expect(main.url != ScriptStateFolder(configuration: URL(filePath: "/tmp/scratch/config.json"), root: root).url)
}

@Test func aConfigurationReachedThroughALinkKeepsTheStateOfItsTarget() throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: directory) }
    let target = directory.appending(path: "iCloud/StableBar", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
    let link = directory.appending(path: "stablebar")
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: target)
    let root = directory.appending(path: "State", directoryHint: .isDirectory)
    // At the first launch, the bar has yet to create its configuration file.
    let atFirstLaunch = ScriptStateFolder(configuration: link.appending(path: "config.json"), root: root).url
    try Data("{}".utf8).write(to: target.appending(path: "config.json"))
    #expect(atFirstLaunch == ScriptStateFolder(configuration: link.appending(path: "config.json"), root: root).url)
    #expect(ScriptStateFolder(configuration: link.appending(path: "config.json"), root: root).url
        == ScriptStateFolder(configuration: target.appending(path: "config.json"), root: root).url)
}

@Test func theScriptStateFolderIsCreatedForItsUserAlone() throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: directory) }
    let folder = ScriptStateFolder(configuration: directory.appending(path: "config.json"), root: directory.appending(path: "State"))
    try folder.create()
    let attributes = try FileManager.default.attributesOfItem(atPath: folder.url.path)
    #expect(attributes[.type] as? FileAttributeType == .typeDirectory)
    #expect((attributes[.posixPermissions] as? NSNumber)?.intValue == 0o700)
    // A folder that's already there is fine.
    try folder.create()
}
