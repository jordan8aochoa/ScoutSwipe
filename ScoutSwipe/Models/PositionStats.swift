import Foundation

// Defines which stat fields apply to each football position,
// how they're labeled for display, and what kind of value they hold.

struct StatField {
    let key: String           // DB key stored in `stats` JSONB
    let label: String         // Short label shown on cards
    let placeholder: String   // Input hint
    let isDecimal: Bool       // true = Double, false = Int
}

struct PositionStats {
    // Per-position stat definitions (all fields optional at input time)
    static let fields: [String: [StatField]] = [
        "QB": [
            StatField(key: "passing_yards",    label: "Pass Yds",  placeholder: "e.g. 2,400", isDecimal: false),
            StatField(key: "passing_tds",      label: "Pass TDs",  placeholder: "e.g. 24",    isDecimal: false),
            StatField(key: "interceptions",    label: "INTs",      placeholder: "e.g. 6",     isDecimal: false),
            StatField(key: "completion_pct",   label: "Comp %",    placeholder: "e.g. 63.5",  isDecimal: true),
            StatField(key: "qb_rating",        label: "Rating",    placeholder: "e.g. 108.4", isDecimal: true),
            StatField(key: "forty_time",       label: "40 Time",   placeholder: "e.g. 4.65",  isDecimal: true),
        ],
        "RB": [
            StatField(key: "rushing_yards",    label: "Rush Yds",  placeholder: "e.g. 1,500", isDecimal: false),
            StatField(key: "rushing_tds",      label: "Rush TDs",  placeholder: "e.g. 18",    isDecimal: false),
            StatField(key: "yards_per_carry",  label: "YPC",       placeholder: "e.g. 6.2",   isDecimal: true),
            StatField(key: "receptions",       label: "REC",       placeholder: "e.g. 28",    isDecimal: false),
            StatField(key: "receiving_yards",  label: "Rec Yds",   placeholder: "e.g. 240",   isDecimal: false),
            StatField(key: "forty_time",       label: "40 Time",   placeholder: "e.g. 4.48",  isDecimal: true),
        ],
        "WR": [
            StatField(key: "receptions",       label: "REC",       placeholder: "e.g. 62",    isDecimal: false),
            StatField(key: "receiving_yards",  label: "Rec Yds",   placeholder: "e.g. 1,100", isDecimal: false),
            StatField(key: "receiving_tds",    label: "Rec TDs",   placeholder: "e.g. 12",    isDecimal: false),
            StatField(key: "yards_per_rec",    label: "Y/Rec",     placeholder: "e.g. 17.7",  isDecimal: true),
            StatField(key: "forty_time",       label: "40 Time",   placeholder: "e.g. 4.42",  isDecimal: true),
        ],
        "TE": [
            StatField(key: "receptions",       label: "REC",       placeholder: "e.g. 40",    isDecimal: false),
            StatField(key: "receiving_yards",  label: "Rec Yds",   placeholder: "e.g. 520",   isDecimal: false),
            StatField(key: "receiving_tds",    label: "Rec TDs",   placeholder: "e.g. 7",     isDecimal: false),
            StatField(key: "blocking_grade",   label: "Block Grd", placeholder: "e.g. 88.4",  isDecimal: true),
            StatField(key: "forty_time",       label: "40 Time",   placeholder: "e.g. 4.68",  isDecimal: true),
        ],
        "OL": [
            StatField(key: "pancake_blocks",   label: "Pancakes",  placeholder: "e.g. 32",    isDecimal: false),
            StatField(key: "sacks_allowed",    label: "Sacks Alwd",placeholder: "e.g. 2",     isDecimal: false),
            StatField(key: "pass_block_grade", label: "PB Grade",  placeholder: "e.g. 91.2",  isDecimal: true),
            StatField(key: "bench_press",      label: "Bench (lbs)",placeholder: "e.g. 315",  isDecimal: false),
        ],
        "DL": [
            StatField(key: "tackles",          label: "Tackles",   placeholder: "e.g. 54",    isDecimal: false),
            StatField(key: "sacks",            label: "Sacks",     placeholder: "e.g. 9.5",   isDecimal: true),
            StatField(key: "tackles_for_loss", label: "TFL",       placeholder: "e.g. 14",    isDecimal: false),
            StatField(key: "hurries",          label: "Hurries",   placeholder: "e.g. 12",    isDecimal: false),
            StatField(key: "forty_time",       label: "40 Time",   placeholder: "e.g. 4.85",  isDecimal: true),
        ],
        "LB": [
            StatField(key: "tackles",          label: "Tackles",   placeholder: "e.g. 98",    isDecimal: false),
            StatField(key: "sacks",            label: "Sacks",     placeholder: "e.g. 7.5",   isDecimal: true),
            StatField(key: "interceptions",    label: "INTs",      placeholder: "e.g. 3",     isDecimal: false),
            StatField(key: "pass_breakups",    label: "PBUs",      placeholder: "e.g. 6",     isDecimal: false),
            StatField(key: "tackles_for_loss", label: "TFL",       placeholder: "e.g. 11",    isDecimal: false),
            StatField(key: "forty_time",       label: "40 Time",   placeholder: "e.g. 4.58",  isDecimal: true),
        ],
        "DB": [
            StatField(key: "interceptions",    label: "INTs",      placeholder: "e.g. 5",     isDecimal: false),
            StatField(key: "pass_breakups",    label: "PBUs",      placeholder: "e.g. 12",    isDecimal: false),
            StatField(key: "tackles",          label: "Tackles",   placeholder: "e.g. 60",    isDecimal: false),
            StatField(key: "forced_fumbles",   label: "FF",        placeholder: "e.g. 2",     isDecimal: false),
            StatField(key: "forty_time",       label: "40 Time",   placeholder: "e.g. 4.45",  isDecimal: true),
        ],
        "CB": [
            StatField(key: "interceptions",    label: "INTs",      placeholder: "e.g. 6",     isDecimal: false),
            StatField(key: "pass_breakups",    label: "PBUs",      placeholder: "e.g. 14",    isDecimal: false),
            StatField(key: "tackles",          label: "Tackles",   placeholder: "e.g. 48",    isDecimal: false),
            StatField(key: "forced_fumbles",   label: "FF",        placeholder: "e.g. 2",     isDecimal: false),
            StatField(key: "forty_time",       label: "40 Time",   placeholder: "e.g. 4.38",  isDecimal: true),
        ],
        "S": [
            StatField(key: "interceptions",    label: "INTs",      placeholder: "e.g. 5",     isDecimal: false),
            StatField(key: "pass_breakups",    label: "PBUs",      placeholder: "e.g. 10",    isDecimal: false),
            StatField(key: "tackles",          label: "Tackles",   placeholder: "e.g. 80",    isDecimal: false),
            StatField(key: "forced_fumbles",   label: "FF",        placeholder: "e.g. 3",     isDecimal: false),
            StatField(key: "forty_time",       label: "40 Time",   placeholder: "e.g. 4.48",  isDecimal: true),
        ],
        "K": [
            StatField(key: "fg_percentage",    label: "FG %",      placeholder: "e.g. 82.4",  isDecimal: true),
            StatField(key: "long_fg",          label: "Long FG",   placeholder: "e.g. 52",    isDecimal: false),
            StatField(key: "pat_percentage",   label: "PAT %",     placeholder: "e.g. 97.0",  isDecimal: true),
        ],
        "P": [
            StatField(key: "punting_average",  label: "Avg",       placeholder: "e.g. 43.2",  isDecimal: true),
            StatField(key: "long_punt",        label: "Long",      placeholder: "e.g. 68",    isDecimal: false),
            StatField(key: "punts_inside_20",  label: "Inside 20", placeholder: "e.g. 18",    isDecimal: false),
        ],
    ]

    // Returns the stat fields for a given position, or empty if not defined.
    static func fields(for position: String) -> [StatField] {
        fields[position] ?? []
    }

    // Returns a lookup dictionary: key → display label, for rendering stored stats.
    static let labelLookup: [String: String] = {
        var map: [String: String] = [:]
        for (_, statFields) in fields {
            for field in statFields {
                map[field.key] = field.label
            }
        }
        return map
    }()
}
