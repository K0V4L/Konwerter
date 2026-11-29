import Foundation

public enum SiemecaXMLReader {
    private static let deviceHeaders = [
        "Rodzaj", "Nr urządzenia", "Numer fabryczny", "Model", "Parametry", "Czas pracy",
        "Flagi błędów", "Data błędu", "Data odczytu", "Godzina odczytu", "Podsieć",
        "Odbiornik", "Stan zasilania", "Numer identyfikacyjny", "Producent", "Wersja",
        "Typ urządzenia", "Numer dostępu", "Status", "Podpis",
    ]
    private static let measurementHeaders = [
        "Rodzaj", "Nr urządzenia", "Numer fabryczny", "Model", "Data odczytu",
        "Godzina odczytu", "Numer zapisu", "Wartość", "Jednostka", "Taryfa", "Podjednostka",
    ]

    public static func read(data: Data) throws -> [WorkbookSheet] {
        let parser = XMLParser(data: data)
        let delegate = SiemecaXMLDelegate()
        parser.delegate = delegate
        parser.shouldResolveExternalEntities = false
        guard parser.parse() else {
            throw ConverterError.invalidXML(parser.parserError?.localizedDescription ?? "niepoprawna składnia.")
        }
        guard delegate.rootElement == "siemeca" else {
            throw ConverterError.unsupportedXML(delegate.rootElement ?? "brak")
        }
        return [
            WorkbookSheet(name: "Urządzenia", headers: deviceHeaders, rows: delegate.devices.map { $0.row(for: deviceHeaders) }),
            WorkbookSheet(name: "Odczyty", headers: measurementHeaders, rows: delegate.measurements),
            WorkbookSheet(
                name: "Lokalizacje",
                headers: ["Poziom", "Typ", "Identyfikator", "Nazwa", "Opis"],
                rows: delegate.locations.map { [$0["level"] ?? "", $0["type"] ?? "", $0["id"] ?? "", $0["name"] ?? "", $0["description"] ?? ""] }
            ),
            WorkbookSheet(
                name: "Komunikatory",
                headers: ["Nr", "Nazwa", "Typ", "Wersja", "Numer seryjny", "Data", "Godzina", "Stan zasilania"],
                rows: delegate.communicators.map {
                    [$0["nr"] ?? "", $0["name"] ?? "", $0["type"] ?? "", $0["version"] ?? "", $0["serialnr"] ?? "",
                     $0["comstatus.date"] ?? "", $0["comstatus.time"] ?? "", $0["comstatus.powerstatus"] ?? ""]
                }
            ),
            WorkbookSheet(name: "Informacje", headers: ["Pole", "Wartość"], rows: [["Wersja XML", delegate.xmlVersion]])
        ]
    }
}

private struct DeviceRecord {
    let fields: [String: String]

    func row(for headers: [String]) -> [String] {
        let keys = [
            "kind", "nr", "fabnr", "model", "paramset", "hourson", "errorflags", "errordate",
            "date", "time", "subnet", "receiver", "powerstatus", "identnr", "manufact",
            "version", "devtype", "accessnr", "status", "signature",
        ]
        return zip(headers, keys).map { fields[$0.1] ?? "" }
    }
}

private final class SiemecaXMLDelegate: NSObject, XMLParserDelegate {
    var rootElement: String?
    var xmlVersion = ""
    var devices: [DeviceRecord] = []
    var measurements: [[String]] = []
    var locations: [[String: String]] = []
    var communicators: [[String: String]] = []

    private var elementPath: [String] = []
    private var currentText = ""
    private var device: [String: String]?
    private var recordKind = ""
    private var datapoint: [String: String]?
    private var location: [String: String]?
    private var communicator: [String: String]?

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        if rootElement == nil { rootElement = elementName }
        elementPath.append(elementName)
        currentText = ""

        switch elementName {
        case "measuredev", "colectordev":
            recordKind = elementName == "measuredev" ? "Urządzenie pomiarowe" : "Urządzenie zbiorcze"
            device = ["kind": recordKind, "nr": attributeDict["nr"] ?? ""]
        case "datapoint":
            datapoint = [:]
        case "location":
            location = ["level": attributeDict["level"] ?? "", "type": attributeDict["type"] ?? ""]
        case "communicator":
            communicator = ["nr": attributeDict["nr"] ?? ""]
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        let value = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
        let parent = elementPath.dropLast().last
        if elementName == "datapoint", let point = datapoint, let device {
            measurements.append([
                device["kind"] ?? "", device["nr"] ?? "", device["fabnr"] ?? "", device["model"] ?? "",
                device["date"] ?? "", device["time"] ?? "", point["storagenr"] ?? "", point["value"] ?? "",
                point["dimension"] ?? "", point["tariff"] ?? "", point["subunit"] ?? "",
            ])
            datapoint = nil
        } else if self.datapoint != nil, parent == "datapoint" {
            self.datapoint?[elementName] = value
        } else if self.device != nil, parent == "fixeddataheader" {
            self.device?["\(elementName)"] = value
        } else if self.device != nil, parent == "measuredev" || parent == "colectordev" {
            self.device?[elementName] = value
        } else if self.location != nil, parent == "location" {
            self.location?[elementName] = value
        } else if self.communicator != nil, parent == "communicator" {
            self.communicator?[elementName] = value
        } else if self.communicator != nil, parent == "comstatus" {
            self.communicator?["comstatus.\(elementName)"] = value
        }

        if elementName == "siemeca-xml-version" { xmlVersion = value }
        if elementName == "location", let location {
            locations.append(location)
            self.location = nil
        }
        if elementName == "communicator", let communicator {
            communicators.append(communicator)
            self.communicator = nil
        }
        if elementName == "measuredev" || elementName == "colectordev", let device {
            devices.append(DeviceRecord(fields: device))
            self.device = nil
        }

        _ = elementPath.popLast()
        currentText = ""
    }
}
