import Foundation
import ConverterCore

func testMapsSiemecaDevicesMeasurementsAndMetadataToSheets() throws {
        let xml = """
        <siemeca>
          <siemeca-xml-version>1.1</siemeca-xml-version>
          <locationinfo><location level="2" type="location"><id>42</id><name>Budynek</name><description/></location></locationinfo>
          <communicator nr="1"><name>Gateway</name><type>D</type><version>1.0</version><serialnr>123</serialnr><comstatus><date>2026-01-02</date><time>10:00</time><powerstatus>98 %</powerstatus></comstatus></communicator>
          <network nr="1"><measuredev nr="7">
            <fabnr>000123</fabnr><model>M1</model><date>2026-01-02</date><time>10:00</time>
            <fixeddataheader><identnr>ID7</identnr><manufact>ACME</manufact><version>1</version><devtype>meter</devtype><accessnr>9</accessnr><status>OK</status><signature>S</signature></fixeddataheader>
            <datapoint><storagenr>1</storagenr><value>12.5</value><dimension>kWh</dimension><tariff>1</tariff><subunit>0</subunit></datapoint>
          </measuredev></network>
        </siemeca>
        """
        let sheets = try SiemecaXMLReader.read(data: Data(xml.utf8))

    try expect(sheets.map(\.name) == ["Urządzenia", "Odczyty", "Lokalizacje", "Komunikatory", "Informacje"], "Siemeca sheets should be separated by record type.")
    try expect(sheets[0].rows.first?[2] == "000123", "Device identifiers should retain leading zeroes.")
    try expect(sheets[0].rows.first?[13] == "ID7", "Nested fixed-data header fields should be mapped.")
    try expect(sheets[1].rows == [["Urządzenie pomiarowe", "7", "000123", "M1", "2026-01-02", "10:00", "1", "12.5", "kWh", "1", "0"]], "Datapoints should include their parent device.")
    try expect(sheets[2].rows.first?[3] == "Budynek", "Location metadata should be preserved.")
    try expect(sheets[3].rows.first?[5] == "2026-01-02", "Communicator status should be mapped.")
    try expect(sheets[4].rows == [["Wersja XML", "1.1"]], "XML version should be exported.")
}

func testRejectsOtherXMLSchemas() throws {
    do {
        _ = try SiemecaXMLReader.read(data: Data("<root/>".utf8))
        throw TestFailure(description: "Unexpected XML schemas should be rejected.")
    } catch is ConverterError {}
}
