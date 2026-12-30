import Foundation

/// Device-local keepsakes. Stable strings let future builds add more medals
/// without invalidating a save or requiring a Game Center account.
enum FlightMedal: String, CaseIterable, Identifiable {
    case firstLight, express, starlight, fiveSeals, atlas
    case firstNight, secondWind, fifty, century, polarCircle

    var id: String { rawValue }

    private var details: (icon: String, en: String, ru: String, goal: String, goalRU: String) {
        switch self {
        case .firstLight:
            ("gift.fill", "First light", "Первый огонёк",
             "Deliver your first gift.", "Доставь первый подарок.")
        case .express:
            ("bolt.fill", "Express post", "Экспресс",
             "Deliver three gifts in five seconds in one city.", "Доставь три подарка за пять секунд в одном городе.")
        case .starlight:
            ("star.fill", "Shooting star", "Звездопад",
             "Deliver a gift while the star is speeding up your sleigh.", "Доставь подарок, пока действует ускорение звезды.")
        case .fiveSeals:
            ("seal.fill", "Sure hands", "Точный курс",
             "Earn gold seals in five different Journey cities.", "Получи золотые печати в пяти городах Путешествия.")
        case .atlas:
            ("globe.europe.africa.fill", "World tour", "Вокруг света",
             "Collect all 30 postcards to unlock Endless Night.", "Собери 30 открыток, чтобы открыть Бесконечную ночь.")
        case .firstNight:
            ("moon.stars.fill", "Night watch", "Ночной дозор",
             "Finish your first city in Endless Night.", "Пройди первый город Бесконечной ночи.")
        case .secondWind:
            ("wind", "Second wind", "Второе дыхание",
             "Reach level 2 in Endless Night.", "Достигни второго уровня Бесконечной ночи.")
        case .fifty:
            ("flame.fill", "Blazing trail", "Огненный след",
             "Deliver 50 gifts in one Endless Night.", "Доставь 50 подарков за одну Бесконечную ночь.")
        case .century:
            ("crown.fill", "A hundred smiles", "Сто улыбок",
             "Deliver 100 gifts in one Endless Night.", "Доставь 100 подарков за одну Бесконечную ночь.")
        case .polarCircle:
            ("infinity", "Polar circle", "Полярный круг",
             "Finish 30 cities in a single Endless Night.", "Пройди 30 городов за одну Бесконечную ночь.")
        }
    }

    var symbol: String { details.icon }
    func title(russian: Bool) -> String { russian ? details.ru : details.en }
    func requirement(russian: Bool) -> String { russian ? details.goalRU : details.goal }

    // The first lap has a fixed order, so earlier builds' best score proves
    // exactly which city milestones were reached, even without a checkpoint.
    private static let lap = City.all.indices.map { City.endless(depth: $0).houses.count }
    private static let secondLevel = lap.prefix(City.citiesPerNightLevel).reduce(0, +)
    private static let fullLap = lap.reduce(0, +)

    static func night(score: Int) -> Set<Self> {
        var result = Set<Self>()
        if score >= lap[0] { result.insert(.firstNight) }
        if score >= secondLevel { result.insert(.secondWind) }
        if score >= 50 { result.insert(.fifty) }
        if score >= 100 { result.insert(.century) }
        if score >= fullLap { result.insert(.polarCircle) }
        return result
    }
}

extension FlightSave {
    var medals: Set<FlightMedal> {
        var result = Set((medalIDs ?? []).compactMap(FlightMedal.init(rawValue:)))
        let nightScore = max(bestNight, night?.score ?? 0)
        if !records.isEmpty || nightScore > 0 { result.insert(.firstLight) }
        if records.values.lazy.filter({ $0.clean != nil }).prefix(5).count == 5 { result.insert(.fiveSeals) }
        if completed == City.all.count { result.insert(.atlas) }
        result.formUnion(FlightMedal.night(score: nightScore))
        return result
    }

    mutating func remember(_ earned: Set<FlightMedal>) {
        guard !earned.isEmpty else { return }
        medalIDs = (medalIDs ?? []).union(earned.map(\.rawValue))
    }

    mutating func awardDeliveries(in world: FlightWorld, previousGifts: Int) {
        guard !world.delivered.isEmpty else { return }
        var earned: Set<FlightMedal> = [.firstLight]
        if world.madeExpressRun { earned.insert(.express) }
        if world.deliveredWithStar { earned.insert(.starlight) }
        if world.endless {
            earned.formUnion(FlightMedal.night(score: previousGifts + world.delivered.count))
        }
        remember(earned.subtracting(medals))
    }
}
