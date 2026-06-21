import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/user_model.dart';
import '../../models/lane_model.dart';
import '../../models/booking_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import 'booking_dialog.dart';
import 'profile_screen.dart';

class UserDashboard extends StatefulWidget {
  final UserModel user;

  const UserDashboard({Key? key, required this.user}) : super(key: key);

  @override
  _UserDashboardState createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  DateTime _selectedDate = DateTime.now();

  void _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.indigo.shade800,
              onPrimary: Colors.white,
              onSurface: Colors.indigo.shade900,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _showBookingDialog(LaneModel lane) async {
    bool? result = await showDialog(
      context: context,
      builder: (context) => BookingDialog(lane: lane, date: _selectedDate, user: widget.user),
    );
    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Booking submitted successfully!')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text('Hi, ${widget.user.fullName.split(' ').first} \uD83D\uDC4B'),
        actions: [
          IconButton(
            icon: Icon(Icons.person),
            tooltip: 'Profile',
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen(user: widget.user)));
            },
          ),
          IconButton(
            icon: Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => authService.signOut(),
          )
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.blue.shade50,
              Colors.indigo.shade100,
              Colors.blue.shade50,
            ],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
          bool isMobile = constraints.maxWidth < 700;

          Widget mainContent = Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [Colors.indigo.shade600, Colors.indigo.shade800]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.indigo.shade200, blurRadius: 10, offset: Offset(0, 4))],
                  ),
                  padding: const EdgeInsets.all(20.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Selected Date', style: TextStyle(color: Colors.indigo.shade100, fontSize: 14)),
                            SizedBox(height: 4),
                            Text(DateFormat("EEEE, MMM d, yyyy").format(_selectedDate), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                          ],
                        ),
                      ),
                      SizedBox(width: 16),
                      ElevatedButton.icon(
                        onPressed: () => _selectDate(context),
                        icon: Icon(Icons.calendar_month, color: Colors.indigo.shade900),
                        label: Text('Change', style: TextStyle(color: Colors.indigo.shade900)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24),
                Text('Available Lanes', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: Colors.indigo.shade900)),
                SizedBox(height: 16),
                Expanded(
                  child: StreamBuilder<List<LaneModel>>(
                    stream: firestoreService.getLanes(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return Center(child: Text('Error loading lanes'));
                      if (snapshot.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator());
                      
                      List<LaneModel> lanes = snapshot.data ?? [];
                      lanes = lanes.where((l) => l.status == 'active').toList();

                      if (lanes.isEmpty) return Center(child: Text('No active lanes available right now.'));

                      return GridView.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: constraints.maxWidth > 900 ? 3 : (constraints.maxWidth > 500 ? 2 : 1),
                          mainAxisExtent: 220,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        ),
                        itemCount: lanes.length,
                        itemBuilder: (context, index) {
                          LaneModel lane = lanes[index];
                          return Card(
                            elevation: 4,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.all(12),
                                        decoration: BoxDecoration(color: Colors.indigo.shade50, borderRadius: BorderRadius.circular(12)),
                                        child: Icon(Icons.sports_baseball, color: Colors.indigo.shade800),
                                      ),
                                      SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(lane.laneName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo.shade900)),
                                            SizedBox(height: 4),
                                            Container(
                                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(color: Colors.green.shade100, borderRadius: BorderRadius.circular(12)),
                                              child: Text('Available', style: TextStyle(fontSize: 10, color: Colors.green.shade800, fontWeight: FontWeight.bold)),
                                            )
                                          ],
                                        ),
                                      )
                                    ],
                                  ),
                                  SizedBox(height: 12),
                                  Expanded(
                                    child: Text(lane.description, style: TextStyle(color: Colors.grey.shade600, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                                  ),
                                  SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () => _showBookingDialog(lane),
                                      child: Text('Book Now'),
                                    ),
                                  )
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );

          Widget sidebarContent = Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.6),
              border: Border(left: BorderSide(color: Colors.indigo.shade100, width: 1)),
            ),
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.history, color: Colors.indigo.shade800),
                    SizedBox(width: 8),
                    Text('My Bookings', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: Colors.indigo.shade900)),
                  ],
                ),
                SizedBox(height: 24),
                Expanded(
                  child: StreamBuilder<List<BookingModel>>(
                    stream: firestoreService.getUserBookings(widget.user.uid),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return Center(child: Text('Error loading bookings'));
                      if (snapshot.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator());
                      
                      List<BookingModel> bookings = snapshot.data ?? [];

                      if (bookings.isEmpty) return Center(child: Text('No booking history yet.', style: TextStyle(color: Colors.grey)));

                      return ListView.builder(
                        itemCount: bookings.length,
                        itemBuilder: (context, index) {
                          BookingModel b = bookings[index];
                          Color statusColor = b.status == 'approved' ? Colors.green : (b.status == 'rejected' ? Colors.red : Colors.orange);
                          IconData statusIcon = b.status == 'approved' ? Icons.check_circle : (b.status == 'rejected' ? Icons.cancel : Icons.pending);
                          
                          return Container(
                            margin: EdgeInsets.only(bottom: 16),
                            padding: EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.8),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white),
                              boxShadow: [
                                BoxShadow(color: Colors.indigo.shade100.withOpacity(0.5), blurRadius: 8, offset: Offset(0, 2))
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(b.laneName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo.shade900)),
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(statusIcon, size: 12, color: statusColor),
                                          SizedBox(width: 4),
                                          Text(b.status.toUpperCase(), style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                                    SizedBox(width: 4),
                                    Text('${DateFormat("MMM d, yyyy").format(b.date)}', style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                                    SizedBox(width: 16),
                                    Icon(Icons.access_time, size: 14, color: Colors.grey),
                                    SizedBox(width: 4),
                                    Text('${b.startTime} - ${b.endTime}', style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                                  ],
                                ),
                                if (b.status == 'pending' || b.status == 'approved') ...[
                                  SizedBox(height: 12),
                                  Divider(height: 1),
                                  SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () {
                                          LaneModel dummyLane = LaneModel(id: b.laneId, laneName: b.laneName, description: '', status: 'active');
                                          showDialog(
                                            context: context,
                                            builder: (_) => BookingDialog(lane: dummyLane, date: b.date, user: widget.user, existingBooking: b)
                                          );
                                        },
                                        icon: Icon(Icons.edit, size: 16, color: Colors.blue),
                                        label: Text('Edit', style: TextStyle(color: Colors.blue)),
                                      ),
                                      TextButton.icon(
                                        onPressed: () async {
                                          bool? confirm = await showDialog(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                              title: Text('Cancel Booking?'),
                                              content: Text('Are you sure you want to cancel this booking?'),
                                              actions: [
                                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('No')),
                                                ElevatedButton(
                                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                                  onPressed: () => Navigator.pop(ctx, true), 
                                                  child: Text('Yes, Cancel')
                                                ),
                                              ],
                                            )
                                          );
                                          if (confirm == true) {
                                            firestoreService.cancelBooking(b.id);
                                          }
                                        },
                                        icon: Icon(Icons.delete_outline, size: 16, color: Colors.red),
                                        label: Text('Cancel', style: TextStyle(color: Colors.red)),
                                      )
                                    ],
                                  ),
                                ]
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                )
              ],
            ),
          );

          if (isMobile) {
            return DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  Container(
                    color: Colors.white.withOpacity(0.6),
                    child: TabBar(
                      labelColor: Colors.indigo.shade800,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: Colors.indigo.shade800,
                      indicatorWeight: 3,
                      tabs: [
                        Tab(icon: Icon(Icons.calendar_month), text: 'Book'),
                        Tab(icon: Icon(Icons.history), text: 'History'),
                      ]
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        mainContent,
                        sidebarContent,
                      ]
                    )
                  )
                ],
              )
            );
          } else {
            return Row(
              children: [
                Expanded(flex: 2, child: mainContent),
                Expanded(flex: 1, child: sidebarContent),
              ],
            );
          }
        }),
      ),
    );
  }
}
