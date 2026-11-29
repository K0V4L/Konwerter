import Foundation

struct TestFailure: Error {
    let description: String
}

func expect(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw TestFailure(description: message)
    }
}

do {
    try testReadsSemicolonCSVWithQuotedCommaEscapedQuoteAndMultilineField()
    try testPadsShortRowsAndReportsUnclosedQuotes()
    try testMapsSiemecaDevicesMeasurementsAndMetadataToSheets()
    try testRejectsOtherXMLSchemas()
    try testWritesReadableXLSXArchive()
    print("All 5 converter checks passed.")
} catch let failure as TestFailure {
    fputs("Check failed: \(failure.description)\n", stderr)
    exit(1)
} catch {
    fputs("Check failed: \(error.localizedDescription)\n", stderr)
    exit(1)
}
