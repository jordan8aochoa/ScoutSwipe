import SwiftUI
import PhotosUI
import ParadoxUI

struct ProfileSetupView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState
    @Environment(\.dismiss) var dismiss

    @State private var step = 1
    let totalSteps = 5

    // Step 1: Basic Info
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var position = ""
    @State private var graduationYear = Calendar.current.component(.year, from: Date()) + 1

    // Step 2: School + Physical
    @State private var schoolName = ""
    @State private var schoolCity = ""
    @State private var schoolState = "TX"
    @State private var heightFeet = 5
    @State private var heightInches = 10
    @State private var weightLbs = 170

    // Step 3: Position stats + bio + GPA
    @State private var statInputs: [String: String] = [:]
    @State private var gpa = ""
    @State private var bio = ""

    // Step 4: Social media + Hudl links
    @State private var hudlLink = ""
    @State private var instagram = ""
    @State private var twitter = ""
    @State private var tiktok = ""

    // Photo picker (step 1)
    @State private var photoPickerItem: PhotosPickerItem?
    @State private var selectedImageData: Data?
    @State private var isUploadingPhoto = false

    @State private var isLoading = false
    @State private var errorMessage: String?

    private let athleteService = AthleteService.shared
    private let authService = AuthService.shared

    private var totalHeightInches: Int { (heightFeet * 12) + heightInches }
    private var currentYear: Int { Calendar.current.component(.year, from: Date()) }
    private var gradYearOptions: [Int] { Array(currentYear...(currentYear + 6)) }

    var body: some View {
        VStack(spacing: 0) {
            // Progress bar
            ParadoxNavigationBar(
                title: "Profile Setup",
                subtitle: "Step \(step) of \(totalSteps)",
                leading: {
                    if step > 1 {
                        Button("Back") { step -= 1 }.buttonStyle(.paradoxLink)
                    }
                }
            )

            ProgressView(value: Double(step), total: Double(totalSteps))
                .tint(theme.color.accent.primary)
                .padding(.horizontal, theme.spacing.xl)

            ScrollView {
                VStack(spacing: theme.spacing.xl) {
                    switch step {
                    case 1: stepBasicInfo
                    case 2: stepSchoolAndPhysical
                    case 3: stepStats
                    case 4: stepSocialMedia
                    case 5: stepReview
                    default: EmptyView()
                    }

                    if let msg = errorMessage {
                        Text(msg)
                            .paradoxText(theme.typography.bodySmall)
                            .foregroundStyle(theme.color.status.error)
                    }

                    Button(step < totalSteps ? "Continue" : "Create Profile") {
                        if step < totalSteps { step += 1 } else { createProfile() }
                    }
                    .buttonStyle(.paradoxPrimary)
                    .controlSize(.large)
                    .paradoxLoading(isLoading)
                    .disabled(!stepIsValid || isLoading)
                }
                .padding(theme.spacing.xl)
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    // MARK: - Step Views

    private var stepBasicInfo: some View {
        VStack(alignment: .leading, spacing: theme.spacing.lg) {
            Text("Tell us about yourself")
                .paradoxText(theme.typography.titleMedium)
                .foregroundStyle(theme.color.text.primary)

            // Profile photo
            HStack {
                Spacer()
                VStack(spacing: theme.spacing.sm) {
                    PhotosPicker(selection: $photoPickerItem, matching: .images) {
                        ZStack(alignment: .bottomTrailing) {
                            Group {
                                if let data = selectedImageData, let uiImage = UIImage(data: data) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                } else {
                                    ZStack {
                                        Circle().fill(theme.color.surface.secondary)
                                        Image(systemName: "person.fill")
                                            .font(.system(size: 40))
                                            .foregroundStyle(theme.color.text.tertiary)
                                    }
                                }
                            }
                            .frame(width: 96, height: 96)
                            .clipShape(Circle())

                            ZStack {
                                Circle()
                                    .fill(theme.color.accent.primary)
                                    .frame(width: 30, height: 30)
                                if isUploadingPhoto {
                                    ProgressView().scaleEffect(0.55).tint(.white)
                                } else {
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 13))
                                        .foregroundStyle(.white)
                                }
                            }
                            .offset(x: 2, y: 2)
                        }
                    }
                    .buttonStyle(.plain)
                    .onChange(of: photoPickerItem) { _, item in
                        guard let item else { return }
                        Task {
                            if let data = try? await item.loadTransferable(type: Data.self) {
                                selectedImageData = data
                            }
                        }
                    }

                    Text(selectedImageData != nil ? "Tap to change" : "Add photo (optional)")
                        .paradoxText(theme.typography.caption)
                        .foregroundStyle(theme.color.text.tertiary)
                }
                Spacer()
            }

            fieldGroup("First Name") {
                TextField("John", text: $firstName)
                    .paradoxTextFieldStyle()
            }

            fieldGroup("Last Name") {
                TextField("Smith", text: $lastName)
                    .paradoxTextFieldStyle()
            }

            fieldGroup("Position") {
                Picker("Position", selection: $position) {
                    Text("Select position").tag("")
                    ForEach(footballPositions, id: \.self) { p in
                        Text(p).tag(p)
                    }
                }
                .pickerStyle(.menu)
                .padding(theme.spacing.md)
                .background(theme.color.surface.secondary)
                .clipShape(RoundedRectangle(cornerRadius: theme.radius.md))
            }

            fieldGroup("Graduation Year") {
                Picker("Graduation Year", selection: $graduationYear) {
                    ForEach(gradYearOptions, id: \.self) { y in
                        Text("Class of \(y)").tag(y)
                    }
                }
                .pickerStyle(.menu)
                .padding(theme.spacing.md)
                .background(theme.color.surface.secondary)
                .clipShape(RoundedRectangle(cornerRadius: theme.radius.md))
            }
        }
    }

    private var stepSchoolAndPhysical: some View {
        VStack(alignment: .leading, spacing: theme.spacing.lg) {
            Text("Your school & size")
                .paradoxText(theme.typography.titleMedium)
                .foregroundStyle(theme.color.text.primary)

            fieldGroup("School Name") {
                TextField("Lincoln High School", text: $schoolName)
                    .paradoxTextFieldStyle()
            }

            fieldGroup("City") {
                TextField("Austin", text: $schoolCity)
                    .paradoxTextFieldStyle()
            }

            fieldGroup("State") {
                Picker("State", selection: $schoolState) {
                    ForEach(USStates.all, id: \.code) { state in
                        Text(state.name).tag(state.code)
                    }
                }
                .pickerStyle(.menu)
                .padding(theme.spacing.md)
                .background(theme.color.surface.secondary)
                .clipShape(RoundedRectangle(cornerRadius: theme.radius.md))
            }

            fieldGroup("Height") {
                HStack(spacing: theme.spacing.md) {
                    Picker("Feet", selection: $heightFeet) {
                        ForEach(4...7, id: \.self) { f in Text("\(f) ft").tag(f) }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 100)
                    .clipped()

                    Picker("Inches", selection: $heightInches) {
                        ForEach(0...11, id: \.self) { i in Text("\(i) in").tag(i) }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 100)
                    .clipped()
                }
            }

            fieldGroup("Weight (lbs)") {
                Picker("Weight", selection: $weightLbs) {
                    ForEach(stride(from: 90, through: 350, by: 5).map { Int($0) }, id: \.self) { w in
                        Text("\(w) lbs").tag(w)
                    }
                }
                .pickerStyle(.wheel)
                .frame(height: 100)
                .clipped()
            }
        }
    }

    private var stepStats: some View {
        VStack(alignment: .leading, spacing: theme.spacing.lg) {
            VStack(alignment: .leading, spacing: theme.spacing.xs) {
                Text("Game stats")
                    .paradoxText(theme.typography.titleMedium)
                    .foregroundStyle(theme.color.text.primary)
                Text("All fields are optional — fill in what applies to last season.")
                    .paradoxText(theme.typography.bodySmall)
                    .foregroundStyle(theme.color.text.tertiary)
            }

            ForEach(PositionStats.fields(for: position), id: \.key) { field in
                fieldGroup("\(field.label) (optional)") {
                    TextField(field.placeholder, text: Binding(
                        get: { statInputs[field.key] ?? "" },
                        set: { statInputs[field.key] = $0.isEmpty ? nil : $0 }
                    ))
                    .paradoxTextFieldStyle()
                    .keyboardType(field.isDecimal ? .decimalPad : .numberPad)
                }
            }

            Divider()

            fieldGroup("GPA (optional)") {
                TextField("3.5", text: $gpa)
                    .paradoxTextFieldStyle()
                    .keyboardType(.decimalPad)
            }

            Divider()

            fieldGroup("Bio (optional)") {
                TextEditor(text: $bio)
                    .paradoxTextFieldStyle()
                    .frame(minHeight: 100)
                Text("\(bio.count)/160")
                    .paradoxText(theme.typography.caption)
                    .foregroundStyle(bio.count > 160 ? theme.color.status.error : theme.color.text.tertiary)
            }
        }
    }

    private var stepSocialMedia: some View {
        VStack(alignment: .leading, spacing: theme.spacing.lg) {
            VStack(alignment: .leading, spacing: theme.spacing.xs) {
                Text("Links & social media")
                    .paradoxText(theme.typography.titleMedium)
                    .foregroundStyle(theme.color.text.primary)
                Text("All fields are optional — help scouts find your highlights and follow your journey.")
                    .paradoxText(theme.typography.bodySmall)
                    .foregroundStyle(theme.color.text.tertiary)
            }

            fieldGroup("Hudl Link (optional)") {
                TextField("https://www.hudl.com/profile/...", text: $hudlLink)
                    .paradoxTextFieldStyle()
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }

            fieldGroup("Instagram (optional)") {
                HStack {
                    Text("@")
                        .paradoxText(theme.typography.body)
                        .foregroundStyle(theme.color.text.tertiary)
                    TextField("username", text: $instagram)
                        .paradoxTextFieldStyle()
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }

            fieldGroup("X / Twitter (optional)") {
                HStack {
                    Text("@")
                        .paradoxText(theme.typography.body)
                        .foregroundStyle(theme.color.text.tertiary)
                    TextField("username", text: $twitter)
                        .paradoxTextFieldStyle()
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }

            fieldGroup("TikTok (optional)") {
                HStack {
                    Text("@")
                        .paradoxText(theme.typography.body)
                        .foregroundStyle(theme.color.text.tertiary)
                    TextField("username", text: $tiktok)
                        .paradoxTextFieldStyle()
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
        }
    }

    private var stepReview: some View {
        VStack(alignment: .leading, spacing: theme.spacing.lg) {
            Text("Almost there!")
                .paradoxText(theme.typography.titleMedium)
                .foregroundStyle(theme.color.text.primary)

            ParadoxCard {
                VStack(alignment: .leading, spacing: theme.spacing.md) {
                    reviewRow("Name", value: "\(firstName) \(lastName)")
                    reviewRow("Sport", value: "Football — \(position)")
                    reviewRow("School", value: "\(schoolName), \(schoolCity), \(schoolState)")
                    reviewRow("Grad Year", value: "Class of \(graduationYear)")
                    reviewRow("Height", value: "\(heightFeet)'\(heightInches)\"")
                    reviewRow("Weight", value: "\(weightLbs) lbs")
                    if !gpa.isEmpty {
                        reviewRow("GPA", value: gpa)
                    }
                    if !bio.isEmpty {
                        reviewRow("Bio", value: bio)
                    }
                    if !hudlLink.isEmpty {
                        reviewRow("Hudl", value: hudlLink)
                    }
                    if !instagram.isEmpty {
                        reviewRow("Instagram", value: "@\(instagram)")
                    }
                    if !twitter.isEmpty {
                        reviewRow("Twitter", value: "@\(twitter)")
                    }
                    if !tiktok.isEmpty {
                        reviewRow("TikTok", value: "@\(tiktok)")
                    }
                }
            }

            Text("Your profile will start hidden. You can publish it after adding a highlight video.")
                .paradoxText(theme.typography.bodySmall)
                .foregroundStyle(theme.color.text.tertiary)
        }
    }

    // MARK: - Helpers

    private func fieldGroup<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.xs) {
            Text(label)
                .paradoxText(theme.typography.label)
                .foregroundStyle(theme.color.text.secondary)
            content()
        }
    }

    private func reviewRow(_ label: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .paradoxText(theme.typography.label)
                .foregroundStyle(theme.color.text.secondary)
                .frame(width: 80, alignment: .leading)
            Text(value)
                .paradoxText(theme.typography.body)
                .foregroundStyle(theme.color.text.primary)
        }
    }

    private var stepIsValid: Bool {
        switch step {
        case 1: return !firstName.isEmpty && !lastName.isEmpty && !position.isEmpty
        case 2: return !schoolName.isEmpty && !schoolCity.isEmpty
        case 3: return bio.count <= 160  // all stat fields optional
        case 4: return true  // social links all optional
        case 5: return true
        default: return false
        }
    }

    // MARK: - Helpers

    private func buildStats() -> [String: AnyCodable] {
        var result: [String: AnyCodable] = [:]
        let fields = PositionStats.fields(for: position)
        for field in fields {
            guard let raw = statInputs[field.key], !raw.isEmpty else { continue }
            let cleaned = raw.replacingOccurrences(of: ",", with: "")
            if field.isDecimal, let d = Double(cleaned) {
                result[field.key] = AnyCodable(d)
            } else if let i = Int(cleaned) {
                result[field.key] = AnyCodable(i)
            }
        }
        let cleanedGPA = gpa.trimmingCharacters(in: .whitespaces)
        if !cleanedGPA.isEmpty, let d = Double(cleanedGPA) {
            result["gpa"] = AnyCodable(d)
        }
        return result
    }

    private func compressForUpload(_ data: Data) -> Data? {
        guard let uiImage = UIImage(data: data) else { return nil }
        let maxDimension: CGFloat = 800
        let scale = min(maxDimension / uiImage.size.width, maxDimension / uiImage.size.height, 1)
        let newSize = CGSize(width: uiImage.size.width * scale, height: uiImage.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in uiImage.draw(in: CGRect(origin: .zero, size: newSize)) }
        return resized.jpegData(compressionQuality: 0.8)
    }

    private func buildContactInfo() -> [String: String]? {
        var result: [String: String] = [:]
        if !hudlLink.isEmpty { result["hudl"] = hudlLink }
        if !instagram.isEmpty { result["instagram"] = instagram }
        if !twitter.isEmpty { result["twitter"] = twitter }
        if !tiktok.isEmpty { result["tiktok"] = tiktok }
        return result.isEmpty ? nil : result
    }

    // MARK: - Create Profile

    private func createProfile() {
        guard let userId = authService.currentUser?.id else { return }
        isLoading = true
        errorMessage = nil

        Task {
            defer { isLoading = false }
            do {
                let parsedStats = buildStats()
                try await athleteService.createProfile(
                    userId: userId,
                    firstName: firstName,
                    lastName: lastName,
                    sport: "football",
                    position: position,
                    schoolName: schoolName,
                    schoolCity: schoolCity,
                    schoolState: schoolState,
                    graduationYear: graduationYear,
                    stats: parsedStats
                )
                if !bio.isEmpty {
                    try await athleteService.updateBio(bio)
                }
                try await athleteService.updatePhysical(
                    heightInches: totalHeightInches,
                    weightLbs: weightLbs
                )
                if let contactInfo = buildContactInfo() {
                    try await athleteService.updateContactInfo(contactInfo)
                }
                // Upload profile photo if one was selected
                if let imageData = selectedImageData,
                   let compressed = compressForUpload(imageData),
                   let profileId = athleteService.profile?.userId {
                    try? await athleteService.uploadProfileImage(userId: profileId, imageData: compressed)
                }
                appState.completeOnboarding()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - US States

struct USStates {
    struct State { let code: String; let name: String }
    static let all: [State] = [
        .init(code: "AL", name: "Alabama"), .init(code: "AK", name: "Alaska"),
        .init(code: "AZ", name: "Arizona"), .init(code: "AR", name: "Arkansas"),
        .init(code: "CA", name: "California"), .init(code: "CO", name: "Colorado"),
        .init(code: "CT", name: "Connecticut"), .init(code: "DE", name: "Delaware"),
        .init(code: "FL", name: "Florida"), .init(code: "GA", name: "Georgia"),
        .init(code: "HI", name: "Hawaii"), .init(code: "ID", name: "Idaho"),
        .init(code: "IL", name: "Illinois"), .init(code: "IN", name: "Indiana"),
        .init(code: "IA", name: "Iowa"), .init(code: "KS", name: "Kansas"),
        .init(code: "KY", name: "Kentucky"), .init(code: "LA", name: "Louisiana"),
        .init(code: "ME", name: "Maine"), .init(code: "MD", name: "Maryland"),
        .init(code: "MA", name: "Massachusetts"), .init(code: "MI", name: "Michigan"),
        .init(code: "MN", name: "Minnesota"), .init(code: "MS", name: "Mississippi"),
        .init(code: "MO", name: "Missouri"), .init(code: "MT", name: "Montana"),
        .init(code: "NE", name: "Nebraska"), .init(code: "NV", name: "Nevada"),
        .init(code: "NH", name: "New Hampshire"), .init(code: "NJ", name: "New Jersey"),
        .init(code: "NM", name: "New Mexico"), .init(code: "NY", name: "New York"),
        .init(code: "NC", name: "North Carolina"), .init(code: "ND", name: "North Dakota"),
        .init(code: "OH", name: "Ohio"), .init(code: "OK", name: "Oklahoma"),
        .init(code: "OR", name: "Oregon"), .init(code: "PA", name: "Pennsylvania"),
        .init(code: "RI", name: "Rhode Island"), .init(code: "SC", name: "South Carolina"),
        .init(code: "SD", name: "South Dakota"), .init(code: "TN", name: "Tennessee"),
        .init(code: "TX", name: "Texas"), .init(code: "UT", name: "Utah"),
        .init(code: "VT", name: "Vermont"), .init(code: "VA", name: "Virginia"),
        .init(code: "WA", name: "Washington"), .init(code: "WV", name: "West Virginia"),
        .init(code: "WI", name: "Wisconsin"), .init(code: "WY", name: "Wyoming"),
        .init(code: "DC", name: "Washington D.C."),
    ]
}
