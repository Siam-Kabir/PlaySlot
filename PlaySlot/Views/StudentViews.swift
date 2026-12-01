import SwiftUI

struct StudentTabs: View {
    let player: Player

    var body: some View {
        TabView {
            NavigationStack { ExploreView(player: player) }
                .tabItem { Label("Explore", systemImage: "sportscourt") }
            NavigationStack { BookingsView(userId: player.id) }
                .tabItem { Label("Bookings", systemImage: "calendar") }
            NavigationStack { ProfileView(player: player) }
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
        }
    }
}

struct ExploreView: View {
    let player: Player
    @State private var grounds: [Ground] = []
    @State private var loading = true
    @State private var message: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Hi, \(player.name.split(separator: " ").first.map(String.init) ?? player.name)")
                    .font(.title2.bold())
                Text("Find a ground and book your next game.")
                    .foregroundStyle(PlaySlotTheme.muted)

                if let ground = grounds.first {
                    WeatherCard(ground: ground, time: Date(), title: "Weather near \(ground.name)")
                }

                Text("Sports grounds").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                if loading {
                    ProgressView("Loading grounds…")
                } else if let message {
                    ScreenMessage(title: "Couldn't load grounds", detail: message, icon: "wifi.exclamationmark")
                    Button("Try again") { Task { await load() } }
                } else if grounds.isEmpty {
                    ScreenMessage(title: "No grounds yet",
                                  detail: "Grounds will appear when an admin adds them.",
                                  icon: "sportscourt")
                }

                ForEach(grounds) { ground in
                    NavigationLink {
                        GroundDetailsView(ground: ground, player: player)
                    } label: {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: ground.icon)
                                    .font(.title2)
                                    .foregroundStyle(PlaySlotTheme.forest)
                                    .frame(width: 45, height: 45)
                                    .background(PlaySlotTheme.soft, in: RoundedRectangle(cornerRadius: 10))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(ground.name).font(.headline).foregroundStyle(PlaySlotTheme.ink)
                                    Text(ground.sportType).font(.footnote).foregroundStyle(PlaySlotTheme.forest)
                                    Label(ground.location, systemImage: "mappin")
                                        .font(.footnote).foregroundStyle(PlaySlotTheme.muted)
                                }
                                Spacer(minLength: 0)
                            }
                            Divider()
                            HStack {
                                Text("View slots")
                                Spacer()
                                Image(systemName: "arrow.right")
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(PlaySlotTheme.forest)
                        }
                        .playSlotCard()
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("ground-\(ground.id)")
                }
            }
            .padding(20)
        }
        .playSlotPage()
        .navigationTitle("Explore")
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            grounds = try await BookingService().grounds()
            message = nil
        } catch {
            if !Task.isCancelled { message = "Check your connection and try again." }
        }
    }
}

struct GroundDetailsView: View {
    let ground: Ground
    let player: Player

    @State private var day = GroundTime.calendar.startOfDay(for: Date())
    @State private var slots: [Slot] = []
    @State private var selectedId: String?
    @State private var loading = true
    @State private var busy = false
    @State private var loadError: String?
    @State private var feedback: String?
    @State private var showFeedback = false

    private var selected: Slot? {
        slots.first { $0.id == selectedId && !$0.isBooked && $0.startTime > Date() }
    }

    private var forecastTime: Date {
        selected?.startTime ?? (GroundTime.calendar.isDateInToday(day)
            ? Date() : GroundTime.start(on: day, hour: 12))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Label(ground.sportType, systemImage: ground.icon)
                        .font(.subheadline.weight(.semibold)).foregroundStyle(PlaySlotTheme.forest)
                    Text(ground.name).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                    Label(ground.location, systemImage: "mappin").foregroundStyle(PlaySlotTheme.muted)
                    Text(ground.description)
                }
                WeatherCard(ground: ground, time: forecastTime,
                            title: selected == nil ? "Ground forecast" : "Forecast for your slot")

                VStack(alignment: .leading, spacing: 12) {
                    Text("Choose a time").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    DatePicker("Booking date", selection: $day,
                               in: GroundTime.calendar.startOfDay(for: Date())..., displayedComponents: .date)
                        .environment(\.timeZone, GroundTime.zone)
                        .environment(\.calendar, GroundTime.calendar)
                        .disabled(busy)
                    Text("One-hour slots · Bangladesh time").font(.footnote).foregroundStyle(PlaySlotTheme.muted)
                    if loading {
                        ProgressView("Checking slots…")
                    } else if let loadError {
                        Text(loadError).font(.footnote).foregroundStyle(PlaySlotTheme.destructive)
                        Button("Try again") { Task { await loadSlots() } }
                    } else if slots.isEmpty {
                        Text("No slots are published for this date.").foregroundStyle(PlaySlotTheme.muted)
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 102), spacing: 8)], spacing: 8) {
                            ForEach(slots) { slot in slotButton(slot) }
                        }
                    }
                }
                .playSlotCard()
            }
            .padding(20)
        }
        .playSlotPage()
        .navigationTitle("Book a ground")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button {
                guard let selected else { return }
                Task { await confirm(selected) }
            } label: {
                if busy { ProgressView().tint(.white) } else { Text("Confirm booking") }
            }
            .buttonStyle(PlaySlotButton())
            .disabled(selected == nil || busy || loading)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(PlaySlotTheme.background)
        }
        .onChange(of: day) { _ in
            selectedId = nil
            slots = []
            loading = true
        }
        .task(id: day) { await loadSlots() }
        .alert("Booking", isPresented: $showFeedback) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(feedback ?? "")
        }
    }

    private func slotButton(_ slot: Slot) -> some View {
        let past = slot.startTime <= Date()
        let unavailable = slot.isBooked || past
        let picked = slot.id == selectedId && !unavailable

        return Button {
            selectedId = slot.id
        } label: {
            VStack(spacing: 4) {
                Text(GroundTime.label(slot.startTime, format: "h:mm a")).font(.subheadline.bold())
                Text(past ? "Past" : (slot.isBooked ? "Booked" : (picked ? "Selected" : "Available")))
                    .font(.caption)
            }
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(picked ? .white : (unavailable ? PlaySlotTheme.muted : PlaySlotTheme.forest))
            .background(picked ? PlaySlotTheme.forest : (unavailable ? PlaySlotTheme.background : PlaySlotTheme.soft),
                        in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .disabled(unavailable || busy)
    }

    private func loadSlots() async {
        let requestedDay = day
        loading = true
        loadError = nil
        defer { if day == requestedDay && !Task.isCancelled { loading = false } }
        do {
            let result = try await BookingService().slots(for: ground, on: requestedDay)
            if day == requestedDay && !Task.isCancelled { slots = result }
        } catch {
            if day == requestedDay && !Task.isCancelled {
                slots = []
                loadError = "Couldn't load availability. Check your connection or database setup."
            }
        }
    }

    private func confirm(_ slot: Slot) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            try await BookingService().book(slot: slot, userId: player.id)
            feedback = "Confirmed for \(GroundTime.label(slot.startTime, format: "EEE, d MMM, h:mm a"))."
        } catch {
            feedback = error.localizedDescription
        }
        selectedId = nil
        await loadSlots()
        showFeedback = true
    }
}
