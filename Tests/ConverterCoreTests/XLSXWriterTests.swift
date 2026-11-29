import Foundation
import ConverterCore

func testWritesReadableXLSXArchive() throws {
    let destination = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).xlsx")
    defer { try? FileManager.default.removeItem(at: destination) }

    try XLSXWriter.write(
        [WorkbookSheet(name: "Dane", headers: ["Kod", "Opis"], rows: [["=bezpieczny tekst", "A & B"]])],
        to: destination
    )

    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
    process.arguments = ["-t", destination.path]
    process.standardOutput = Pipe()
    process.standardError = Pipe()
    try process.run()
    process.waitUntilExit()
    try expect(process.terminationStatus == 0, "Generated XLSX should be a valid ZIP archive.")
}
