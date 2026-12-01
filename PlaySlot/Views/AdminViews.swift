import SwiftUI

struct AdminView: View {
    let player: Player
    @State private var grounds: [Ground] = []
    @State private var bookingCount = 0
    @State private var loading = true
    @State private var addingSamples = false
    @State private var message: String?
    @State private var editor: Ground?
    @State private var toArchive: Ground?
    @State private var confirmingArchive = false

    var body: some View {
        NavigationStack {
            List {
                Section("Overview") {
                    if loading { ProgressView("Loading dashboard…") }
                    HStack(alignment: .top, spacing: 18) {
                        overviewCount(grounds.count, title: "Active grounds")
                        overviewCount(bookingCount, title: "Upcoming bookings")
                    }
                    .playSlotPanel()
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    NavigationLink {
                        BookingsView()
                    } label: {
                        Label("All bookings", systemImage: "calendar")
                    }
                }

                if let message {
                    Text(message).foregroundStyle(PlaySlotTheme.destructive)
                }

                Section("Manage grounds") {
                    Button {
                        editor = Ground(name: "", sportType: "Football", location: "", description: "",
                                        latitude: 0, longitude: 0)
                    } label: {
                        Label("Add ground", systemImage: "plus")
                    }
                    if grounds.isEmpty && !loading {
                        Text("No active grounds").foregroundStyle(PlaySlotTheme.muted)
                        Button("Add demo grounds") { Task { await addSamples() } }
                            .disabled(addingSamples)
                    }
                    ForEach(grounds) { ground in
                        VStack(alignment: .leading, spacing: 9) {
                            Text(ground.name).font(.headline)
                            Text("\(ground.sportType) · \(ground.location)").font(.footnote)
                                .foregroundStyle(PlaySlotTheme.muted)
                            NavigationLink("Manage time slots") { ManageSlotsView(ground: ground) }
                            Button("Edit ground") { editor = ground }.buttonStyle(.borderless)
                            Button("Remove ground", role: .destructive) {
                                toArchive = ground
                                confirmingArchive = true
                            }
                            .buttonStyle(.borderless)
                        }
                        .padding(.vertical, 5)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .playSlotPage()
            .navigationTitle("PlaySlot Admin")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink {
                        ProfileView(player: player)
                    } label: {
                        Image(systemName: "person.crop.circle").accessibilityLabel("Profile")
                    }
                }
            }
            .task { await load() }
            .refreshable { await load() }
            .sheet(item: $editor, onDismiss: { Task { await load() } }) { ground in
                GroundForm(ground: ground)
            }
            .confirmationDialog("Remove this ground?", isPresented: $confirmingArchive,
                                titleVisibility: .visible, presenting: toArchive) { ground in
                Button("Remove ground", role: .destructive) { Task { await archive(ground) } }
                Button("Keep ground", role: .cancel) {}
            } message: { _ in
                Text("This hides the ground from Explore and closes it to new bookings. Existing bookings remain in All bookings.")
            }
        }
    }

    private func overviewCount(_ count: Int, title: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(count.formatted()).font(.largeTitle.bold().monospacedDigit())
            Text(title).font(.footnote.weight(.semibold)).foregroundStyle(PlaySlotTheme.lime)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(count.formatted())
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            let service = BookingService()
            grounds = try await service.grounds()
            bookingCount = try await service.bookings().filter(\.isUpcoming).count
            message = nil
        } catch {
            if !Task.isCancelled { message = "Couldn't load dashboard data. Pull down to try again." }
        }
    }

    private func addSamples() async {
        guard !addingSamples else { return }
        addingSamples = true
        defer { addingSamples = false }
        do {
            try await BookingService().addSampleGrounds()
            await load()
            if grounds.isEmpty {
                message = "The demo grounds were previously removed. Add a new ground to get started."
            }
        } catch {
            message = error.localizedDescription
        }
    }

    private func archive(_ ground: Ground) async {
        do {
            try await BookingService().archiveGround(ground)
            await load()
        } catch {
            message = error.localizedDescription
        }
    }
}

struct GroundForm: View {
    @Environment(\.dismiss) private var dismiss
    @State private var ground: Ground
    @State private var latitude: String
    @State private var longitude: String
    @State private var saving = false
    @State private var message: String?

    private let editing: Bool
    private let sports = ["Football", "Basketball", "Cricket", "Badminton", "Tennis", "Other"]

    init(ground: Ground) {
        let hasName = !ground.name.isEmpty
        editing = hasName
        _ground = State(initialValue: ground)
        _latitude = State(initialValue: hasName ? String(ground.latitude) : "")
        _longitude = State(initialValue: hasName ? String(ground.longitude) : "")
    }

    private var validGround: Ground? {
        var result = ground
        result.name = ground.name.trimmingCharacters(in: .whitespacesAndNewlines)
        result.location = ground.location.trimmingCharacters(in: .whitespacesAndNewlines)
        result.description = ground.description.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...100).contains(result.name.count), (1...140).contains(result.location.count),
              (1...500).contains(result.description.count),
              let lat = Double(latitude.trimmingCharacters(in: .whitespaces)),
              let lon = Double(longitude.trimmingCharacters(in: .whitespaces)),
              (-90...90).contains(lat), (-180...180).contains(lon) else { return nil }
        result.latitude = lat
        result.longitude = lon
        return result
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Ground details") {
                    TextField("Name", text: $ground.name)
                    Picker("Sport", selection: $ground.sportType) {
                        ForEach(sports, id: \.self) { sport in Text(sport) }
                    }
                    TextField("Location", text: $ground.location)
                    TextField("Short description", text: $ground.description, axis: .vertical)
                        .lineLimit(2...4)
                }
                Section {
                    TextField("Latitude", text: $latitude).keyboardType(.numbersAndPunctuation)
                    TextField("Longitude", text: $longitude).keyboardType(.numbersAndPunctuation)
                } header: {
                    Text("Weather coordinates")
                } footer: {
                    Text("Use decimal degrees, for example 22.9001 and 89.5024.")
                }
                if let message { Text(message).foregroundStyle(PlaySlotTheme.destructive) }
                Button {
                    guard let validGround else { return }
                    Task { await save(validGround) }
                } label: {
                    if saving { ProgressView().tint(.white) } else { Text("Save ground") }
                }
                .buttonStyle(PlaySlotButton())
                .disabled(validGround == nil || saving)
            }
            .navigationTitle(editing ? "Edit ground" : "New ground")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.disabled(saving)
                }
            }
            .interactiveDismissDisabled(saving)
        }
    }

    private func save(_ ground: Ground) async {
        guard !saving else { return }
        saving = true
        defer { saving = false }
        do {
            try await BookingService().saveGround(ground)
            dismiss()
        } catch {
            message = error.localizedDescription
        }
    }
}

struct ManageSlotsView: View {
    let ground: Ground
    @State private var day = GroundTime.calendar.startOfDay(for: Date())
    @State private var slots: [Slot] = []
    @State private var loading = true
    @State private var busy = false
    @State private var message: String?

    var body: some View {
        Form {
            Section {
                DatePicker("Date", selection: $day,
                           in: GroundTime.calendar.startOfDay(for: Date())..., displayedComponents: .date)
                    .environment(\.timeZone, GroundTime.zone)
                    .environment(\.calendar, GroundTime.calendar)
                    .disabled(busy)
            } header: {
                Text(ground.name)
            } footer: {
                Text("Publish one-hour slots from 8 AM to 8 PM in Bangladesh time.")
            }

            Section("Hourly slots") {
                if loading {
                    ProgressView("Loading slots…")
                } else {
                    ForEach(Array(GroundTime.hours), id: \.self) { hour in
                        hourRow(hour)
                    }
                }
            }
            if let message {
                Text(message).foregroundStyle(PlaySlotTheme.destructive)
            }
        }
        .navigationTitle("Manage slots")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: day) { await load() }
        .refreshable { await load() }
    }

    private func hourRow(_ hour: Int) -> some View {
        let start = GroundTime.start(on: day, hour: hour)
        let newSlot = Slot.make(groundId: ground.id, start: start)
        let existing = slots.first { $0.id == newSlot.id }

        return HStack {
            Text(GroundTime.label(start, format: "h:mm a"))
            Spacer()
            if start <= Date() {
                Text("Past").foregroundStyle(PlaySlotTheme.muted)
            } else if let existing {
                if existing.isBooked {
                    Text("Booked").foregroundStyle(PlaySlotTheme.muted)
                } else {
                    Button("Unpublish", role: .destructive) { Task { await change(existing, publish: false) } }
                        .disabled(busy)
                }
            } else {
                Button("Publish") { Task { await change(newSlot, publish: true) } }
                    .disabled(busy || message != nil)
            }
        }
    }

    private func load() async {
        let requestedDay = day
        loading = true
        defer { if day == requestedDay && !Task.isCancelled { loading = false } }
        do {
            let result = try await BookingService().slots(for: ground, on: requestedDay)
            if day == requestedDay && !Task.isCancelled {
                slots = result
                message = nil
            }
        } catch {
            if day == requestedDay && !Task.isCancelled {
                slots = []
                message = "Couldn't load slots. Pull down to try again."
            }
        }
    }

    private func change(_ slot: Slot, publish: Bool) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            let service = BookingService()
            if publish {
                try await service.addSlot(slot)
            } else {
                try await service.removeSlot(slot)
            }
            await load()
        } catch {
            let errorMessage = error.localizedDescription
            await load()
            message = errorMessage
        }
    }
}
