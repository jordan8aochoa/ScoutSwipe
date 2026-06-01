import Foundation

extension AthleteProfile {
    /// Completeness score (0-100) used for feed ranking and UI feedback.
    /// Mirrors the PostgreSQL function `athlete_completeness_score`.
    var completenessScore: Int {
        var score = 0

        // Basic info (40 pts)
        if !firstName.isEmpty && !lastName.isEmpty { score += 10 }
        if !sport.isEmpty                          { score += 10 }
        if !position.isEmpty                       { score += 10 }
        if !schoolName.isEmpty && !schoolState.isEmpty { score += 10 }

        // Physical stats (20 pts)
        if heightInches != nil { score += 10 }
        if weightLbs != nil    { score += 10 }

        // Media (30 pts)
        if profileImageURL != nil { score += 10 }
        if let videos = highlightVideos, !videos.isEmpty { score += 20 }

        // Bio (10 pts)
        if let bio, bio.count > 20 { score += 10 }

        return score
    }

    /// True if profile has enough content to be worth publishing.
    var isReadyToPublish: Bool {
        completenessScore >= 60 && (highlightVideos?.isEmpty == false)
    }
}
