import FirebaseFirestore
import Foundation

enum BookingError: LocalizedError {
    case unavailable, past, missingGround, cannotCancel

    var errorDescription: String? {
        switch self {
        case .unavailable: return "This slot is no longer available. Choose another time."
        case .past: return "This time has already started."
        case .missingGround: return "This ground is no longer available."
        case .cannotCancel: return "This booking cannot be cancelled anymore."
        }
    }
}

struct BookingService {
    private var db: Firestore { PlaySlotFirebase.database }

    func grounds() async throws -> [Ground] {
        let result = try await db.collection("grounds").whereField("isArchived", isEqualTo: false)
            .getDocuments()
        return result.documents.compactMap(Ground.read).sorted { $0.name < $1.name }
    }

    func slots(for ground: Ground, on day: Date) async throws -> [Slot] {
        // Every hourly slot has a predictable ID, even before it is published.
        let slotIds = GroundTime.hours.map { hour in
            let start = GroundTime.start(on: day, hour: hour)
            return Slot.make(groundId: ground.id, start: start).id
        }
        let result = try await db.collection("slots")
            .whereField(FieldPath.documentID(), in: slotIds)
            .getDocuments()
        return result.documents.compactMap(Slot.read).sorted { $0.startTime < $1.startTime }
    }

    func bookings(userId: String? = nil) async throws -> [Booking] {
        var query: Query = db.collection("bookings")
        if let userId { query = query.whereField("userId", isEqualTo: userId) }
        let result = try await query.getDocuments()
        return result.documents.compactMap(Booking.read).sorted { $0.startTime > $1.startTime }
    }

    func book(slot: Slot, userId: String) async throws {
        let slotRef = db.collection("slots").document(slot.id)
        let groundRef = db.collection("grounds").document(slot.groundId)
        let bookingRef = db.collection("bookings").document()

        _ = try await db.runTransaction { transaction, errorPointer in
            do {
                let slotDocument = try transaction.getDocument(slotRef)
                let groundDocument = try transaction.getDocument(groundRef)
                guard let current = Slot.read(slotDocument), !current.isBooked else {
                    throw BookingError.unavailable
                }
                guard current.startTime > Date() else { throw BookingError.past }
                guard let ground = Ground.read(groundDocument), !ground.isArchived else {
                    throw BookingError.missingGround
                }

                // The slot and booking are committed together or neither is saved.
                transaction.updateData(["isBooked": true, "bookingId": bookingRef.documentID],
                                       forDocument: slotRef)
                transaction.setData([
                    "id": bookingRef.documentID, "userId": userId, "groundId": ground.id,
                    "slotId": current.id, "groundName": ground.name,
                    "startTime": Timestamp(date: current.startTime),
                    "endTime": Timestamp(date: current.endTime),
                    "status": "confirmed", "createdAt": FieldValue.serverTimestamp()
                ], forDocument: bookingRef)
                return nil
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }

    func cancel(_ booking: Booking) async throws {
        let bookingRef = db.collection("bookings").document(booking.id)
        let slotRef = db.collection("slots").document(booking.slotId)

        _ = try await db.runTransaction { transaction, errorPointer in
            do {
                let current = try transaction.getDocument(bookingRef)
                let slotDocument = try transaction.getDocument(slotRef)
                guard let booking = Booking.read(current), booking.isUpcoming,
                      Slot.read(slotDocument)?.bookingId == booking.id else {
                    throw BookingError.cannotCancel
                }

                transaction.updateData(["status": "cancelled"], forDocument: bookingRef)
                transaction.updateData(["isBooked": false, "bookingId": ""], forDocument: slotRef)
                return nil
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }

    func saveGround(_ ground: Ground) async throws {
        let reference = db.collection("grounds").document(ground.id)
        if try await reference.getDocument(source: .server).exists {
            var changes = ground.fields
            changes.removeValue(forKey: "isArchived")
            try await reference.updateData(changes)
        } else {
            try await reference.setData(ground.fields)
        }
    }

    func archiveGround(_ ground: Ground) async throws {
        try await db.collection("grounds").document(ground.id).updateData(["isArchived": true])
    }

    func addSlot(_ slot: Slot) async throws {
        guard slot.startTime > Date() else { throw BookingError.past }
        let reference = db.collection("slots").document(slot.id)
        _ = try await db.runTransaction { transaction, errorPointer in
            do {
                if try !transaction.getDocument(reference).exists {
                    transaction.setData(slot.fields, forDocument: reference)
                }
                return nil
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }

    func removeSlot(_ slot: Slot) async throws {
        // The Firestore rules reject deletion if the slot was booked in the meantime.
        try await db.collection("slots").document(slot.id).delete()
    }

    func addSampleGrounds() async throws {
        let samples = [
            Ground(id: "demo-football", name: "Campus Football Field", sportType: "Football",
                   location: "KUET campus, Khulna", description: "An outdoor field for casual games and practice.",
                   latitude: 22.9001, longitude: 89.5024),
            Ground(id: "demo-basketball", name: "Campus Basketball Court", sportType: "Basketball",
                   location: "KUET campus, Khulna", description: "An outdoor court for pickup games.",
                   latitude: 22.9008, longitude: 89.503)
        ]
        for ground in samples {
            let reference = db.collection("grounds").document(ground.id)
            _ = try await db.runTransaction { transaction, errorPointer in
                do {
                    if try !transaction.getDocument(reference).exists {
                        transaction.setData(ground.fields, forDocument: reference)
                    }
                    return nil
                } catch {
                    errorPointer?.pointee = error as NSError
                    return nil
                }
            }
        }
    }
}
