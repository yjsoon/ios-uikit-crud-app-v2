//
//  ViewController.swift
//  Pokedex
//
//  Created by YJ Soon on 9/10/25.
//

import UIKit

// MARK: - Custom Diffable Data Source
class PokeymonDataSource: UITableViewDiffableDataSource<PokeymonType, Pokeymon> {
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        let type = snapshot().sectionIdentifiers[section]
        return type.rawValue.capitalized
    }
}

class ListViewController: UIViewController {

    // MARK: - Properties
    private var pokeymon: [Pokeymon] = []
    private let store = PokeymonDataStore.shared
    private var dataSource: PokeymonDataSource!

    private let searchController = UISearchController(searchResultsController: nil)
    private var filteredPokeymon: [Pokeymon] = []
    private var scopeTitles: [String] = ["All"] + PokeymonType.allCases.map { $0.rawValue.capitalized }

    private var isSearching: Bool {
        let hasText = !(searchController.searchBar.text?.isEmpty ?? true)
        let hasScope = searchController.searchBar.selectedScopeButtonIndex != 0 // not "All"
        return searchController.isActive && (hasText || hasScope)
    }

    private let tableView: UITableView = {
        let table = UITableView()
        table.register(PokeymonTableViewCell.self, forCellReuseIdentifier: PokeymonTableViewCell.identifier)
        table.translatesAutoresizingMaskIntoConstraints = false
        return table
    }()

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        pokeymon = store.loadPokeymon()
        applySnapshot(animatingDifferences: false)

        // Save data when app goes to background
        NotificationCenter.default.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            self.store.savePokeymon(self.pokeymon)
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        applySnapshot()
    }

    // MARK: - Setup
    private func setupUI() {
        title = "Pokeymon Collection"
        view.backgroundColor = .systemBackground

        // Large title navigation
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.largeTitleDisplayMode = .always

        // Colored navigation bar
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor.systemIndigo
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]

        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.tintColor = .white

        // Add button
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add,
            target: self,
            action: #selector(addButtonTapped)
        )

        // Configure search
        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = "Search Pokeymon"
        searchController.searchBar.scopeButtonTitles = scopeTitles
        searchController.searchBar.delegate = self
        navigationItem.searchController = searchController
        definesPresentationContext = true

        // Setup table view
        view.addSubview(tableView)
        tableView.delegate = self

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Configure diffable data source
        dataSource = PokeymonDataSource(
            tableView: tableView
        ) { tableView, indexPath, pokeymon in
            guard let cell = tableView.dequeueReusableCell(
                withIdentifier: PokeymonTableViewCell.identifier,
                for: indexPath
            ) as? PokeymonTableViewCell else {
                return UITableViewCell()
            }
            cell.configure(with: pokeymon)
            return cell
        }

        dataSource.defaultRowAnimation = .fade
        tableView.dataSource = dataSource
    }

    // MARK: - Actions
    @objc private func addButtonTapped() {
        let formVC = PokeymonFormViewController()
        formVC.delegate = self
        let navController = UINavigationController(rootViewController: formVC)
        present(navController, animated: true)
    }

    // MARK: - Diffable Data Source
    private func applySnapshot(animatingDifferences: Bool = true) {
        var snapshot = NSDiffableDataSourceSnapshot<PokeymonType, Pokeymon>()

        // Use filtered data if searching
        let current = isSearching ? filteredPokeymon : pokeymon

        // Group pokeymon by type
        let grouped = Dictionary(grouping: current, by: { $0.type })

        // Sort types alphabetically
        let sortedTypes = grouped.keys.sorted(by: { $0.rawValue < $1.rawValue })

        // Build snapshot
        snapshot.appendSections(sortedTypes)
        for type in sortedTypes {
            snapshot.appendItems(grouped[type]!, toSection: type)
        }

        // Apply it to the data source
        dataSource.apply(snapshot, animatingDifferences: animatingDifferences)
        updateBackgroundMessage()
    }

    private func updateBackgroundMessage() {
        let label = UILabel()
        label.textAlignment = .center
        label.numberOfLines = 0
        label.textColor = .secondaryLabel

        if pokeymon.isEmpty {
            label.text = "No Pokeymon yet.\nTap + to add one."
        } else if isSearching && filteredPokeymon.isEmpty {
            label.text = "No results."
        } else {
            tableView.backgroundView = nil
            return
        }

        tableView.backgroundView = label
    }
}

// MARK: - UISearchResultsUpdating
extension ListViewController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        let searchText = searchController.searchBar.text?.lowercased() ?? ""
        let selectedScope = searchController.searchBar.selectedScopeButtonIndex

        // Start from all pokeymon
        var results = pokeymon

        // Filter by scope (type) if not "All"
        if selectedScope > 0 {
            let selectedType = PokeymonType.allCases[selectedScope - 1]
            results = results.filter { $0.type == selectedType }
        }

        // Filter by search text if not empty
        if !searchText.isEmpty {
            results = results.filter { $0.name.lowercased().contains(searchText) }
        }

        filteredPokeymon = results
        applySnapshot()
    }
}

// MARK: - UISearchBarDelegate
extension ListViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, selectedScopeButtonIndexDidChange selectedScope: Int) {
        updateSearchResults(for: searchController)
    }
}

// MARK: - UITableViewDelegate
extension ListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        guard let selectedPokeymon = dataSource.itemIdentifier(for: indexPath) else { return }
        let detailVC = PokeymonDetailViewController(pokeymon: selectedPokeymon)
        navigationController?.pushViewController(detailVC, animated: true)
    }

    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard let pokeymon = dataSource.itemIdentifier(for: indexPath) else { return nil }

        let delete = UIContextualAction(style: .destructive, title: "Delete") { _, _, done in
            self.pokeymon.removeAll { $0.id == pokeymon.id }
            self.store.savePokeymon(self.pokeymon)
            self.applySnapshot()
            done(true)
        }

        return UISwipeActionsConfiguration(actions: [delete])
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }

    func tableView(_ tableView: UITableView, estimatedHeightForRowAt indexPath: IndexPath) -> CGFloat {
        return 100
    }
}

// MARK: - PokeymonFormViewControllerDelegate
extension ListViewController: PokeymonFormViewControllerDelegate {
    func didAddPokeymon(_ pokeymon: Pokeymon) {
        self.pokeymon.append(pokeymon)
        store.savePokeymon(self.pokeymon)
        applySnapshot()
    }

    func didUpdatePokeymon(_ pokeymon: Pokeymon) {
        // Find the pokeymon by ID and replace it in the array
        if let index = self.pokeymon.firstIndex(where: { $0.id == pokeymon.id }) {
            self.pokeymon[index] = pokeymon  // replace old struct with new one
            store.savePokeymon(self.pokeymon)
            applySnapshot()
        }
    }
}
