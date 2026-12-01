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

    private var firstName: String {
        player.name.split(separator: " ").first.map(String.init) ?? player.name
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Hi, \(firstName)").font(.subheadline.weight(.semibold))
                        .foregroundStyle(PlaySlotTheme.lime)
                    Text("Book your next game").font(.largeTitle.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("Pick a sports ground and find an open time.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .playSlotPanel()

                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Sports grounds").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 8)
                        if !grounds.isEmpty {
                            Text("\(grounds.count) \(grounds.count == 1 ? "ground" : "grounds")")
                                .font(.footnote).foregroundStyle(PlaySlotTheme.muted)
                        }
                    }

                    if loading && grounds.isEmpty {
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
                            HStack(spacing: 13) {
                                SportMark(icon: ground.icon)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(ground.name).font(.headline).foregroundStyle(PlaySlotTheme.ink)
                                    Text(ground.sportType).font(.caption.weight(.semibold))
                                        .foregroundStyle(PlaySlotTheme.forest)
                                    Label(ground.location, systemImage: "mappin")
                                        .font(.footnote).foregroundStyle(PlaySlotTheme.muted)
                                }
                                Spacer(minLength: 4)
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(PlaySlotTheme.forest)
                                    .accessibilityHidden(true)
                            }
                            .playSlotCard(inset: 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("ground-\(ground.id)")
                    }
                }

                if let ground = grounds.first {
                    WeatherCard(ground: ground, time: Date(), title: "Weather near \(ground.name)")
                }
            }
            .frame(maxWidth: 560)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .playSlotPage()
        .navigationTitle("Explore")
        .navigationBarTitleDisplayMode(.inline)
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
        let today = GroundTime.calendar.startOfDay(for: Date())
        let tomorrow = GroundTime.calendar.date(byAdding: .day, value: 1, to: today) ?? today

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 9) {
                    HStack(spacing: 11) {
                        SportMark(icon: ground.icon, onDark: true)
                        Text(ground.sportType).font(.subheadline.weight(.semibold))
                            .foregroundStyle(PlaySlotTheme.lime)
                    }
                    Text(ground.name).font(.title.bold()).accessibilityAddTraits(.isHeader)
                    Label(ground.location, systemImage: "mappin").font(.subheadline)
                    Text(ground.description).font(.footnote).foregroundStyle(.white.opacity(0.82))
                }
                .playSlotPanel()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Choose a time").font(.title2.bold()).accessibilityAddTraits(.isHeader)

                    HStack(spacing: 8) {
                        dateButton("Today", date: today)
                        dateButton("Tomorrow", date: tomorrow)
                    }
                    DatePicker("Booking date", selection: $day, in: today..., displayedComponents: .date)
                        .font(.subheadline.weight(.medium))
                        .environment(\.timeZone, GroundTime.zone)
                        .environment(\.calendar, GroundTime.calendar)
                        .disabled(busy)
                    Divider().overlay(PlaySlotTheme.border)
                    Text("1-hour slots · Bangladesh time").font(.footnote)
                        .foregroundStyle(PlaySlotTheme.muted)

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

                WeatherCard(ground: ground, time: forecastTime,
                            title: selected == nil ? "Ground forecast" : "Forecast for your slot")
            }
            .frame(maxWidth: 560)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .playSlotPage()
        .navigationTitle("Book a ground")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                if let selected {
                    Text(GroundTime.label(selected.startTime, format: "EEE, d MMM · h:mm a"))
                        .font(.footnote.weight(.semibold)).foregroundStyle(PlaySlotTheme.forest)
                }
                Button {
                    guard let selected else { return }
                    Task { await confirm(selected) }
                } label: {
                    if busy {
                        ProgressView().tint(.white)
                    } else {
                        Text("Confirm booking")
                    }
                }
                .buttonStyle(PlaySlotButton())
                .disabled(selected == nil || busy || loading)
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(PlaySlotTheme.background)
            .overlay(alignment: .top) { Divider().overlay(PlaySlotTheme.border) }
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

    private func dateButton(_ title: String, date: Date) -> some View {
        let picked = GroundTime.calendar.isDate(day, inSameDayAs: date)
        return Button {
            day = date
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(picked ? .white : PlaySlotTheme.forest)
                .background(picked ? PlaySlotTheme.forest : PlaySlotTheme.soft,
                            in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .disabled(busy)
        .accessibilityAddTraits(picked ? .isSelected : [])
    }

    private func slotButton(_ slot: Slot) -> some View {
        let past = slot.startTime <= Date()
        let unavailable = slot.isBooked || past
        let picked = slot.id == selectedId && !unavailable

        return Button {
            selectedId = slot.id
        } label: {
            VStack(spacing: 4) {
                Text(GroundTime.label(slot.startTime, format: "h:mm a"))
                    .font(.subheadline.bold().monospacedDigit())
                Text(past ? "Past" : (slot.isBooked ? "Booked" : (picked ? "Selected" : "Available")))
                    .font(.caption)
            }
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(picked ? .white : (unavailable ? PlaySlotTheme.muted : PlaySlotTheme.forest))
            .background(picked ? PlaySlotTheme.forest : (unavailable ? PlaySlotTheme.background : PlaySlotTheme.soft),
                        in: RoundedRectangle(cornerRadius: 11))
        }
        .buttonStyle(.plain)
        .disabled(unavailable || busy)
        .accessibilityIdentifier(unavailable ? "slot-unavailable" : "slot-available")
        .accessibilityAddTraits(picked ? .isSelected : [])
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
