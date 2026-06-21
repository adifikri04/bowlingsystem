import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/user_model.dart';
import '../../models/booking_model.dart';
import '../../models/lane_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';

class AdminDashboard extends StatefulWidget {
  final UserModel user;

  const AdminDashboard({Key? key, required this.user}) : super(key: key);

  @override
  _AdminDashboardState createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _laneNameController = TextEditingController();
  final _laneDescController = TextEditingController();

  void _addLane(BuildContext context) async {
    if (_laneNameController.text.isEmpty) return;

    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    LaneModel newLane = LaneModel(
      id: '',
      laneName: _laneNameController.text.trim(),
      description: _laneDescController.text.trim(),
      status: 'active',
    );
    await firestoreService.addLane(newLane);
    _laneNameController.clear();
    _laneDescController.clear();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lane added successfully!'), backgroundColor: Colors.green));
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Admin Panel'),
          backgroundColor: Colors.indigo.shade800,
          foregroundColor: Colors.white,
          elevation: 0,
          actions: [
            IconButton(
              icon: Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: () => authService.signOut(),
            )
          ],
          bottom: TabBar(
            indicatorColor: Colors.amber.shade400,
            indicatorWeight: 4,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.indigo.shade200,
            tabs: [
              Tab(icon: Icon(Icons.list_alt), text: 'Bookings'),
              Tab(icon: Icon(Icons.sports_baseball), text: 'Lanes'),
              Tab(icon: Icon(Icons.people), text: 'Users'),
            ],
          ),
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
          child: TabBarView(
            children: [
              // Tab 1: Bookings Management
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: StreamBuilder<List<BookingModel>>(
                  stream: firestoreService.getAllBookings(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator());
                    List<BookingModel> bookings = snapshot.data ?? [];
                    
                    if (bookings.isEmpty) return Center(child: Text('No bookings found.'));

                    return ListView.builder(
                      itemCount: bookings.length,
                      itemBuilder: (context, index) {
                        BookingModel b = bookings[index];
                        Color statusColor = b.status == 'approved' ? Colors.green : (b.status == 'rejected' ? Colors.red : Colors.orange);
                        IconData statusIcon = b.status == 'approved' ? Icons.check_circle : (b.status == 'rejected' ? Icons.cancel : Icons.pending);
                        
                        return Card(
                          elevation: 2,
                          margin: EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('${b.userName} • ${b.laneName}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo.shade900)),
                                      SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(Icons.calendar_today, size: 14, color: Colors.grey.shade600),
                                          SizedBox(width: 4),
                                          Text('${DateFormat("MMM d, yyyy").format(b.date)}', style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                                          SizedBox(width: 16),
                                          Icon(Icons.access_time, size: 14, color: Colors.grey.shade600),
                                          SizedBox(width: 4),
                                          Text('${b.startTime} - ${b.endTime}', style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                                        ],
                                      ),
                                      SizedBox(height: 8),
                                      Text('Purpose: ${b.description}', style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey.shade600, fontSize: 13)),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                                    SizedBox(height: 8),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (b.status == 'pending') ...[
                                          IconButton(
                                            icon: Icon(Icons.check_circle, color: Colors.green),
                                            tooltip: 'Approve',
                                            onPressed: () => firestoreService.updateBookingStatus(b.id, 'approved'),
                                          ),
                                          IconButton(
                                            icon: Icon(Icons.cancel, color: Colors.orange),
                                            tooltip: 'Reject',
                                            onPressed: () => firestoreService.updateBookingStatus(b.id, 'rejected'),
                                          ),
                                        ],
                                        IconButton(
                                          icon: Icon(Icons.delete, color: Colors.red),
                                          tooltip: 'Delete Booking',
                                          onPressed: () async {
                                            bool? confirm = await showDialog(
                                              context: context,
                                              builder: (ctx) => AlertDialog(
                                                title: Text('Delete Booking?'),
                                                content: Text('This action cannot be undone.'),
                                                actions: [
                                                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel')),
                                                  ElevatedButton(
                                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                                    onPressed: () => Navigator.pop(ctx, true), 
                                                    child: Text('Delete')
                                                  ),
                                                ],
                                              )
                                            );
                                            if (confirm == true) {
                                              firestoreService.cancelBooking(b.id);
                                            }
                                          }
                                        ),
                                      ],
                                    ),
                                  ],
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

              // Tab 2: Lane Management
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    bool isMobile = constraints.maxWidth < 700;
                    
                    Widget addLaneForm = Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.add_circle_outline, color: Colors.indigo.shade800),
                                SizedBox(width: 8),
                                Text('Add New Lane', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: Colors.indigo.shade900)),
                              ],
                            ),
                            SizedBox(height: 24),
                            TextField(
                              controller: _laneNameController,
                              decoration: InputDecoration(
                                labelText: 'Lane Name',
                                prefixIcon: Icon(Icons.sports_baseball, color: Colors.indigo.shade300),
                              ),
                            ),
                            SizedBox(height: 16),
                            TextField(
                              controller: _laneDescController,
                              decoration: InputDecoration(
                                labelText: 'Description',
                                prefixIcon: Icon(Icons.description, color: Colors.indigo.shade300),
                              ),
                              maxLines: 2,
                            ),
                            SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: () => _addLane(context),
                                icon: Icon(Icons.add),
                                label: Text('Create Lane'),
                              ),
                            )
                          ],
                        ),
                      ),
                    );

                    Widget listLanes = Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.view_list, color: Colors.indigo.shade800),
                                SizedBox(width: 8),
                                Text('Existing Lanes', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: Colors.indigo.shade900)),
                              ],
                            ),
                            SizedBox(height: 16),
                            Expanded(
                              child: StreamBuilder<List<LaneModel>>(
                                stream: firestoreService.getLanes(),
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator());
                                  List<LaneModel> lanes = snapshot.data ?? [];
                                  
                                  if (lanes.isEmpty) return Center(child: Text('No lanes found.'));

                                  return ListView.separated(
                                    itemCount: lanes.length,
                                    separatorBuilder: (context, index) => Divider(),
                                    itemBuilder: (context, index) {
                                      LaneModel l = lanes[index];
                                      return ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: CircleAvatar(
                                          backgroundColor: Colors.indigo.shade50,
                                          child: Icon(Icons.sports_baseball, color: Colors.indigo.shade800),
                                        ),
                                        title: Text(l.laneName, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo.shade900)),
                                        subtitle: Text(l.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: Icon(Icons.edit, color: Colors.blue),
                                              tooltip: 'Edit Lane',
                                              onPressed: () {
                                                _showEditLaneDialog(context, l, firestoreService);
                                              }
                                            ),
                                            IconButton(
                                              icon: Icon(Icons.delete, color: Colors.red),
                                              tooltip: 'Delete Lane',
                                              onPressed: () async {
                                                bool? confirm = await showDialog(
                                                  context: context,
                                                  builder: (ctx) => AlertDialog(
                                                    title: Text('Delete ${l.laneName}?'),
                                                    content: Text('Are you sure you want to remove this lane?'),
                                                    actions: [
                                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel')),
                                                      ElevatedButton(
                                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                                        onPressed: () => Navigator.pop(ctx, true), 
                                                        child: Text('Delete')
                                                      ),
                                                    ],
                                                  )
                                                );
                                                if (confirm == true) {
                                                  firestoreService.deleteLane(l.id);
                                                }
                                              },
                                            ),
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
                      ),
                    );

                    if (isMobile) {
                      return SingleChildScrollView(
                        child: Column(
                          children: [
                            addLaneForm,
                            SizedBox(height: 16),
                            SizedBox(height: 500, child: listLanes),
                          ],
                        ),
                      );
                    } else {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 1, child: addLaneForm),
                          SizedBox(width: 16),
                          Expanded(flex: 2, child: listLanes),
                        ],
                      );
                    }
                  }
                ),
              ),
              // Tab 3: Users Management
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: StreamBuilder<List<UserModel>>(
                  stream: firestoreService.getAllUsers(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator());
                    List<UserModel> users = snapshot.data ?? [];
                    
                    return ListView.builder(
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        UserModel u = users[index];
                        return Card(
                          elevation: 2,
                          margin: EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: ListTile(
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: CircleAvatar(
                              radius: 24,
                              backgroundColor: u.role == 'admin' ? Colors.purple.shade50 : Colors.blue.shade50,
                              child: Icon(Icons.person, color: u.role == 'admin' ? Colors.purple.shade800 : Colors.blue.shade800),
                            ),
                            title: Text(u.fullName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo.shade900)),
                            subtitle: Text(u.email, style: TextStyle(color: Colors.grey.shade600)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: u.role == 'admin' ? Colors.purple.shade100 : Colors.blue.shade100,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(u.role.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: u.role == 'admin' ? Colors.purple.shade800 : Colors.blue.shade800)),
                                ),
                                SizedBox(width: 8),
                                IconButton(
                                  icon: Icon(Icons.edit, color: Colors.indigo),
                                  tooltip: 'Edit User',
                                  onPressed: () {
                                    _showEditUserDialog(context, u, firestoreService);
                                  }
                                )
                              ]
                            )
                          )
                        );
                      }
                    );
                  }
                )
              )
            ],
          ),
        ),
      ),
    );
  }

  void _showEditLaneDialog(BuildContext context, LaneModel lane, FirestoreService fs) {
    final nameCtrl = TextEditingController(text: lane.laneName);
    final descCtrl = TextEditingController(text: lane.description);

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Edit Lane', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo.shade900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Lane Name',
                  prefixIcon: Icon(Icons.sports_baseball, color: Colors.indigo.shade300),
                ),
              ),
              SizedBox(height: 16),
              TextField(
                controller: descCtrl,
                decoration: InputDecoration(
                  labelText: 'Description',
                  prefixIcon: Icon(Icons.description, color: Colors.indigo.shade300),
                ),
                maxLines: 2,
              ),
            ]
          ),
          actionsPadding: EdgeInsets.all(16),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              onPressed: () {
                LaneModel updatedLane = LaneModel(
                  id: lane.id,
                  laneName: nameCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  status: lane.status,
                );
                fs.updateLane(updatedLane);
                Navigator.pop(ctx);
              },
              child: Text('Save Changes')
            )
          ]
        );
      }
    );
  }

  void _showEditUserDialog(BuildContext context, UserModel user, FirestoreService fs) {
    final nameCtrl = TextEditingController(text: user.fullName);
    String selectedRole = user.role;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text('Edit User', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo.shade900)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.badge, color: Colors.indigo.shade300),
                    ),
                  ),
                  SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedRole,
                    items: ['user', 'admin'].map((r) => DropdownMenuItem(value: r, child: Text(r.toUpperCase()))).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => selectedRole = val);
                    },
                    decoration: InputDecoration(
                      labelText: 'Role',
                      prefixIcon: Icon(Icons.admin_panel_settings, color: Colors.indigo.shade300),
                    ),
                  ),
                ]
              ),
              actionsPadding: EdgeInsets.all(16),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: Colors.grey))),
                ElevatedButton(
                  onPressed: () {
                    fs.updateUser(user.uid, {
                      'fullName': nameCtrl.text.trim(),
                      'role': selectedRole,
                    });
                    Navigator.pop(ctx);
                  },
                  child: Text('Save Changes')
                )
              ]
            );
          }
        );
      }
    );
  }
}
