@preconcurrency import CoreLocation
import SharedLogic
import SwiftUI

struct ProfileFormSheet: View {
    let editing: Profile?
    var onDelete: ((Profile) -> Void)?
    let onSave: (Profile) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @StateObject private var location = LocationService()
    @StateObject private var selectedLocation: ProfileLocation
    @State private var name: String
    @State private var coordinates: ProfileCoordinates?
    @State private var method: CalculationMethodKey
    @State private var madhab: AsrMadhab
    @State private var useLocationTimezone: Bool
    @State private var timezone: String
    @State private var hijriOffset: Int
    @State private var search = ""
    @State private var results: [ProfilePlace] = []
    @State private var isSearching: Bool
    @State private var searchStatus: String?

    init(editing: Profile? = nil, onDelete: ((Profile) -> Void)? = nil, onSave: @escaping (Profile) -> Void) {
        self.editing = editing
        self.onDelete = onDelete
        self.onSave = onSave
        let coordinates = editing.map { ProfileCoordinates(latitude: $0.latitude, longitude: $0.longitude) }
        _selectedLocation = StateObject(wrappedValue: ProfileLocation(place: editing.map {
            ProfilePlace(coordinates: ProfileCoordinates(latitude: $0.latitude, longitude: $0.longitude),
                         name: $0.locationName, timezone: $0.timezone)
        }))
        _name = State(initialValue: editing?.name ?? "")
        _coordinates = State(initialValue: coordinates)
        _isSearching = State(initialValue: coordinates == nil)
        _method = State(initialValue: editing?.calculationMethod ?? .mwl)
        _madhab = State(initialValue: editing?.asrMadhab ?? .shafii)
        _useLocationTimezone = State(initialValue: editing?.useLocationTimezone ?? true)
        _timezone = State(initialValue: editing?.timezone ?? "")
        _hijriOffset = State(initialValue: editing.map {
            HijriCalendar.effectiveOffset($0.hijriOffset, monthKey: $0.hijriOffsetMonthKey,
                                         on: CalendarDate.from(AppClock.now, in: $0.effectiveTimeZone), in: $0.effectiveTimeZone)
        } ?? 0)
    }

    // Same fields in the same order as Android's ProfileFormSheet (DESIGN.md §17); only the
    // chrome is native: Cancel and Save sit in the navigation bar.
    var body: some View {
        let palette = NeutralPalette(scheme: scheme)
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name, prompt: Text("Name").foregroundStyle(palette.muted)).font(AynamaFont.bodyLG)
                        .textInputAutocapitalization(.words).fieldBox().accessibilityIdentifier("profile-name")
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 11, leading: 16, bottom: 0, trailing: 16))
                    if !isSearching, coordinates != nil {
                        HStack(spacing: 12) {
                            Image(systemName: "mappin").foregroundStyle(palette.muted)
                            Text(selectedPlace?.name ?? (selectedLocation.isResolving ? "Finding city…" : "Location selected"))
                                .accessibilityIdentifier("profile-location-name")
                            Spacer()
                            Button("Change") { startSearch() }.buttonStyle(.borderless).foregroundStyle(palette.accent)
                        }.frame(minHeight: 44)
                    } else {
                        TextField("City or location", text: $search, prompt: Text("City or location").foregroundStyle(palette.muted))
                            .fieldBox().accessibilityIdentifier("profile-city")
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 11, leading: 16, bottom: 0, trailing: 16))
                        if let searchStatus {
                            Text(searchStatus).font(AynamaFont.bodySM).foregroundStyle(palette.muted)
                                .accessibilityIdentifier("profile-search-status")
                        }
                        ForEach(Array(results.enumerated()), id: \.offset) { _, place in
                            Button(place.name ?? "Location selected") { choose(place) }.frame(minHeight: 44)
                        }
                        Button { location.locate() } label: {
                            Label(location.isLocating ? "Finding your location…" : "Use current location", systemImage: "location")
                                .frame(minHeight: 44)
                        }.disabled(location.isLocating)
                        if let error = location.error { Text(error).font(AynamaFont.bodySM).foregroundStyle(palette.muted) }
                        if coordinates != nil {
                            Button("Keep previous location") { endSearch() }.frame(minHeight: 44)
                                .accessibilityIdentifier("profile-keep-location")
                        }
                    }
                    if !timezone.isEmpty {
                        Toggle(isOn: $useLocationTimezone) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Use location time zone")
                                Text(timezone).font(AynamaFont.bodySM).foregroundStyle(palette.muted)
                            }
                        }.accessibilityIdentifier("profile-location-time-zone")
                    }
                } header: {
                    Text(editing == nil ? "New profile" : "Edit profile").font(AynamaFont.displayMD).textCase(nil)
                        .foregroundStyle(palette.foreground)
                }
                .listRowBackground(Color.clear)
                Section {
                    Picker("Calculation method", selection: $method) {
                        ForEach(CalculationMethodKey.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    Picker("Asr school", selection: $madhab) {
                        Text("Shāfiʻī").tag(AsrMadhab.shafii)
                        Text("Ḥanafī").tag(AsrMadhab.hanafi)
                    }.pickerStyle(.segmented).padding(.vertical, 8)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Hijri date adjustment")
                        Text("Shifts the Hijri date and Ramadan for local moon sighting. 0 keeps the calculated date; + starts the month earlier, − later.")
                            .font(AynamaFont.bodySM).foregroundStyle(palette.muted)
                        Picker("Hijri date adjustment", selection: $hijriOffset) {
                            ForEach(-2...2, id: \.self) { value in
                                Text(value < 0 ? "−\(abs(value))" : value > 0 ? "+\(value)" : "0").tag(value)
                            }
                        }.pickerStyle(.segmented).accessibilityIdentifier("profile-hijri-adjustment")
                    }.padding(.vertical, 8)
                }
                .listRowBackground(Color.clear)
                if let editing, let onDelete {
                    Section {
                        Button("Delete profile", role: .destructive) { onDelete(editing); dismiss() }
                            .foregroundStyle(palette.destructive).frame(minHeight: 44)
                    }.listRowBackground(Color.clear)
                }
            }
            .listSectionSpacing(.compact)
            .neutralSurface()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.font(AynamaFont.body).foregroundStyle(palette.foreground) }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.font(AynamaFont.body).foregroundStyle(palette.foreground).disabled(!isValid) }
            }
            .task(id: search) { await findPlaces() }
            .task(id: coordinates) {
                guard let coordinates else { return }
                // Name lookup is independent of the user's calculation/time-zone settings.
                await selectedLocation.resolve(coordinates)
            }
            .onChange(of: location.location) { _, fix in
                guard let fix else { return }
                coordinates = ProfileCoordinates(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude)
                timezone = TimeZone.current.identifier
                useLocationTimezone = true
                endSearch()
            }
            .onDisappear { location.stop() }
        }
        .adaptiveSheet([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(palette.background)
    }

    // While searching, Save waits for a pick, so a half-typed city never saves the old location.
    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && coordinates != nil && !isSearching
    }
    private var selectedPlace: ProfilePlace? {
        selectedLocation.place?.coordinates == coordinates ? selectedLocation.place : nil
    }

    private func startSearch() {
        isSearching = true
        search = ""
        results = []
        searchStatus = nil
    }
    private func endSearch() {
        isSearching = false
        search = ""
        results = []
        searchStatus = nil
    }
    private func choose(_ place: ProfilePlace) {
        selectedLocation.select(place)
        coordinates = place.coordinates
        timezone = place.timezone ?? ""
        useLocationTimezone = !timezone.isEmpty
        endSearch()
    }
    // Same messages as Android's sheet (DESIGN.md §17).
    private func findPlaces() async {
        results = []
        searchStatus = nil
        guard search.trimmingCharacters(in: .whitespaces).count >= 3 else { return }
        let query = search
        try? await Task.sleep(for: .milliseconds(400))
        guard !Task.isCancelled else { return }
        searchStatus = LocationSearchStatus.searching
        let places = try? await ProfilePlace.search(query)
        guard !Task.isCancelled, query == search else { return }
        results = places ?? []
        searchStatus = places.map { $0.isEmpty ? LocationSearchStatus.noMatches : nil } ?? LocationSearchStatus.failed
    }
    private func save() {
        guard let coordinates else { return }
        var profile = editing ?? Profile(name: "", latitude: 0, longitude: 0, calculationMethod: .mwl, asrMadhab: .shafii)
        profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.latitude = coordinates.latitude
        profile.longitude = coordinates.longitude
        profile.locationName = selectedPlace?.name
        profile.calculationMethod = method
        profile.asrMadhab = madhab
        // Keep the detected zone when the toggle is off, so enabling it later remains possible.
        profile.timezone = timezone
        profile.useLocationTimezone = useLocationTimezone && !timezone.isEmpty
        profile.setHijriAdjustment(hijriOffset, now: AppClock.now)
        onSave(profile)
        dismiss()
    }
}

enum LocationSearchStatus {
    static let searching = "Finding locations…"
    static let noMatches = "No places match that name."
    static let failed = "Couldn't search right now. Check your connection, or use your current location."
}

extension CalculationMethodKey {
    var displayName: String {
        switch self {
        case .mwl: "Muslim World League"
        case .isna: "ISNA (North America)"
        case .ummAlQura: "Umm al-Qurā"
        case .egyptian: "Egyptian General Authority"
        case .karachi: "University of Karachi"
        case .dubai: "Dubai"
        case .moonSightingCommittee: "Moon Sighting Committee"
        case .kuwait: "Kuwait"
        case .qatar: "Qatar"
        case .singapore: "Singapore"
        }
    }
    var shortName: String {
        switch self {
        case .mwl: "MWL"
        case .isna: "ISNA"
        case .ummAlQura: "Umm al-Qurā"
        case .egyptian: "Egyptian"
        case .karachi: "Karachi"
        case .dubai: "Dubai"
        case .moonSightingCommittee: "MSC"
        case .kuwait: "Kuwait"
        case .qatar: "Qatar"
        case .singapore: "Singapore"
        }
    }
}
