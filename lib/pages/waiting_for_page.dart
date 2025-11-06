import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../models/waiting_item.dart';

class WaitingForPage extends StatefulWidget {
  final List<WaitingItem> items;
  final Function(WaitingItem) onItemRemoved;
  final Future<bool> Function(WaitingItem) onConvertToTask;
  final Future<bool> Function(WaitingItem) onConvertToEvent;

  const WaitingForPage({
    super.key,
    required this.items,
    required this.onItemRemoved,
    required this.onConvertToTask,
    required this.onConvertToEvent,
  });

  @override
  State<WaitingForPage> createState() => _WaitingForPageState();
}

class _WaitingForPageState extends State<WaitingForPage> {
  bool _showResolved = false;

  List<WaitingItem> get _filteredItems {
    return widget.items
        .where((item) => _showResolved || !item.isResolved)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final unresolvedCount = widget.items
        .where((item) => !item.isResolved)
        .length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        title: const Text('Waiting For', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _showResolved ? Icons.visibility_off : Icons.visibility,
              color: Colors.white,
            ),
            tooltip: _showResolved ? 'Hide Resolved' : 'Show Resolved',
            onPressed: () {
              setState(() {
                _showResolved = !_showResolved;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[100],
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Waiting for: $unresolvedCount',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Resolved: ${widget.items.length - unresolvedCount}',
                  style: const TextStyle(fontSize: 14, color: Colors.black54),
                ),
              ],
            ),
          ),
          Expanded(
            child: _filteredItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.hourglass_empty,
                          size: 80,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _showResolved ? 'No items found' : 'Nothing waiting',
                          style: const TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Items you\'re waiting on will appear here',
                          style: TextStyle(fontSize: 14, color: Colors.black54),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = _filteredItems[index];
                      return _buildWaitingItemCard(item);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingItemCard(WaitingItem item) {
    IconData iconData;
    Color iconColor;

    switch (item.type) {
      case 'image':
        iconData = Icons.image;
        iconColor = Colors.blue;
        break;
      case 'voice':
        iconData = Icons.mic;
        iconColor = Colors.orange;
        break;
      case 'email':
        iconData = Icons.email;
        iconColor = Colors.purple;
        break;
      default:
        iconData = Icons.hourglass_bottom;
        iconColor = Colors.teal;
    }

    // Check if follow-up is overdue
    final isOverdue =
        item.followUpDate != null &&
        item.followUpDate!.isBefore(DateTime.now()) &&
        !item.isResolved;

    return Slidable(
      key: ValueKey(item.id),
      startActionPane: ActionPane(
        motion: const DrawerMotion(),
        children: [
          SlidableAction(
            onPressed: (_) => unawaited(_convertWaitingItemToTask(item)),
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            icon: Icons.task_alt,
            label: 'Task',
          ),
          SlidableAction(
            onPressed: (_) => unawaited(_convertWaitingItemToEvent(item)),
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            icon: Icons.event,
            label: 'Event',
          ),
        ],
      ),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        children: [
          SlidableAction(
            onPressed: (_) =>
                _setItemResolved(item, !item.isResolved),
            backgroundColor: item.isResolved
                ? Colors.orange
                : const Color.fromARGB(255, 67, 195, 144),
            foregroundColor: Colors.white,
            icon: item.isResolved ? Icons.undo : Icons.check_circle,
            label: item.isResolved ? 'Unresolve' : 'Resolve',
          ),
          SlidableAction(
            onPressed: (_) => _confirmDelete(item),
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            icon: Icons.delete,
            label: 'Delete',
          ),
        ],
      ),
      child: Card(
        elevation: 2,
        margin: const EdgeInsets.only(bottom: 12),
        color: item.isResolved ? Colors.grey[100] : null,
        child: ListTile(
          onTap: () => _showEditDialog(item),
          onLongPress: () => _confirmDelete(item),
          leading:
              item.type == 'image' &&
                  (item.filePath != null || item.fileBytes != null)
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _buildWaitingItemImage(
                    item,
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                  ),
                )
              : Icon(
                  item.isResolved ? Icons.check_circle : iconData,
                  color: item.isResolved ? Colors.green : iconColor,
                  size: 32,
                ),
          title: Text(
            item.content,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              decoration: item.isResolved ? TextDecoration.lineThrough : null,
              color: item.isResolved ? Colors.black54 : null,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.waitingFor != null && item.waitingFor!.isNotEmpty)
                Text(
                  'Waiting for: ${item.waitingFor}',
                  style: const TextStyle(fontSize: 13, color: Colors.black87),
                ),
              Text(
                'Added: ${_formatDate(item.createdAt)}',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              if (item.followUpDate != null)
                Text(
                  'Follow up: ${_formatDate(item.followUpDate!)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: isOverdue ? Colors.red : Colors.blue,
                    fontWeight:
                        isOverdue ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              if (item.notes != null && item.notes!.isNotEmpty)
                Text(
                  'Notes: ${item.notes}',
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              if (item.type == 'image' &&
                  item.recognizedText != null &&
                  item.recognizedText!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Recognized text: ${item.recognizedText}',
                    style: const TextStyle(fontSize: 12, color: Colors.black87),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isOverdue)
                const Icon(Icons.warning, color: Colors.red, size: 20),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (value) {
                  _handleMenuAction(value, item);
                },
                itemBuilder: (context) => [
                  if (!item.isResolved)
                    const PopupMenuItem(
                      value: 'mark_resolved',
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green),
                          SizedBox(width: 8),
                          Text('Mark as Resolved'),
                        ],
                      ),
                    )
                  else
                    const PopupMenuItem(
                      value: 'mark_unresolved',
                      child: Row(
                        children: [
                          Icon(Icons.undo, color: Colors.orange),
                          SizedBox(width: 8),
                          Text('Mark as Unresolved'),
                        ],
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'convert_task',
                    child: Row(
                      children: [
                        Icon(Icons.task_alt, color: Colors.green),
                        SizedBox(width: 8),
                        Text('Convert to Task'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'convert_event',
                    child: Row(
                      children: [
                        Icon(Icons.event, color: Colors.blue),
                        SizedBox(width: 8),
                        Text('Convert to Event'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, color: Colors.orange),
                        SizedBox(width: 8),
                        Text('Edit Details'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Delete'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWaitingItemImage(
    WaitingItem item, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
  }) {
    if (kIsWeb) {
      if (item.fileBytes != null) {
        return Image.memory(
          item.fileBytes!,
          width: width,
          height: height,
          fit: fit,
        );
      }
      if (item.filePath != null) {
        return Image.network(
          item.filePath!,
          width: width,
          height: height,
          fit: fit,
        );
      }
    } else {
      if (item.filePath != null) {
        return Image.file(
          File(item.filePath!),
          width: width,
          height: height,
          fit: fit,
        );
      }
      if (item.fileBytes != null) {
        return Image.memory(
          item.fileBytes!,
          width: width,
          height: height,
          fit: fit,
        );
      }
    }
    return const SizedBox();
  }

  void _setItemResolved(WaitingItem item, bool resolved) {
    setState(() {
      final index = widget.items.indexWhere((i) => i.id == item.id);
      if (index != -1) {
        widget.items[index] = item.copyWith(isResolved: resolved);
      }
    });
    final message =
        resolved ? 'Marked as resolved' : 'Marked as unresolved';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _removeItem(WaitingItem item) {
    setState(() {
      widget.items.removeWhere((i) => i.id == item.id);
    });
    widget.onItemRemoved(item);
  }

  Future<void> _convertWaitingItemToTask(WaitingItem item) async {
    final converted = await widget.onConvertToTask(item);
    if (!mounted) {
      return;
    }
    if (converted) {
      _removeItem(item);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Converted to task')),
      );
    }
  }

  Future<void> _convertWaitingItemToEvent(WaitingItem item) async {
    final converted = await widget.onConvertToEvent(item);
    if (!mounted) {
      return;
    }
    if (converted) {
      _removeItem(item);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Converted to event')),
      );
    }
  }

  Future<void> _handleMenuAction(String action, WaitingItem item) async {
    switch (action) {
      case 'mark_resolved':
        _setItemResolved(item, true);
        break;
      case 'mark_unresolved':
        _setItemResolved(item, false);
        break;
      case 'convert_task':
        await _convertWaitingItemToTask(item);
        break;
      case 'convert_event':
        await _convertWaitingItemToEvent(item);
        break;
      case 'edit':
        _showEditDialog(item);
        break;
      case 'delete':
        _confirmDelete(item);
        break;
    }
  }

  void _showItemDetails(WaitingItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Item Details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.type == 'image' &&
                  (item.filePath != null || item.fileBytes != null))
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 600,
                      maxHeight: 600,
                    ),
                    child: _buildWaitingItemImage(item, fit: BoxFit.contain),
                  ),
                ),
              if (item.recognizedText != null &&
                  item.recognizedText!.isNotEmpty) ...[
                const SizedBox(height: 12),
                _buildDetailRow('Recognized Text', item.recognizedText!),
              ],
              const SizedBox(height: 12),
              _buildDetailRow('Content', item.content),
              const SizedBox(height: 8),
              _buildDetailRow('Type', item.type),
              const SizedBox(height: 8),
              _buildDetailRow(
                'Status',
                item.isResolved ? 'Resolved' : 'Waiting',
              ),
              const SizedBox(height: 8),
              _buildDetailRow('Created', _formatDate(item.createdAt)),
              if (item.waitingFor != null && item.waitingFor!.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildDetailRow('Waiting For', item.waitingFor!),
              ],
              if (item.followUpDate != null) ...[
                const SizedBox(height: 8),
                _buildDetailRow(
                  'Follow Up Date',
                  _formatDate(item.followUpDate!),
                ),
              ],
              if (item.notes != null && item.notes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildDetailRow('Notes', item.notes!),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
        Expanded(child: Text(value)),
      ],
    );
  }

  void _showEditDialog(WaitingItem item) {
    final waitingForController = TextEditingController(
      text: item.waitingFor ?? '',
    );
    final notesController = TextEditingController(text: item.notes ?? '');
    DateTime? selectedFollowUpDate = item.followUpDate;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Waiting Item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: waitingForController,
                  decoration: const InputDecoration(
                    labelText: 'Waiting For',
                    hintText: 'e.g., John\'s response, Package delivery',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Additional notes...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate:
                          selectedFollowUpDate ??
                          DateTime.now().add(const Duration(days: 3)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      setDialogState(() {
                        selectedFollowUpDate = date;
                      });
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  child: Text(
                    selectedFollowUpDate != null
                        ? 'Follow up: ${_formatDate(selectedFollowUpDate!)}'
                        : 'Set Follow-up Date',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                waitingForController.dispose();
                notesController.dispose();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  final index = widget.items.indexWhere((i) => i.id == item.id);
                  if (index != -1) {
                    widget.items[index] = item.copyWith(
                      waitingFor: waitingForController.text.trim(),
                      notes: notesController.text.trim(),
                      followUpDate: selectedFollowUpDate,
                    );
                  }
                });
                Navigator.pop(context);
                waitingForController.dispose();
                notesController.dispose();
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Item updated')));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 67, 195, 144),
              ),
              child: const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(WaitingItem item) {
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Item'),
        content: const Text('Are you sure you want to delete this item?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _removeItem(item);
              messenger.showSnackBar(
                const SnackBar(content: Text('Item deleted')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
