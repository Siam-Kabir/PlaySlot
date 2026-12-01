import Foundation
import FirebaseFirestore

enum AccountRole: String {
    case student
    case admin

    var title: String { rawValue.capitalized }
}

struct Player: Identifiable {
    let id: String
    let name: String
    let email: String
    let role: AccountRole

    init?(document: DocumentSnapshot) {
        guard let data = document.data(),
              let name = data["name"] as? String,
              let email = data["email"] as? String,
              let rawRole = data["role"] as? String,
              let role = AccountRole(rawValue: rawRole) else { return nil }
        self.id = document.documentID
        self.name = name
        self.email = email
        self.role = role
    }
}

struct Ground: Identifiable, Hashable {
    var id = UUID().uuidString
    var name: String
    var sportType: String
    var location: String
    var description: String
    var latitude: Double
    var longitude: Double
    var isArchived = false

    var icon: String {
        switch sportType {
        case "Football": return "soccerball"
        case "Basketball": return "basketball"
        case "Tennis": return "tennisball"
        case "Badminton": return "figure.badminton"
        default: return "sportscourt"
        }
    }

    var fields: [String: Any] {
        [
            "id": id, "name": name, "sportType": sportType, "location": location,
            "description": description, "latitude": latitude, "longitude": longitude,
            "isArchived": isArchived
        ]
    }

    static func read(_ document: DocumentSnapshot) -> Ground? {
        guard let data = document.data(),
              let name = data["name"] as? String,
              let sport = data["sportType"] as? String,
              let location = data["location"] as? String,
              let description = data["description"] as? String,
              let latitude = data["latitude"] as? Double,
              let longitude = data["longitude"] as? Double,
              let isArchived = data["isArchived"] as? Bool else { return nil }

        return Ground(id: document.documentID, name: name, sportType: sport,
                      location: location, description: description, latitude: latitude,
                      longitude: longitude, isArchived: isArchived)
    }
}

struct Slot: Identifiable {
    let id: String
    let groundId: String
    let startTime: Date
    let endTime: Date
    let bookingId: String

    var isBooked: Bool { !bookingId.isEmpty }

    static func make(groundId: String, start: Date) -> Slot {
        let milliseconds = Int64(start.timeIntervalSince1970 * 1000)
        return Slot(id: "\(groundId)_\(milliseconds)", groundId: groundId,
                    startTime: start, endTime: start.addingTimeInterval(3600), bookingId: "")
    }

    var fields: [String: Any] {
        [
            "id": id, "groundId": groundId, "startTime": Timestamp(date: startTime),
            "endTime": Timestamp(date: endTime), "isBooked": isBooked, "bookingId": bookingId
        ]
    }

    static func read(_ document: DocumentSnapshot) -> Slot? {
        guard let data = document.data(),
              let groundId = data["groundId"] as? String,
              let start = data["startTime"] as? Timestamp,
              let end = data["endTime"] as? Timestamp,
              let bookingId = data["bookingId"] as? String else { return nil }
        return Slot(id: document.documentID, groundId: groundId, startTime: start.dateValue(),
                    endTime: end.dateValue(), bookingId: bookingId)
    }
}

struct Booking: Identifiable {
    let id: String
    let userId: String
    let groundId: String
    let slotId: String
    let groundName: String
    let startTime: Date
    let endTime: Date
    let status: String

    var isUpcoming: Bool { status == "confirmed" && startTime > Date() }

    var statusTitle: String {
        if status == "cancelled" { return "Cancelled" }
        if endTime <= Date() { return "Completed" }
        return "Confirmed"
    }

    static func read(_ document: DocumentSnapshot) -> Booking? {
        guard let data = document.data(),
              let userId = data["userId"] as? String,
              let groundId = data["groundId"] as? String,
              let slotId = data["slotId"] as? String,
              let groundName = data["groundName"] as? String,
              let start = data["startTime"] as? Timestamp,
              let end = data["endTime"] as? Timestamp,
              let status = data["status"] as? String else { return nil }

        return Booking(id: document.documentID, userId: userId, groundId: groundId,
                       slotId: slotId, groundName: groundName,
                       startTime: start.dateValue(), endTime: end.dateValue(), status: status)
    }
}

enum GroundTime {
    // This lab project schedules every ground in Bangladesh time.
    static let zone = TimeZone(identifier: "Asia/Dhaka") ?? TimeZone(secondsFromGMT: 21_600)!
    static let hours = 8..<20

    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    static func start(on day: Date, hour: Int) -> Date {
        calendar.startOfDay(for: day).addingTimeInterval(Double(hour) * 3600)
    }

    static func label(_ date: Date, format: String) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = zone
        formatter.dateFormat = format
        return formatter.string(from: date)
    }
}
