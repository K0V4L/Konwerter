import Foundation

public enum CSVReader {
    public static func read(data: Data) throws -> WorkbookSheet {
        let text = try decode(data)
        let delimiter = detectDelimiter(in: text)
        let records = try parse(text, delimiter: delimiter)
        guard let header = records.first, !header.isEmpty else {
            throw ConverterError.invalidCSV("plik jest pusty.")
        }

        let width = records.map(\.count).max() ?? header.count
        let headers = header + (header.count < width ? (header.count..<width).map { "Kolumna \($0 + 1)" } : [])
        let rows = records.dropFirst().map { row in
            row + Array(repeating: "", count: max(0, width - row.count))
        }
        return WorkbookSheet(name: "Dane", headers: headers, rows: rows)
    }

    private static func decode(_ data: Data) throws -> String {
        if data.starts(with: [0xEF, 0xBB, 0xBF]) {
            return String(decoding: data.dropFirst(3), as: UTF8.self)
        }
        if data.starts(with: [0xFF, 0xFE]), let text = String(data: data.dropFirst(2), encoding: .utf16LittleEndian) {
            return text
        }
        if data.starts(with: [0xFE, 0xFF]), let text = String(data: data.dropFirst(2), encoding: .utf16BigEndian) {
            return text
        }
        if let text = String(data: data, encoding: .utf8) {
            return text
        }
        if let text = String(data: data, encoding: .windowsCP1252) {
            return text
        }
        throw ConverterError.invalidCSV("nieobsługiwane kodowanie znaków.")
    }

    private static func detectDelimiter(in text: String) -> Character {
        var counts: [Character: Int] = [",": 0, ";": 0, "\t": 0]
        var quoted = false
        let characters = Array(text)
        var index = 0
        while index < characters.count {
            let character = characters[index]
            if character == "\"" {
                if quoted, index + 1 < characters.count, characters[index + 1] == "\"" {
                    index += 1
                } else {
                    quoted.toggle()
                }
            } else if isLineBreak(character) {
                if !quoted { break }
            } else if !quoted, counts[character] != nil {
                counts[character, default: 0] += 1
            }
            index += 1
        }
        return [",", ";", "\t"].max { counts[$0, default: 0] < counts[$1, default: 0] } ?? ","
    }

    private static func parse(_ text: String, delimiter: Character) throws -> [[String]] {
        let characters = Array(text)
        var records: [[String]] = []
        var row: [String] = []
        var field = ""
        var quoted = false
        var quoteClosed = false
        var index = 0

        func appendRecord() {
            row.append(field)
            if !(row.count == 1 && row[0].isEmpty) {
                records.append(row)
            }
            row = []
            field = ""
            quoteClosed = false
        }

        while index < characters.count {
            let character = characters[index]
            if quoted {
                if character == "\"" {
                    if index + 1 < characters.count, characters[index + 1] == "\"" {
                        field.append("\"")
                        index += 1
                    } else {
                        quoted = false
                        quoteClosed = true
                    }
                } else if character == "\r" || character == "\r\n" {
                    field.append("\n")
                } else {
                    field.append(character)
                }
            } else if quoteClosed {
                if character == delimiter {
                    row.append(field)
                    field = ""
                    quoteClosed = false
                } else if isLineBreak(character) {
                    appendRecord()
                } else if character != " " && character != "\t" {
                    throw ConverterError.invalidCSV("nieoczekiwany znak po zamknięciu cudzysłowu.")
                }
            } else if character == delimiter {
                row.append(field)
                field = ""
            } else if isLineBreak(character) {
                appendRecord()
            } else if character == "\"" {
                guard field.isEmpty else {
                    throw ConverterError.invalidCSV("cudzysłów występuje w niecytowanym polu.")
                }
                quoted = true
            } else {
                field.append(character)
            }
            index += 1
        }

        guard !quoted else {
            throw ConverterError.invalidCSV("brak zamykającego cudzysłowu.")
        }
        if !field.isEmpty || !row.isEmpty || quoteClosed {
            appendRecord()
        }
        return records
    }

    private static func isLineBreak(_ character: Character) -> Bool {
        character == "\r" || character == "\n" || character == "\r\n"
    }
}
