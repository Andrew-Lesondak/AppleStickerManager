import Messages
import UIKit

final class MessagesViewController: MSMessagesAppViewController {
    private let store = StickerLibraryStore()

    private var allStickers: [StickerRecord] = []
    private var visibleRecords: [StickerRecord] = []
    private var visibleMSStickers: [MSSticker] = []

    private let searchBar = UISearchBar(frame: .zero)
    private let sortControl = UISegmentedControl(items: ["Added", "Name", "Used"])
    private let stickerBrowserView = MSStickerBrowserView(frame: .zero, stickerSize: .regular)

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        reloadData()
    }

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        reloadData()
    }

    private func setupUI() {
        view.backgroundColor = .systemBackground

        searchBar.translatesAutoresizingMaskIntoConstraints = false
        sortControl.translatesAutoresizingMaskIntoConstraints = false
        stickerBrowserView.translatesAutoresizingMaskIntoConstraints = false

        searchBar.delegate = self
        searchBar.placeholder = "Search stickers"

        sortControl.selectedSegmentIndex = 0
        sortControl.addTarget(self, action: #selector(sortChanged), for: .valueChanged)

        stickerBrowserView.dataSource = self

        view.addSubview(searchBar)
        view.addSubview(sortControl)
        view.addSubview(stickerBrowserView)

        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 4),
            searchBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            searchBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),

            sortControl.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 6),
            sortControl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            sortControl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),

            stickerBrowserView.topAnchor.constraint(equalTo: sortControl.bottomAnchor, constant: 8),
            stickerBrowserView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            stickerBrowserView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stickerBrowserView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func reloadData() {
        do {
            let snapshot = try store.loadSnapshot()
            allStickers = snapshot.stickers.filter { !$0.isArchived && $0.deletedAt == nil }
            applyFilters()
        } catch {
            allStickers = []
            visibleRecords = []
            visibleMSStickers = []
            stickerBrowserView.reloadData()
        }
    }

    @objc
    private func sortChanged() {
        applyFilters()
    }

    private func applyFilters() {
        let text = (searchBar.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        var result = allStickers.filter { sticker in
            if text.isEmpty { return true }
            return sticker.name.lowercased().contains(text)
        }

        switch sortControl.selectedSegmentIndex {
        case 1:
            result.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case 2:
            result.sort { ($0.lastUsedAt ?? .distantPast) > ($1.lastUsedAt ?? .distantPast) }
        default:
            result.sort { $0.dateAdded > $1.dateAdded }
        }

        visibleRecords = result
        visibleMSStickers = result.compactMap { record in
            do {
                let fileURL = try store.stickerFileURL(fileName: record.fileName)
                return try MSSticker(contentsOfFileURL: fileURL, localizedDescription: record.name)
            } catch {
                return nil
            }
        }

        stickerBrowserView.reloadData()
    }
}

extension MessagesViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        applyFilters()
    }
}

extension MessagesViewController: MSStickerBrowserViewDataSource {
    func numberOfStickers(in stickerBrowserView: MSStickerBrowserView) -> Int {
        visibleMSStickers.count
    }

    func stickerBrowserView(_ stickerBrowserView: MSStickerBrowserView, stickerAt index: Int) -> MSSticker {
        visibleMSStickers[index]
    }
}
