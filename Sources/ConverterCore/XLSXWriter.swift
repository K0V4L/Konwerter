import Foundation

public enum XLSXWriter {
    public static func write(_ sheets: [WorkbookSheet], to destination: URL) throws {
        guard !sheets.isEmpty else {
            throw ConverterError.zipFailed("brak arkuszy do zapisania.")
        }
        for sheet in sheets {
            guard sheet.headers.count <= 16_384, sheet.rows.count + 1 <= 1_048_576 else {
                throw ConverterError.workbookTooLarge
            }
        }

        let fileManager = FileManager.default
        let directory = fileManager.temporaryDirectory.appendingPathComponent("konwerter-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: directory) }

        try write("[Content_Types].xml", to: directory, contents: contentTypes(for: sheets.count))
        try write("_rels/.rels", to: directory, contents: rootRelationships)
        try write("xl/workbook.xml", to: directory, contents: workbook(sheets))
        try write("xl/_rels/workbook.xml.rels", to: directory, contents: workbookRelationships(for: sheets.count))
        try write("xl/styles.xml", to: directory, contents: styles)
        for (index, sheet) in sheets.enumerated() {
            try write("xl/worksheets/sheet\(index + 1).xml", to: directory, contents: worksheet(sheet))
        }

        let archive = directory.appendingPathComponent("export.xlsx")
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
        process.arguments = ["-q", "-r", archive.path, "[Content_Types].xml", "_rels", "xl"]
        process.currentDirectoryURL = directory
        let errorPipe = Pipe()
        process.standardError = errorPipe
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            throw ConverterError.zipFailed(error.localizedDescription)
        }
        guard process.terminationStatus == 0 else {
            let message = String(data: errorPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? "błąd narzędzia ZIP."
            throw ConverterError.zipFailed(message)
        }

        if fileManager.fileExists(atPath: destination.path) {
            try fileManager.removeItem(at: destination)
        }
        try fileManager.moveItem(at: archive, to: destination)
    }

    private static func write(_ path: String, to directory: URL, contents: String) throws {
        let file = directory.appendingPathComponent(path)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(contents.utf8).write(to: file)
    }

    private static func contentTypes(for sheetCount: Int) -> String {
        let sheetOverrides = (1...sheetCount).map {
            #"<Override PartName="/xl/worksheets/sheet\#($0).xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>"#
        }.joined()
        return """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
          <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
          <Default Extension="xml" ContentType="application/xml"/>
          <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
          <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
          \(sheetOverrides)
        </Types>
        """
    }

    private static let rootRelationships = """
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
      <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
    </Relationships>
    """

    private static func workbook(_ sheets: [WorkbookSheet]) -> String {
        let sheetElements = sheets.enumerated().map { index, sheet in
            #"<sheet name="\#(escapeXML(sheet.name))" sheetId="\#(index + 1)" r:id="rId\#(index + 1)"/>"#
        }.joined()
        return """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
          <sheets>\(sheetElements)</sheets>
        </workbook>
        """
    }

    private static func workbookRelationships(for sheetCount: Int) -> String {
        let sheetRelationships = (1...sheetCount).map {
            "<Relationship Id=\"rId\($0)\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet\($0).xml\"/>"
        }.joined()
        return """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
          \(sheetRelationships)
          <Relationship Id="rId\(sheetCount + 1)" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
        </Relationships>
        """
    }

    private static let styles = """
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
      <fonts count="1"><font><sz val="11"/><name val="Arial"/><family val="2"/></font></fonts>
      <fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>
      <borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>
      <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
      <cellXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/></cellXfs>
      <cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
    </styleSheet>
    """

    private static func worksheet(_ sheet: WorkbookSheet) -> String {
        let allRows = [sheet.headers] + sheet.rows
        let rows = allRows.enumerated().map { rowIndex, values in
            let cells = values.enumerated().map { columnIndex, value in
                #"<c r="\#(cellReference(column: columnIndex + 1, row: rowIndex + 1))" t="inlineStr"><is><t xml:space="preserve">\#(escapeXML(value))</t></is></c>"#
            }.joined()
            return #"<row r="\#(rowIndex + 1)">\#(cells)</row>"#
        }.joined()
        return """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
          <sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>
          <sheetData>\(rows)</sheetData>
        </worksheet>
        """
    }

    private static func cellReference(column: Int, row: Int) -> String {
        var number = column
        var letters = ""
        while number > 0 {
            let remainder = (number - 1) % 26
            letters = String(UnicodeScalar(65 + remainder)!) + letters
            number = (number - 1) / 26
        }
        return "\(letters)\(row)"
    }

    private static func escapeXML(_ value: String) -> String {
        value.unicodeScalars.map { scalar in
            switch scalar.value {
            case 0x09, 0x0A, 0x0D, 0x20...0xD7FF, 0xE000...0xFFFD, 0x10000...0x10FFFF:
                switch scalar {
                case "&": return "&amp;"
                case "<": return "&lt;"
                case ">": return "&gt;"
                case "\"": return "&quot;"
                case "'": return "&apos;"
                default: return String(scalar)
                }
            default:
                return "\u{FFFD}"
            }
        }.joined()
    }
}
