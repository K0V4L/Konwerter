import Foundation

public enum ConverterError: LocalizedError {
    case unsupportedFileType
    case unsupportedXML(String)
    case invalidCSV(String)
    case invalidXML(String)
    case workbookTooLarge
    case zipFailed(String)

    public var errorDescription: String? {
        switch self {
        case .unsupportedFileType:
            return "Wybierz plik CSV lub XML."
        case let .unsupportedXML(root):
            return "Nieobsługiwany format XML (element główny: \(root)). Obsługiwany jest format Siemeca z przykładowego pliku."
        case let .invalidCSV(message):
            return "Nie można odczytać pliku CSV: \(message)"
        case let .invalidXML(message):
            return "Nie można odczytać pliku XML: \(message)"
        case .workbookTooLarge:
            return "Dane przekraczają limity arkusza Excel (1 048 576 wierszy lub 16 384 kolumn)."
        case let .zipFailed(message):
            return "Nie udało się utworzyć pliku XLSX: \(message)"
        }
    }
}
