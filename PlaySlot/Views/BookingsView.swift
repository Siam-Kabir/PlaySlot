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
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if loading && bookings.isEmpty {
                    ProgressView("Loading bookings…")
                } else if let message {
                    Text(message).foregroundStyle(PlaySlotTheme.destructive)
                    Button("Refresh bookings") { Task { await load() } }
                } else if bookings.isEmpty {
                    ScreenMessage(title: "No bookings yet", detail: "Reservations will appear here.", icon: "calendar")
                }

                let upcoming = bookings.filter(\.isUpcoming)
                let history = bookings.filter { !$0.isUpcoming }

                if !upcoming.isEmpty {
                    Text("Upcoming").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    ForEach(upcoming.reversed()) { booking in bookingRow(booking) }
                }
                if !history.isEmpty {
                    Text("History").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    ForEach(history) { booking in bookingRow(booking) }
                }
            }
            .frame(maxWidth: 560)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .playSlotPage()
        .navigationBarTitleDisplayMode(.inline)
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
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .center, spacing: 13) {
                VStack(spacing: 1) {
                    Text(GroundTime.label(booking.startTime, format: "d"))
                        .font(.title2.bold().monospacedDigit())
                    Text(GroundTime.label(booking.startTime, format: "MMM").uppercased())
                        .font(.caption2.weight(.semibold))
                }
                .accessibilityHidden(true)
                .frame(width: 56, height: 58)
                .foregroundStyle(PlaySlotTheme.forest)
                .background(PlaySlotTheme.soft, in: RoundedRectangle(cornerRadius: 13))

                VStack(alignment: .leading, spacing: 5) {
                    Text(booking.groundName).font(.headline)
                    Text(GroundTime.label(booking.startTime, format: "EEE, d MMM yyyy"))
                    Text("\(GroundTime.label(booking.startTime, format: "h:mm a")) – \(GroundTime.label(booking.endTime, format: "h:mm a"))")
                }
                .font(.subheadline)
                .foregroundStyle(PlaySlotTheme.ink)
                Spacer(minLength: 0)
            }

            HStack {
                Text(booking.statusTitle)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(PlaySlotTheme.soft, in: Capsule())
                    .foregroundStyle(booking.status == "cancelled" ? PlaySlotTheme.muted : PlaySlotTheme.forest)
                Spacer(minLength: 6)
                if booking.isUpcoming {
                    Button("Cancel booking", role: .destructive) {
                        toCancel = booking
                        showConfirmation = true
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PlaySlotTheme.destructive)
                    .buttonStyle(.plain)
                    .disabled(cancelling)
                }
            }

            if userId == nil {
                Text("Account UID: \(booking.userId)").font(.caption).foregroundStyle(PlaySlotTheme.muted)
                    .textSelection(.enabled)
            }
        }
        .playSlotCard()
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
