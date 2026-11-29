public struct WorkbookSheet: Equatable {
    public let name: String
    public let headers: [String]
    public let rows: [[String]]

    public init(name: String, headers: [String], rows: [[String]]) {
        self.name = name
        self.headers = headers
        self.rows = rows
    }
}
