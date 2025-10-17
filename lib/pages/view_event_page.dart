import 'package:flutter/material.dart';
import '../models/event.dart';

class ViewEventPage extends StatefulWidget {
  final List<Event> events;
  final Function(Event, String) onEventStatusChanged;

  const ViewEventPage({
    super.key,
    required this.events,
    required this.onEventStatusChanged,
  });

  @override
  State<ViewEventPage> createState() => _ViewEventPageState();
}

class _ViewEventPageState extends State<ViewEventPage> {
  String _searchQuery = '';
  String _filterStatus = 'All';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Event> get _filteredEvents {
    var events = widget.events;

    // Filter by status
    if (_filterStatus != 'All') {
      events = events.where((event) => event.status == _filterStatus).toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      events = events.where((event) {
        return event.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            event.folder.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            event.status.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Sort by deadline (TBA at the end)
    events.sort((a, b) {
      if (a.deadline == null && b.deadline == null) return 0;
      if (a.deadline == null) return 1;
      if (b.deadline == null) return -1;
      return a.deadline!.compareTo(b.deadline!);
    });

    return events;
  }

  Color _eventStatusColor(Event event) {
    switch (event.status) {
      case 'Completed':
      case 'Done':
        return Colors.green;
      case 'Ongoing':
        return Colors.blue;
      case 'Missed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _eventDeadlineColor(Event event) {
    if (event.deadline == null) return Colors.black54;
    final now = DateTime.now();
    final diff = event.deadline!.difference(now).inHours;
    if (diff <= 168) {
      return Colors.red;
    } else {
      return Colors.black54;
    }
  }

  void _showEventDetails(Event event) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(event.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Status', event.status, _eventStatusColor(event)),
              const SizedBox(height: 8),
              _buildDetailRow('Folder', event.folder),
              const SizedBox(height: 8),
              _buildDetailRow('Time', event.deadlineDisplay, _eventDeadlineColor(event)),
              const SizedBox(height: 8),
              _buildDetailRow('Notification', event.notificationEnabled ? 'Enabled' : 'Disabled'),
              const SizedBox(height: 16),
              if (event.deadline != null && event.deadline!.isAfter(DateTime.now()))
                Text(
                  'Time remaining: ${_getTimeRemaining(event.deadline!)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showChangeStatusDialog(event);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 67, 195, 144),
            ),
            child: const Text('Change Status', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, [Color? valueColor]) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(color: valueColor ?? Colors.black),
          ),
        ),
      ],
    );
  }

  String _getTimeRemaining(DateTime deadline) {
    final now = DateTime.now();
    final diff = deadline.difference(now);

    if (diff.isNegative) return 'Passed';

    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;

    if (days > 0) {
      return '$days day${days > 1 ? 's' : ''} ${hours}h ${minutes}m';
    } else if (hours > 0) {
      return '$hours hour${hours > 1 ? 's' : ''} ${minutes}m';
    } else {
      return '$minutes minute${minutes > 1 ? 's' : ''}';
    }
  }

  void _showChangeStatusDialog(Event event) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Ongoing'),
              leading: Radio<String>(
                value: 'Ongoing',
                groupValue: event.status,
                onChanged: (value) {
                  if (value != null) {
                    widget.onEventStatusChanged(event, value);
                    Navigator.pop(context);
                    setState(() {});
                  }
                },
              ),
            ),
            ListTile(
              title: const Text('Completed'),
              leading: Radio<String>(
                value: 'Completed',
                groupValue: event.status,
                onChanged: (value) {
                  if (value != null) {
                    widget.onEventStatusChanged(event, value);
                    Navigator.pop(context);
                    setState(() {});
                  }
                },
              ),
            ),
            ListTile(
              title: const Text('Done'),
              leading: Radio<String>(
                value: 'Done',
                groupValue: event.status,
                onChanged: (value) {
                  if (value != null) {
                    widget.onEventStatusChanged(event, value);
                    Navigator.pop(context);
                    setState(() {});
                  }
                },
              ),
            ),
            ListTile(
              title: const Text('Missed'),
              leading: Radio<String>(
                value: 'Missed',
                groupValue: event.status,
                onChanged: (value) {
                  if (value != null) {
                    widget.onEventStatusChanged(event, value);
                    Navigator.pop(context);
                    setState(() {});
                  }
                },
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        title: const Text('View Events', style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search events...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Filter by Status:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButton<String>(
                        value: _filterStatus,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: 'All', child: Text('All')),
                          DropdownMenuItem(value: 'Ongoing', child: Text('Ongoing')),
                          DropdownMenuItem(value: 'Completed', child: Text('Completed')),
                          DropdownMenuItem(value: 'Done', child: Text('Done')),
                          DropdownMenuItem(value: 'Missed', child: Text('Missed')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _filterStatus = value;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Events: ${_filteredEvents.length}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Ongoing: ${_filteredEvents.where((e) => e.status == 'Ongoing').length}',
                  style: const TextStyle(color: Colors.blue),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _filteredEvents.isEmpty
                ? const Center(child: Text('No events found'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _filteredEvents.length,
                    itemBuilder: (context, index) {
                      final event = _filteredEvents[index];
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          onTap: () => _showEventDetails(event),
                          leading: Icon(
                            Icons.event,
                            color: _eventStatusColor(event),
                            size: 32,
                          ),
                          title: Text(
                            event.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                'Time: ${event.deadlineDisplay}',
                                style: TextStyle(
                                  color: _eventDeadlineColor(event),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: _eventStatusColor(event).withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      event.status,
                                      style: TextStyle(
                                        color: _eventStatusColor(event),
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Folder: ${event.folder}',
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert),
                            onSelected: (value) {
                              if (value == 'details') {
                                _showEventDetails(event);
                              } else if (value == 'status') {
                                _showChangeStatusDialog(event);
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'details',
                                child: Row(
                                  children: [
                                    Icon(Icons.info_outline, size: 20),
                                    SizedBox(width: 8),
                                    Text('View Details'),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'status',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit, size: 20),
                                    SizedBox(width: 8),
                                    Text('Change Status'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
