import Foundation
import ConverterCore

func testReadsSemicolonCSVWithQuotedCommaEscapedQuoteAndMultilineField() throws {
    let csv = "Nazwa;Opis;Kod\r\n\"Gdańsk\";\"linia 1\nlinia 2\";\"a\"\"b\"\r\n"
    let sheet = try CSVReader.read(data: Data(csv.utf8))

    try expect(sheet.headers == ["Nazwa", "Opis", "Kod"], "CSV headers should be parsed.")
    try expect(sheet.rows == [["Gdańsk", "linia 1\nlinia 2", "a\"b"]], "Quoted CSV fields should preserve content.")
}

func testPadsShortRowsAndReportsUnclosedQuotes() throws {
    let sheet = try CSVReader.read(data: Data("A,B,C\n1,2\n".utf8))
    try expect(sheet.rows == [["1", "2", ""]], "Short CSV rows should be padded.")

    do {
        _ = try CSVReader.read(data: Data("A,B\n\"unfinished,2".utf8))
        throw TestFailure(description: "Unclosed CSV quotes should fail.")
    } catch let error as ConverterError {
        try expect(error.localizedDescription.contains("zamykającego cudzysłowu"), "CSV error should explain the malformed quote.")
    }
}
