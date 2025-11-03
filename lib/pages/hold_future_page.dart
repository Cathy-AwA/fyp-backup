import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/future_item.dart';

class HoldFuturePage extends StatefulWidget {
  final List<FutureItem> items;
  final Function(FutureItem) onItemRemoved;
  final Function(FutureItem) onConvertToTask;
  final Function(FutureItem) onConvertToEvent;

  const HoldFuturePage({
    super.key,
    required this.items,
    required this.onItemRemoved,
    required this.onConvertToTask,
    required this.onConvertToEvent,
  });

  @override
  State<HoldFuturePage> createState() => _HoldFuturePageState();
}

class _HoldFuturePageState extends State<HoldFuturePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        title: const Text(
          'Hold for Future',
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: widget.items.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.archive_outlined, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No items held for future',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Ideas you want to revisit later will appear here',
                    style: TextStyle(fontSize: 14, color: Colors.black54),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: widget.items.length,
              itemBuilder: (context, index) {
                final item = widget.items[index];
                return _buildFutureItemCard(item);
              },
            ),
    );
  }

  Widget _buildFutureItemCard(FutureItem item) {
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
        iconData = Icons.lightbulb_outline;
        iconColor = Colors.amber;
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: () => _showEditItemDialog(item),
        onLongPress: () => _confirmDelete(item),
        leading:
            item.type == 'image' &&
                (item.filePath != null || item.fileBytes != null)
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _buildItemImage(
                  item,
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                ),
              )
            : Icon(iconData, color: iconColor, size: 32),
        title: Text(
          item.content,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Added: ${_formatDate(item.createdAt)}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            if (item.reviewDate != null)
              Text(
                'Review on: ${_formatDate(item.reviewDate!)}',
                style: const TextStyle(fontSize: 12, color: Colors.blue),
              ),
            if (item.notes != null && item.notes!.isNotEmpty)
              Text(
                'Notes: ${item.notes}',
                style: const TextStyle(fontSize: 11, color: Colors.black45),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            if (item.recognizedText != null &&
                item.recognizedText!.isNotEmpty &&
                item.type == 'image')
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
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (value) => _handleMenuAction(value, item),
          itemBuilder: (context) => [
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
              value: 'set_review_date',
              child: Row(
                children: [
                  Icon(Icons.calendar_today, color: Colors.purple),
                  SizedBox(width: 8),
                  Text('Set Review Date'),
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
      ),
    );
  }

  Widget _buildItemImage(
    FutureItem item, {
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

  void _handleMenuAction(String action, FutureItem item) {
    switch (action) {
      case 'convert_task':
        widget.onConvertToTask(item);
        widget.onItemRemoved(item);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Converting to task...')));
        Navigator.pop(context);
        break;
      case 'convert_event':
        widget.onConvertToEvent(item);
        widget.onItemRemoved(item);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Converting to event...')));
        Navigator.pop(context);
        break;
      case 'edit':
        _showEditItemDialog(item);
        break;
      case 'set_review_date':
        _showSetReviewDateDialog(item);
        break;
      case 'delete':
        _confirmDelete(item);
        break;
    }
  }

  void _showEditItemDialog(FutureItem item) {
    final contentController = TextEditingController(text: item.content);
    final notesController = TextEditingController(text: item.notes ?? '');
    DateTime? selectedReviewDate = item.reviewDate;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Future Item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: contentController,
                  decoration: const InputDecoration(
                    labelText: 'Content',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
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
                          selectedReviewDate ??
                          DateTime.now().add(const Duration(days: 7)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      setDialogState(() {
                        selectedReviewDate = date;
                      });
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  child: Text(
                    selectedReviewDate != null
                        ? 'Review: ${_formatDate(selectedReviewDate!)}'
                        : 'Set Review Date',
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
                contentController.dispose();
                notesController.dispose();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (contentController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Content cannot be empty')),
                  );
                  return;
                }

                setState(() {
                  final index = widget.items.indexWhere((i) => i.id == item.id);
                  if (index != -1) {
                    widget.items[index] = item.copyWith(
                      content: contentController.text.trim(),
                      notes: notesController.text.trim(),
                      reviewDate: selectedReviewDate,
                    );
                  }
                });
                Navigator.pop(context);
                contentController.dispose();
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

  void _showItemDetails(FutureItem item) {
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
                    child: _buildItemImage(item, fit: BoxFit.contain),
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
              _buildDetailRow('Created', _formatDate(item.createdAt)),
              if (item.reviewDate != null) ...[
                const SizedBox(height: 8),
                _buildDetailRow('Review Date', _formatDate(item.reviewDate!)),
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

  void _showEditNotesDialog(FutureItem item) {
    final controller = TextEditingController(text: item.notes ?? '');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Notes'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Add notes about this item...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                final index = widget.items.indexWhere((i) => i.id == item.id);
                if (index != -1) {
                  widget.items[index] = item.copyWith(
                    notes: controller.text.trim(),
                  );
                }
              });
              Navigator.pop(context);
              controller.dispose();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 67, 195, 144),
            ),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ).then((_) => controller.dispose());
  }

  void _showSetReviewDateDialog(FutureItem item) async {
    final date = await showDatePicker(
      context: context,
      initialDate:
          item.reviewDate ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );

    if (date != null && mounted) {
      setState(() {
        final index = widget.items.indexWhere((i) => i.id == item.id);
        if (index != -1) {
          widget.items[index] = item.copyWith(reviewDate: date);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Review date set to ${_formatDate(date)}')),
      );
    }
  }

  void _confirmDelete(FutureItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Item'),
        content: const Text('Are you sure you want to delete this item?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.onItemRemoved(item);
              Navigator.pop(context);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Item deleted')));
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
