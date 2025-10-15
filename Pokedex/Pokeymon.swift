//
//  Pokeymon.swift
//  Pokedex
//
//  Created by Claude Code
//

import UIKit

nonisolated enum PokeymonType: String, CaseIterable, Codable, Hashable {
    case fire
    case water
    case earth
    case grass
    case electric
    case ice
    case flying
    case psychic

    var emoji: String {
        switch self {
        case .fire: return "🔥"
        case .water: return "💧"
        case .earth: return "🪨"
        case .grass: return "🌿"
        case .electric: return "⚡️"
        case .ice: return "❄️"
        case .flying: return "🪽"
        case .psychic: return "🔮"
        }
    }
}

nonisolated struct Pokeymon: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var type: PokeymonType
    var attack: Int
    var defense: Int
    var dateCaptured: Date

    init(id: UUID = UUID(), name: String, type: PokeymonType, attack: Int, defense: Int, dateCaptured: Date = Date()) {
        self.id = id
        self.name = name
        self.type = type
        self.attack = attack
        self.defense = defense
        self.dateCaptured = dateCaptured
    }
}

// MARK: - Data Store
class PokeymonDataStore {
    static let shared = PokeymonDataStore()

    private init() {}

    private var fileURL: URL {
        let documentsPath = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        )[0]
        return documentsPath.appendingPathComponent("pokeymon.json")
    }

    func loadPokeymon() -> [Pokeymon] {
        guard let data = try? Data(contentsOf: fileURL),
              let pokeymon = try? JSONDecoder().decode([Pokeymon].self, from: data) else {
            return []
        }
        return pokeymon
    }

    private func savePokeymon(_ pokeymon: [Pokeymon]) {
        guard let data = try? JSONEncoder().encode(pokeymon) else { return }
        try? data.write(to: fileURL)
    }

    // MARK: - CRUD Operations
    func addPokeymon(_ pokeymon: Pokeymon) {
        var all = loadPokeymon()
        all.append(pokeymon)
        savePokeymon(all)
    }

    func updatePokeymon(_ pokeymon: Pokeymon) {
        var all = loadPokeymon()
        if let index = all.firstIndex(where: { $0.id == pokeymon.id }) {
            all[index] = pokeymon
            savePokeymon(all)
        }
    }

    func deletePokeymon(withId id: UUID) {
        var all = loadPokeymon()
        all.removeAll { $0.id == id }
        savePokeymon(all)
    }
}
