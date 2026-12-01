import SwiftUI

struct SportMark: View {
    let icon: String
    var onDark = false

    var body: some View {
        Image(systemName: icon)
            .font(.title3.weight(.semibold))
            .foregroundStyle(onDark ? PlaySlotTheme.pine : PlaySlotTheme.forest)
            .frame(width: 46, height: 46)
            .background(onDark ? PlaySlotTheme.lime : PlaySlotTheme.soft,
                        in: RoundedRectangle(cornerRadius: 13))
            .accessibilityHidden(true)
    }
}

struct ScreenMessage: View {
    let title: String
    let detail: String
    let icon: String

    var body: some View {
        VStack(spacing: 10) {
            SportMark(icon: icon)
            Text(title).font(.headline)
            Text(detail).font(.subheadline).foregroundStyle(PlaySlotTheme.muted)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .playSlotCard()
    }
}

struct WeatherCard: View {
    let ground: Ground
    let time: Date
    let title: String

    @State private var forecast: Forecast?
    @State private var loading = true
    @State private var failed = false

    private var requestId: String {
        "\(ground.id)_\(ground.latitude)_\(ground.longitude)_\(Int(time.timeIntervalSince1970 / 3600))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title).font(.subheadline.weight(.semibold))
                Spacer(minLength: 8)
                Text(GroundTime.label(time, format: "EEE, h a"))
                    .font(.caption).foregroundStyle(PlaySlotTheme.muted)
            }
            if loading {
                ProgressView("Loading forecast…").font(.footnote)
            } else if let forecast {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: forecast.icon)
                        .font(.title2).foregroundStyle(PlaySlotTheme.forest)
                        .accessibilityHidden(true)
                    Text("\(forecast.temperature, specifier: "%.0f")°C")
                        .font(.title2.bold().monospacedDigit())
                    Text(forecast.condition)
                        .font(.footnote).foregroundStyle(PlaySlotTheme.muted)
                    Spacer(minLength: 0)
                }
                Text("\(forecast.rainChance)% rain chance. \(forecast.advice)")
                    .font(.footnote).foregroundStyle(PlaySlotTheme.muted)
            } else {
                Text(failed ? "Couldn't load the forecast. You can still book."
                     : "No forecast is available for this hour.")
                    .font(.footnote).foregroundStyle(PlaySlotTheme.muted)
            }
        }
        .playSlotCard(fill: PlaySlotTheme.soft)
        .task(id: requestId) {
            loading = true
            forecast = nil
            failed = false
            do {
                let result = try await WeatherService().forecast(for: ground, at: time)
                guard !Task.isCancelled else { return }
                forecast = result
            } catch {
                guard !Task.isCancelled else { return }
                failed = true
            }
            if !Task.isCancelled { loading = false }
        }
    }
}
