import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/lane_model.dart';
import '../../models/booking_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';

class BookingDialog extends StatefulWidget {
  final LaneModel lane;
  final DateTime date;
  final UserModel user;
  final BookingModel? existingBooking;

  const BookingDialog({Key? key, required this.lane, required this.date, required this.user, this.existingBooking}) : super(key: key);

  @override
  _BookingDialogState createState() => _BookingDialogState();
}

class _BookingDialogState extends State<BookingDialog> {
  String? _selectedStartTime;
  String? _selectedEndTime;
  final _descController = TextEditingController();
  bool _isLoading = false;
  bool _isFetchingBookings = true;
  String _errorMessage = '';

  List<String> _startTimes = [];
  List<String> _endTimes = [];
  List<BookingModel> _existingBookings = [];

  @override
  void initState() {
    super.initState();
    // Start times: 10:00 to 23:00
    for (int i = 10; i <= 23; i++) {
      _startTimes.add('${i.toString().padLeft(2, '0')}:00');
    }
    // End times: 11:00 to 24:00
    for (int i = 11; i <= 24; i++) {
      _endTimes.add('${i.toString().padLeft(2, '0')}:00');
    }

    if (widget.existingBooking != null) {
      _selectedStartTime = widget.existingBooking!.startTime;
      _selectedEndTime = widget.existingBooking!.endTime;
      _descController.text = widget.existingBooking!.description;
    }

    _fetchExistingBookings();
  }

  void _fetchExistingBookings() async {
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    List<BookingModel> bookings = await firestoreService.getLanesBookingsForDate(widget.lane.id, widget.date);
    if (mounted) {
      setState(() {
        _existingBookings = bookings;
        _isFetchingBookings = false;
      });
    }
  }

  int _timeToMinutes(String time) {
    List<String> parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  bool _isTimeUnavailable(String timeStr, {bool isEndTime = false}) {
    int timeMin = _timeToMinutes(timeStr);
    int slotStartMin = isEndTime ? timeMin - 60 : timeMin;

    DateTime now = DateTime.now();
    if (widget.date.year == now.year && widget.date.month == now.month && widget.date.day == now.day) {
      int currentMin = now.hour * 60 + now.minute;
      if (slotStartMin <= currentMin) {
        return true;
      }
    }

    for (var b in _existingBookings) {
      if (widget.existingBooking != null && b.id == widget.existingBooking!.id) continue;
      
      int bStart = _timeToMinutes(b.startTime);
      int bEnd = _timeToMinutes(b.endTime);
      
      // If the time falls within a booked slot's duration
      if (slotStartMin >= bStart && slotStartMin < bEnd) return true;
    }
    return false;
  }

  String _formatTime(String time24) {
    if (time24 == '24:00') return '12:00 AM';
    final parts = time24.split(':');
    final time = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    int h = time.hour;
    String ampm = h >= 12 ? 'PM' : 'AM';
    if (h == 0) h = 12;
    if (h > 12) h -= 12;
    return '$h:${time.minute.toString().padLeft(2, '0')} $ampm';
  }

  void _submit() async {
    if (_selectedStartTime == null || _selectedEndTime == null) {
      setState(() { _errorMessage = 'Please select start and end times.'; });
      return;
    }

    // Validate times
    int startH = int.parse(_selectedStartTime!.split(':')[0]);
    int endH = int.parse(_selectedEndTime!.split(':')[0]);
    
    if (startH >= endH) {
      setState(() { _errorMessage = 'End time must be after start time.'; });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    
    String? error;
    if (widget.existingBooking == null) {
      BookingModel newBooking = BookingModel(
        id: '',
        userId: widget.user.uid,
        laneId: widget.lane.id,
        laneName: widget.lane.laneName,
        userName: widget.user.fullName,
        date: widget.date,
        startTime: _selectedStartTime!,
        endTime: _selectedEndTime!,
        description: _descController.text.trim(),
        status: 'pending',
      );
      error = await firestoreService.addBooking(newBooking);
    } else {
      BookingModel updatedBooking = BookingModel(
        id: widget.existingBooking!.id,
        userId: widget.existingBooking!.userId,
        laneId: widget.existingBooking!.laneId,
        laneName: widget.existingBooking!.laneName,
        userName: widget.existingBooking!.userName,
        date: widget.date,
        startTime: _selectedStartTime!,
        endTime: _selectedEndTime!,
        description: _descController.text.trim(),
        status: widget.existingBooking!.status,
      );
      error = await firestoreService.updateBooking(updatedBooking);
    }

    if (mounted) {
      setState(() { _isLoading = false; });
      if (error != null) {
        setState(() { _errorMessage = error!; });
      } else {
        Navigator.of(context).pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: EdgeInsets.zero,
      title: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.indigo.shade800,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_month, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text(widget.existingBooking == null ? 'Book ${widget.lane.laneName}' : 'Edit Booking', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))),
          ],
        ),
      ),
      content: _isFetchingBookings 
          ? SizedBox(height: 100, child: Center(child: CircularProgressIndicator())) 
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.indigo.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.today, size: 20, color: Colors.indigo.shade800),
                        SizedBox(width: 8),
                        Text(DateFormat("EEEE, MMM d, yyyy").format(widget.date), style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo.shade900)),
                      ],
                    ),
                  ),
                  SizedBox(height: 20),
                  if (_errorMessage.isNotEmpty)
                    Container(
                      padding: EdgeInsets.all(12),
                      margin: EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: Colors.red, size: 20),
                          SizedBox(width: 8),
                          Expanded(child: Text(_errorMessage, style: TextStyle(color: Colors.red, fontSize: 13))),
                        ],
                      ),
                    ),
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Start Time',
                      prefixIcon: Icon(Icons.schedule, color: Colors.indigo.shade300),
                    ),
                    value: _selectedStartTime,
                    items: _startTimes.map((time) {
                      bool isUnavailable = _isTimeUnavailable(time);
                      return DropdownMenuItem(
                        value: time,
                        enabled: !isUnavailable,
                        child: Text(isUnavailable ? '${_formatTime(time)} (Unavailable)' : _formatTime(time), style: TextStyle(color: isUnavailable ? Colors.grey : Colors.black, decoration: isUnavailable ? TextDecoration.lineThrough : null)),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedStartTime = val),
                  ),
                  SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'End Time',
                      prefixIcon: Icon(Icons.schedule, color: Colors.indigo.shade300),
                    ),
                    value: _selectedEndTime,
                    items: _endTimes.map((time) {
                      bool isUnavailable = _isTimeUnavailable(time, isEndTime: true);
                      return DropdownMenuItem(
                        value: time,
                        enabled: !isUnavailable,
                        child: Text(isUnavailable ? '${_formatTime(time)} (Unavailable)' : _formatTime(time), style: TextStyle(color: isUnavailable ? Colors.grey : Colors.black, decoration: isUnavailable ? TextDecoration.lineThrough : null)),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedEndTime = val),
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: _descController,
                    decoration: InputDecoration(
                      labelText: 'Purpose / Description',
                      prefixIcon: Icon(Icons.description_outlined, color: Colors.indigo.shade300),
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
      actionsPadding: EdgeInsets.all(16),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context), 
          child: Text('Cancel', style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.bold))
        ),
        if (!_isFetchingBookings)
          ElevatedButton(
            onPressed: _isLoading ? null : _submit,
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: _isLoading ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(widget.existingBooking == null ? 'Confirm' : 'Update'),
          )
      ],
    );
  }
}
