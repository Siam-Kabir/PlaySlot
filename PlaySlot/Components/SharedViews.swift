import SwiftUI

struct ScreenMessage: View {
    let title: String
    let detail: String
    let icon: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(PlaySlotTheme.forest)
                .frame(width: 48, height: 48)
                .background(PlaySlotTheme.soft, in: RoundedRectangle(cornerRadius: 12))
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
        VStack(alignment: .leading, spacing: 9) {
            Text(title).font(.subheadline.weight(.semibold))
            if loading {
                ProgressView("Loading forecast…").font(.footnote)
            } else if let forecast {
                Label {
                    Text("\(forecast.temperature, specifier: "%.0f")°C · \(forecast.condition)")
                        .font(.headline)
                } icon: {
                    Image(systemName: forecast.icon).foregroundStyle(PlaySlotTheme.forest)
                }
                Text("\(forecast.rainChance)% precipitation chance · \(forecast.advice)")
                    .font(.footnote)
            } else {
                Text(failed ? "Couldn't load the forecast. You can still book."
                     : "No forecast is available for this hour.")
                    .font(.footnote)
            }
            Text("Open-Meteo · \(GroundTime.label(time, format: "EEE, h a"))")
                .font(.caption).foregroundStyle(PlaySlotTheme.muted)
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
