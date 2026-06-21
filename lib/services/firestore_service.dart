import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/lane_model.dart';
import '../models/booking_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- Users ---
  Stream<List<UserModel>> getAllUsers() {
    return _db.collection('users').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => UserModel.fromMap(doc.data(), doc.id)).toList());
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) {
    return _db.collection('users').doc(uid).update(data);
  }

  // --- Lanes ---

  Stream<List<LaneModel>> getLanes() {
    return _db.collection('lanes').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => LaneModel.fromMap(doc.data(), doc.id)).toList());
  }

  Future<void> addLane(LaneModel lane) {
    return _db.collection('lanes').add(lane.toMap());
  }

  Future<void> updateLane(LaneModel lane) {
    return _db.collection('lanes').doc(lane.id).update(lane.toMap());
  }

  Future<void> deleteLane(String laneId) {
    return _db.collection('lanes').doc(laneId).delete();
  }

  // --- Bookings ---

  Stream<List<BookingModel>> getUserBookings(String userId) {
    return _db
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          var list = snapshot.docs.map((doc) => BookingModel.fromMap(doc.data(), doc.id)).toList();
          list.sort((a, b) {
            int dateCmp = b.date.compareTo(a.date);
            if (dateCmp != 0) return dateCmp;
            return b.startTime.compareTo(a.startTime);
          });
          return list;
        });
  }

  Stream<List<BookingModel>> getAllBookings() {
    return _db
        .collection('bookings')
        .snapshots()
        .map((snapshot) {
          var list = snapshot.docs.map((doc) => BookingModel.fromMap(doc.data(), doc.id)).toList();
          list.sort((a, b) {
            int dateCmp = b.date.compareTo(a.date);
            if (dateCmp != 0) return dateCmp;
            return b.startTime.compareTo(a.startTime);
          });
          return list;
        });
  }

  Future<String?> addBooking(BookingModel booking) async {
    try {
      // Basic overlap check
      // Normalize dates to midnight for comparison
      DateTime startOfDay = DateTime(booking.date.year, booking.date.month, booking.date.day);
      DateTime endOfDay = startOfDay.add(Duration(days: 1));

      QuerySnapshot overlapping = await _db
          .collection('bookings')
          .where('laneId', isEqualTo: booking.laneId)
          .get();

      bool hasOverlap = false;
      int newStartMin = _timeToMinutes(booking.startTime);
      int newEndMin = _timeToMinutes(booking.endTime);

      for (var doc in overlapping.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        
        // Filter out rejected bookings
        if (data['status'] == 'rejected') continue;

        // Filter by date locally to avoid composite index requirements
        DateTime docDate = (data['date'] as Timestamp).toDate();
        if (docDate.isBefore(startOfDay) || !docDate.isBefore(endOfDay)) {
          continue; // Skip if not on the same day
        }

        int existStartMin = _timeToMinutes(data['startTime']);
        int existEndMin = _timeToMinutes(data['endTime']);

        // Overlap logic: newStart < existEnd && newEnd > existStart
        if (newStartMin < existEndMin && newEndMin > existStartMin) {
          hasOverlap = true;
          break;
        }
      }

      if (hasOverlap) {
        return "Slot unavailable! Overlapping booking found.";
      }

      await _db.collection('bookings').add(booking.toMap());
      return null; // Null means success
    } catch (e) {
      print("Booking error: $e");
      return "An error occurred while booking.";
    }
  }

  Future<String?> updateBooking(BookingModel booking) async {
    try {
      // Basic overlap check ignoring the current booking
      DateTime startOfDay = DateTime(booking.date.year, booking.date.month, booking.date.day);
      DateTime endOfDay = startOfDay.add(Duration(days: 1));

      QuerySnapshot overlapping = await _db
          .collection('bookings')
          .where('laneId', isEqualTo: booking.laneId)
          .get();

      bool hasOverlap = false;
      int newStartMin = _timeToMinutes(booking.startTime);
      int newEndMin = _timeToMinutes(booking.endTime);

      for (var doc in overlapping.docs) {
        if (doc.id == booking.id) continue; // Skip current booking
        
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        if (data['status'] == 'rejected') continue;

        DateTime docDate = (data['date'] as Timestamp).toDate();
        if (docDate.isBefore(startOfDay) || !docDate.isBefore(endOfDay)) {
          continue;
        }

        int existStartMin = _timeToMinutes(data['startTime']);
        int existEndMin = _timeToMinutes(data['endTime']);

        if (newStartMin < existEndMin && newEndMin > existStartMin) {
          hasOverlap = true;
          break;
        }
      }

      if (hasOverlap) {
        return "Slot unavailable! Overlapping booking found.";
      }

      await _db.collection('bookings').doc(booking.id).update(booking.toMap());
      return null;
    } catch (e) {
      print("Update booking error: $e");
      return "An error occurred while updating booking.";
    }
  }

  Future<List<BookingModel>> getLanesBookingsForDate(String laneId, DateTime date) async {
    try {
      DateTime startOfDay = DateTime(date.year, date.month, date.day);
      DateTime endOfDay = startOfDay.add(Duration(days: 1));

      QuerySnapshot snap = await _db
          .collection('bookings')
          .where('laneId', isEqualTo: laneId)
          .get();
          
      List<BookingModel> bookings = [];
      for (var doc in snap.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        if (data['status'] == 'rejected') continue;

        DateTime docDate = (data['date'] as Timestamp).toDate();
        if (docDate.isBefore(startOfDay) || !docDate.isBefore(endOfDay)) {
          continue;
        }
        
        bookings.add(BookingModel.fromMap(data, doc.id));
      }
      return bookings;
    } catch (e) {
      print("Error getting lane bookings for date: $e");
      return [];
    }
  }

  Future<void> updateBookingStatus(String bookingId, String status) {
    return _db.collection('bookings').doc(bookingId).update({'status': status});
  }

  Future<void> cancelBooking(String bookingId) {
    return _db.collection('bookings').doc(bookingId).delete();
  }

  int _timeToMinutes(String time) {
    List<String> parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}
