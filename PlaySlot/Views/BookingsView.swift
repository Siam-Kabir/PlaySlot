import SwiftUI

struct BookingsView: View {
    var userId: String? = nil

    @State private var bookings: [Booking] = []
    @State private var loading = true
    @State private var cancelling = false
    @State private var toCancel: Booking?
    @State private var showConfirmation = false
    @State private var message: String?

    var body: some View {
        List {
            if loading && bookings.isEmpty {
                ProgressView("Loading bookings…")
            } else if let message {
                Section {
                    Text(message).foregroundStyle(PlaySlotTheme.destructive)
                    Button("Refresh bookings") { Task { await load() } }
                }
            } else if bookings.isEmpty {
                ScreenMessage(title: "No bookings yet", detail: "Reservations will appear here.", icon: "calendar")
            }

            let upcoming = bookings.filter(\.isUpcoming)
            let history = bookings.filter { !$0.isUpcoming }
            if !upcoming.isEmpty {
                Section("Upcoming") {
                    ForEach(upcoming.reversed()) { booking in bookingRow(booking) }
                }
            }
            if !history.isEmpty {
                Section("History") {
                    ForEach(history) { booking in bookingRow(booking) }
                }
            }
        }
        .navigationTitle(userId == nil ? "All bookings" : "My bookings")
        .task { await load() }
        .refreshable { await load() }
        .confirmationDialog("Cancel this booking?", isPresented: $showConfirmation,
                            titleVisibility: .visible, presenting: toCancel) { booking in
            Button("Cancel booking", role: .destructive) { Task { await cancel(booking) } }
            Button("Keep booking", role: .cancel) {}
        } message: { _ in
            Text("This makes the slot available to other students.")
        }
    }

    private func bookingRow(_ booking: Booking) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(booking.groundName).font(.headline)
            Text(GroundTime.label(booking.startTime, format: "EEE, d MMM yyyy"))
            Text("\(GroundTime.label(booking.startTime, format: "h:mm a")) – \(GroundTime.label(booking.endTime, format: "h:mm a"))")
            Text(booking.statusTitle).font(.caption.weight(.semibold))
                .foregroundStyle(booking.status == "cancelled" ? PlaySlotTheme.muted : PlaySlotTheme.forest)
            if userId == nil {
                Text("Account UID: \(booking.userId)").font(.caption).foregroundStyle(PlaySlotTheme.muted)
                    .textSelection(.enabled)
            }
            if booking.isUpcoming {
                Button("Cancel booking", role: .destructive) {
                    toCancel = booking
                    showConfirmation = true
                }
                .buttonStyle(.borderless)
                .disabled(cancelling)
            }
        }
        .padding(.vertical, 6)
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            bookings = try await BookingService().bookings(userId: userId)
            message = nil
        } catch {
            if !Task.isCancelled { message = "Couldn't load bookings. Please try again." }
        }
    }

    private func cancel(_ booking: Booking) async {
        guard !cancelling else { return }
        cancelling = true
        defer { cancelling = false }
        do {
            try await BookingService().cancel(booking)
            await load()
        } catch {
            message = error.localizedDescription
        }
    }
}
