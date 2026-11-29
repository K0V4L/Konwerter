import AppKit
import ConverterCore
import UniformTypeIdentifiers

final class ConverterViewController: NSViewController {
    private let fileLabel = NSTextField(labelWithString: "")
    private let statusLabel = NSTextField(labelWithString: "Wczytaj plik CSV lub XML, aby utworzyć skoroszyt Excel.")

    override func loadView() {
        let root = NSView()
        root.wantsLayer = true

        var arrangedSubviews: [NSView] = []
        if let image = NSImage(systemSymbolName: "tablecells", accessibilityDescription: "Arkusz kalkulacyjny") {
            let icon = NSImageView(image: image)
            icon.contentTintColor = .controlAccentColor
            icon.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 42, weight: .regular)
            arrangedSubviews.append(icon)
        }

        let title = NSTextField(labelWithString: "Konwerter")
        title.font = .systemFont(ofSize: 28, weight: .bold)
        let subtitle = NSTextField(labelWithString: "CSV i XML → Excel")
        subtitle.font = .systemFont(ofSize: 17)
        subtitle.textColor = .secondaryLabelColor

        statusLabel.alignment = .center
        statusLabel.maximumNumberOfLines = 0
        statusLabel.lineBreakMode = .byWordWrapping
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 440).isActive = true

        fileLabel.alignment = .center
        fileLabel.textColor = .secondaryLabelColor
        fileLabel.maximumNumberOfLines = 1
        fileLabel.lineBreakMode = .byTruncatingMiddle
        fileLabel.isHidden = true

        let chooseButton = NSButton(title: "Wybierz plik…", target: self, action: #selector(chooseFile))
        chooseButton.bezelStyle = .rounded
        chooseButton.controlSize = .large
        chooseButton.keyEquivalent = "\r"
        chooseButton.setAccessibilityIdentifier("choose-file")

        let hint = NSTextField(wrappingLabelWithString: "XML Siemeca z próbką w osobnych arkuszach urządzeń, odczytów i metadanych.")
        hint.font = .systemFont(ofSize: 12)
        hint.textColor = .tertiaryLabelColor
        hint.alignment = .center
        hint.widthAnchor.constraint(lessThanOrEqualToConstant: 440).isActive = true

        arrangedSubviews += [title, subtitle, statusLabel, fileLabel, chooseButton, hint]
        let stack = NSStackView(views: arrangedSubviews)
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: root.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: root.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: root.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: root.trailingAnchor, constant: -28),
        ])
        view = root
    }

    @objc private func chooseFile() {
        let openPanel = NSOpenPanel()
        openPanel.allowedContentTypes = [.commaSeparatedText, .xml]
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = false
        guard openPanel.runModal() == .OK, let sourceURL = openPanel.url else { return }

        fileLabel.stringValue = sourceURL.lastPathComponent
        fileLabel.isHidden = false
        statusLabel.textColor = .secondaryLabelColor

        do {
            let hasAccess = sourceURL.startAccessingSecurityScopedResource()
            defer {
                if hasAccess { sourceURL.stopAccessingSecurityScopedResource() }
            }
            let data = try Data(contentsOf: sourceURL)
            let sheets: [WorkbookSheet]
            switch sourceURL.pathExtension.lowercased() {
            case "csv":
                sheets = [try CSVReader.read(data: data)]
            case "xml":
                sheets = try SiemecaXMLReader.read(data: data)
            default:
                throw ConverterError.unsupportedFileType
            }
            saveWorkbook(sheets, for: sourceURL)
        } catch {
            show(error)
        }
    }

    private func saveWorkbook(_ sheets: [WorkbookSheet], for sourceURL: URL) {
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [UTType(filenameExtension: "xlsx") ?? .data]
        savePanel.nameFieldStringValue = sourceURL.deletingPathExtension().lastPathComponent + ".xlsx"
        savePanel.canCreateDirectories = true
        guard savePanel.runModal() == .OK, let destination = savePanel.url else {
            statusLabel.stringValue = "Eksport anulowany."
            return
        }

        do {
            try XLSXWriter.write(sheets, to: destination)
            statusLabel.textColor = .systemGreen
            statusLabel.stringValue = "Zapisano skoroszyt Excel z \(sheets.count) arkuszami."
        } catch {
            show(error)
        }
    }

    private func show(_ error: Error) {
        statusLabel.textColor = .systemRed
        statusLabel.stringValue = error.localizedDescription
    }
}
