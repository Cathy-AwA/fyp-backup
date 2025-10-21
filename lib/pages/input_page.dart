import 'package:flutter/material.dart';
import '../models/task.dart';
import '../models/event.dart';
import '../models/future_item.dart';
import '../models/waiting_item.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import '../services/gmail_service.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'hold_future_page.dart';
import 'waiting_for_page.dart';

enum IdeaType { text, image, voice, email }

class QuickIdea {
  final String content;
  final DateTime createdAt;
  final IdeaType type;
  final String? filePath; // For images and voice recordings

  QuickIdea({
    required this.content,
    required this.createdAt,
    required this.type,
    this.filePath,
  });
}

class InputPage extends StatefulWidget {
  final String currentListName;
  final List<String> sections;
  final ValueChanged<String> onSectionCreated;
  final Function(Task) onTaskCreated;
  final Function(Event)? onEventCreated;

  const InputPage({
    super.key,
    required this.currentListName,
    required this.sections,
    required this.onSectionCreated,
    required this.onTaskCreated,
    this.onEventCreated,
  });

  @override
  State<InputPage> createState() => _InputPageState();
}

class _InputPageState extends State<InputPage> {
  final List<QuickIdea> _ideas = [];
  final List<FutureItem> _futureItems = [];
  final List<WaitingItem> _waitingItems = [];
  final TextEditingController _ideaController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  List<GmailEmail> _gmailEmails = [];
  bool _isLoadingEmails = false;
  late List<String> _availableSections;

  @override
  void initState() {
    super.initState();
    _availableSections = [...widget.sections];
  }

  @override
  void dispose() {
    _ideaController.dispose();
    _emailController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  void _addIdea() {
    if (_ideaController.text.trim().isNotEmpty) {
      setState(() {
        _ideas.add(
          QuickIdea(
            content: _ideaController.text.trim(),
            createdAt: DateTime.now(),
            type: IdeaType.text,
          ),
        );
        _ideaController.clear();
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _ideas.add(
            QuickIdea(
              content: 'Image: ${image.name}',
              createdAt: DateTime.now(),
              type: IdeaType.image,
              filePath: image.path,
            ),
          );
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image added successfully!')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
      }
    }
  }

  Future<void> _takePhoto() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _ideas.add(
            QuickIdea(
              content: 'Photo: ${photo.name}',
              createdAt: DateTime.now(),
              type: IdeaType.image,
              filePath: photo.path,
            ),
          );
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo captured successfully!')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error taking photo: $e')));
      }
    }
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      // Stop recording
      final path = await _audioRecorder.stop();
      if (path != null) {
        setState(() {
          _ideas.add(
            QuickIdea(
              content: 'Voice recording',
              createdAt: DateTime.now(),
              type: IdeaType.voice,
              filePath: path,
            ),
          );
          _isRecording = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Recording saved!')));
        }
      }
    } else {
      // Request permission and start recording
      if (await Permission.microphone.request().isGranted) {
        try {
          final directory = await getApplicationDocumentsDirectory();
          final path =
              '${directory.path}/recording_${DateTime.now().millisecondsSinceEpoch}.m4a';

          await _audioRecorder.start(
            const RecordConfig(encoder: AudioEncoder.aacLc),
            path: path,
          );

          setState(() {
            _isRecording = true;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Recording started...')),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error starting recording: $e')),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Microphone permission denied')),
          );
        }
      }
    }
  }

  Future<void> _addEmail() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an email address')),
      );
      return;
    }

    // Validate email format
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(email)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid email address')),
        );
      }
      return;
    }

    setState(() {
      _ideas.add(
        QuickIdea(
          content: 'Email: $email',
          createdAt: DateTime.now(),
          type: IdeaType.email,
        ),
      );
      _emailController.clear();
    });

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Email contact added!')));
    }
  }

  Future<void> _fetchGmailEmail() async {
    try {
      final email = await GmailService.signInAndGetEmail();
      if (email != null) {
        setState(() {
          _emailController.text = email;
        });
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Fetched email: $email')));
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to fetch email from Gmail')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _fetchGmailEmails() async {
    setState(() {
      _isLoadingEmails = true;
    });

    try {
      final emails = await GmailService.fetchRecentEmails(maxResults: 10);
      setState(() {
        _gmailEmails = emails;
        _isLoadingEmails = false;
      });

      if (emails.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No emails found or failed to fetch')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Fetched ${emails.length} recent emails')),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isLoadingEmails = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error fetching emails: $e')));
      }
    }
  }

  void _showGmailEmailsDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          height: MediaQuery.of(context).size.height * 0.8,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent Gmail Emails',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_isLoadingEmails)
                const Expanded(
                  child: Center(
                    child: CircularProgressIndicator(
                      color: Color.fromARGB(255, 67, 195, 144),
                    ),
                  ),
                )
              else if (_gmailEmails.isEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.inbox, size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text(
                          'No emails loaded',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _fetchGmailEmails,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Fetch Emails'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromARGB(
                              255,
                              67,
                              195,
                              144,
                            ),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: _gmailEmails.length,
                    itemBuilder: (context, index) {
                      final email = _gmailEmails[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color.fromARGB(255, 67, 195, 144),
                            child: Icon(Icons.mail, color: Colors.white),
                          ),
                          title: Text(
                            email.subject,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'From: ${email.from}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                email.snippet,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${email.date.month}/${email.date.day}/${email.date.year} '
                                '${email.date.hour.toString().padLeft(2, '0')}:${email.date.minute.toString().padLeft(2, '0')}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.add_task,
                              color: Colors.green,
                            ),
                            onPressed: () {
                              Navigator.pop(context);
                              _addEmailAsIdea(email);
                            },
                          ),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _isLoadingEmails ? null : _fetchGmailEmails,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh Emails'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _addEmailAsIdea(GmailEmail email) {
    setState(() {
      _ideas.add(
        QuickIdea(
          content: 'Email: ${email.subject}',
          createdAt: DateTime.now(),
          type: IdeaType.email,
        ),
      );
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Email added as idea!')));
  }

  void _showEmailDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Email Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                hintText: 'Enter email address',
                prefixIcon: Icon(Icons.email),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _fetchGmailEmail,
              icon: const Icon(Icons.account_circle),
              label: const Text('Fetch from Gmail Account'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color.fromARGB(255, 67, 195, 144),
                side: const BorderSide(
                  color: Color.fromARGB(255, 67, 195, 144),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _addEmail,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 67, 195, 144),
            ),
            child: const Text('Add', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showImageSourceDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Image'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(context);
                _takePhoto();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _deleteIdea(int index) {
    setState(() {
      _ideas.removeAt(index);
    });
  }

  void _showEditIdeaDialog(QuickIdea idea, int index) {
    final contentController = TextEditingController(text: idea.content);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Idea'),
        content: TextField(
          controller: contentController,
          decoration: const InputDecoration(
            labelText: 'Idea Content',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              contentController.dispose();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (contentController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Idea content cannot be empty')),
                );
                return;
              }

              setState(() {
                _ideas[index] = QuickIdea(
                  content: contentController.text.trim(),
                  createdAt: idea.createdAt,
                  type: idea.type,
                  filePath: idea.filePath,
                );
              });

              Navigator.pop(context);
              contentController.dispose();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Idea updated successfully')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 67, 195, 144),
            ),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteIdea(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Idea'),
        content: const Text('Are you sure you want to delete this idea?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _ideas.removeAt(index);
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Idea deleted')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _moveToHoldForFuture(QuickIdea idea, int index) {
    setState(() {
      _futureItems.add(
        FutureItem(
          content: idea.content,
          type: idea.type.toString().split('.').last,
          filePath: idea.filePath,
        ),
      );
      _ideas.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Moved to Hold for Future')),
    );
  }

  void _moveToWaitingFor(QuickIdea idea, int index) {
    final TextEditingController waitingForController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Move to Waiting For'),
        content: TextField(
          controller: waitingForController,
          decoration: const InputDecoration(
            labelText: 'What are you waiting for?',
            hintText: 'e.g., John\'s response, Package delivery',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              waitingForController.dispose();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _waitingItems.add(
                  WaitingItem(
                    content: idea.content,
                    type: idea.type.toString().split('.').last,
                    filePath: idea.filePath,
                    waitingFor: waitingForController.text.trim(),
                  ),
                );
                _ideas.removeAt(index);
              });
              Navigator.pop(context);
              waitingForController.dispose();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Moved to Waiting For')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 67, 195, 144),
            ),
            child: const Text('Move', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _convertToEvent(QuickIdea idea, int index) {
    final parentContext = context;

    showDialog(
      context: context,
      builder: (dialogContext) {
        DateTime? selectedStartTime;
        DateTime? selectedEndTime;
        String? selectedSection = _availableSections.isNotEmpty
            ? _availableSections.first
            : null;
        final TextEditingController sectionController = TextEditingController();
        String? validationMessage;
        bool notificationEnabled = false;

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Convert to Event'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Idea: ${idea.content}',
                    style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_availableSections.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: selectedSection,
                      decoration: const InputDecoration(
                        labelText: 'Section',
                        border: OutlineInputBorder(),
                      ),
                      items: _availableSections
                          .map(
                            (section) => DropdownMenuItem(
                              value: section,
                              child: Text(section),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedSection = value;
                          validationMessage = null;
                        });
                      },
                    )
                  else
                    const Text(
                      'No sections yet. Create one below to continue.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: sectionController,
                    decoration: InputDecoration(
                      labelText: 'Create new section',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          final newSection = sectionController.text.trim();
                          if (newSection.isEmpty) {
                            setDialogState(() {
                              validationMessage = 'Section name cannot be empty.';
                            });
                            return;
                          }
                          if (!_availableSections.contains(newSection)) {
                            setState(() {
                              _availableSections.add(newSection);
                            });
                            widget.onSectionCreated(newSection);
                          }
                          sectionController.clear();
                          setDialogState(() {
                            selectedSection = newSection;
                            validationMessage = null;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2030),
                      );
                      if (date != null && context.mounted) {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (time != null) {
                          setDialogState(() {
                            selectedStartTime = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      selectedStartTime != null
                          ? 'Start: ${selectedStartTime!.year}/${selectedStartTime!.month.toString().padLeft(2, '0')}/${selectedStartTime!.day.toString().padLeft(2, '0')} '
                              '${selectedStartTime!.hour.toString().padLeft(2, '0')}:${selectedStartTime!.minute.toString().padLeft(2, '0')}'
                          : 'Select Start Time',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: selectedStartTime ?? DateTime.now(),
                        firstDate: selectedStartTime ?? DateTime.now(),
                        lastDate: DateTime(2030),
                      );
                      if (date != null && context.mounted) {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (time != null) {
                          setDialogState(() {
                            selectedEndTime = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      selectedEndTime != null
                          ? 'End: ${selectedEndTime!.year}/${selectedEndTime!.month.toString().padLeft(2, '0')}/${selectedEndTime!.day.toString().padLeft(2, '0')} '
                              '${selectedEndTime!.hour.toString().padLeft(2, '0')}:${selectedEndTime!.minute.toString().padLeft(2, '0')}'
                          : 'Select End Time',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    title: const Text('Enable Notification'),
                    value: notificationEnabled,
                    onChanged: (value) {
                      setDialogState(() {
                        notificationEnabled = value ?? false;
                      });
                    },
                  ),
                  if (validationMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      validationMessage!,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  sectionController.dispose();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final section = selectedSection ?? sectionController.text.trim();
                  if (section.isEmpty) {
                    setDialogState(() {
                      validationMessage = 'Please choose or create a section.';
                    });
                    return;
                  }
                  if (selectedStartTime == null || selectedEndTime == null) {
                    setDialogState(() {
                      validationMessage = 'Please select both start and end times.';
                    });
                    return;
                  }

                  if (!_availableSections.contains(section)) {
                    setState(() {
                      _availableSections.add(section);
                    });
                    widget.onSectionCreated(section);
                  }

                  final newEvent = Event(
                    title: idea.content,
                    startTime: selectedStartTime!,
                    endTime: selectedEndTime!,
                    listName: widget.currentListName,
                    section: section,
                    status: 'Ongoing',
                    notificationEnabled: notificationEnabled,
                    description: 'Converted from quick idea on ${idea.createdAt.year}/${idea.createdAt.month}/${idea.createdAt.day}',
                  );

                  if (widget.onEventCreated != null) {
                    widget.onEventCreated!(newEvent);
                  }

                  if (index >= 0) {
                    setState(() {
                      _ideas.removeAt(index);
                    });
                  }
                  Navigator.of(context).pop();
                  sectionController.dispose();
                  if (mounted) {
                    ScaffoldMessenger.of(parentContext).showSnackBar(
                      const SnackBar(content: Text('Event created successfully!')),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                ),
                child: const Text(
                  'Create Event',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _convertToTask(QuickIdea idea, int index) {
    final parentContext = context;

    showDialog(
      context: context,
      builder: (dialogContext) {
        String selectedPriority = 'P3';
        DateTime? selectedDeadline;
        String? selectedSection = _availableSections.isNotEmpty
            ? _availableSections.first
            : null;
        final TextEditingController sectionController = TextEditingController();
        String? validationMessage;

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Convert to Task'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Idea: ${idea.content}',
                    style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_availableSections.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: selectedSection,
                      decoration: const InputDecoration(
                        labelText: 'Section',
                        border: OutlineInputBorder(),
                      ),
                      items: _availableSections
                          .map(
                            (section) => DropdownMenuItem(
                              value: section,
                              child: Text(section),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedSection = value;
                          validationMessage = null;
                        });
                      },
                    )
                  else
                    const Text(
                      'No sections yet. Create one below to continue.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: sectionController,
                    decoration: InputDecoration(
                      labelText: 'Create new section',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          final newSection = sectionController.text.trim();
                          if (newSection.isEmpty) {
                            setDialogState(() {
                              validationMessage =
                                  'Section name cannot be empty.';
                            });
                            return;
                          }
                          if (!_availableSections.contains(newSection)) {
                            setState(() {
                              _availableSections.add(newSection);
                            });
                            widget.onSectionCreated(newSection);
                          }
                          sectionController.clear();
                          setDialogState(() {
                            selectedSection = newSection;
                            validationMessage = null;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedPriority,
                    decoration: const InputDecoration(
                      labelText: 'Priority',
                      border: OutlineInputBorder(),
                    ),
                    items: const ['P1', 'P2', 'P3', 'P4']
                        .map(
                          (priority) => DropdownMenuItem(
                            value: priority,
                            child: Text(priority),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedPriority = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2030),
                      );
                      if (date != null && context.mounted) {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (time != null) {
                          setDialogState(() {
                            selectedDeadline = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      selectedDeadline != null
                          ? 'Deadline: ${selectedDeadline!.year}/${selectedDeadline!.month.toString().padLeft(2, '0')}/${selectedDeadline!.day.toString().padLeft(2, '0')} '
                                '${selectedDeadline!.hour.toString().padLeft(2, '0')}:${selectedDeadline!.minute.toString().padLeft(2, '0')}'
                          : 'Select Deadline (Optional)',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  if (validationMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      validationMessage!,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  sectionController.dispose();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final section =
                      selectedSection ?? sectionController.text.trim();
                  if (section.isEmpty) {
                    setDialogState(() {
                      validationMessage =
                          'Please choose or create a section before creating the task.';
                    });
                    return;
                  }

                  if (!_availableSections.contains(section)) {
                    setState(() {
                      _availableSections.add(section);
                    });
                    widget.onSectionCreated(section);
                  }

                  final newTask = Task(
                    title: idea.content,
                    deadline: selectedDeadline,
                    priority: selectedPriority,
                    listName: widget.currentListName,
                    section: section,
                    description:
                        'Converted from quick idea on ${idea.createdAt.year}/${idea.createdAt.month}/${idea.createdAt.day}',
                  );
                  widget.onTaskCreated(newTask);
                  if (index >= 0) {
                    setState(() {
                      _ideas.removeAt(index);
                    });
                  }
                  Navigator.of(context).pop();
                  sectionController.dispose();
                  if (mounted) {
                    ScaffoldMessenger.of(parentContext).showSnackBar(
                      const SnackBar(
                        content: Text('Task created successfully!'),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                ),
                child: const Text(
                  'Create Task',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _navigateToHoldForFuture() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HoldFuturePage(
          items: _futureItems,
          onItemRemoved: (item) {
            setState(() {
              _futureItems.remove(item);
            });
          },
          onConvertToTask: (item) {
            final idea = QuickIdea(
              content: item.content,
              createdAt: item.createdAt,
              type: IdeaType.values.firstWhere(
                (e) => e.toString().split('.').last == item.type,
                orElse: () => IdeaType.text,
              ),
              filePath: item.filePath,
            );
            _convertToTask(idea, -1);
          },
          onConvertToEvent: (item) {
            final idea = QuickIdea(
              content: item.content,
              createdAt: item.createdAt,
              type: IdeaType.values.firstWhere(
                (e) => e.toString().split('.').last == item.type,
                orElse: () => IdeaType.text,
              ),
              filePath: item.filePath,
            );
            _convertToEvent(idea, -1);
          },
        ),
      ),
    ).then((_) => setState(() {}));
  }

  void _navigateToWaitingFor() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WaitingForPage(
          items: _waitingItems,
          onItemRemoved: (item) {
            setState(() {
              _waitingItems.remove(item);
            });
          },
          onConvertToTask: (item) {
            final idea = QuickIdea(
              content: item.content,
              createdAt: item.createdAt,
              type: IdeaType.values.firstWhere(
                (e) => e.toString().split('.').last == item.type,
                orElse: () => IdeaType.text,
              ),
              filePath: item.filePath,
            );
            _convertToTask(idea, -1);
          },
          onConvertToEvent: (item) {
            final idea = QuickIdea(
              content: item.content,
              createdAt: item.createdAt,
              type: IdeaType.values.firstWhere(
                (e) => e.toString().split('.').last == item.type,
                orElse: () => IdeaType.text,
              ),
              filePath: item.filePath,
            );
            _convertToEvent(idea, -1);
          },
        ),
      ),
    ).then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        title: const Text('Quick Input', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.archive, color: Colors.white),
                if (_futureItems.isNotEmpty)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        '${_futureItems.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            tooltip: 'Hold for Future',
            onPressed: _navigateToHoldForFuture,
          ),
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.hourglass_bottom, color: Colors.white),
                if (_waitingItems.isNotEmpty)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        '${_waitingItems.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            tooltip: 'Waiting For',
            onPressed: _navigateToWaitingFor,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Capture your ideas quickly',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Type in rough ideas or items that you can organize later',
              style: TextStyle(color: Colors.black54, fontSize: 14),
            ),
            const SizedBox(height: 4),
            const Text(
              'Tip: Swipe left for Hold/Waiting, swipe right for Task/Event, or use ⋮ menu',
              style: TextStyle(color: Colors.black45, fontSize: 12, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ideaController,
                    decoration: InputDecoration(
                      hintText: 'Enter an idea...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onSubmitted: (_) => _addIdea(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addIdea,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                    padding: const EdgeInsets.all(16),
                  ),
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Input type buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _showImageSourceDialog,
                    icon: const Icon(Icons.image, size: 20),
                    label: const Text('Image'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _toggleRecording,
                    icon: Icon(_isRecording ? Icons.stop : Icons.mic, size: 20),
                    label: Text(_isRecording ? 'Stop' : 'Voice'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isRecording
                          ? Colors.red
                          : Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _showEmailDialog,
                    icon: const Icon(Icons.email, size: 20),
                    label: const Text('Email'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Gmail button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _showGmailEmailsDialog,
                icon: const Icon(Icons.mail_outline, size: 20),
                label: const Text('Fetch Gmail Emails'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_ideas.isEmpty)
              const Expanded(
                child: Center(
                  child: Text(
                    'No ideas yet. Start capturing!',
                    style: TextStyle(color: Colors.black54, fontSize: 16),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: _ideas.length,
                  itemBuilder: (context, index) {
                    final idea = _ideas[index];

                    // Determine icon and color based on type
                    IconData iconData;
                    Color iconColor;

                    switch (idea.type) {
                      case IdeaType.image:
                        iconData = Icons.image;
                        iconColor = Colors.blue;
                        break;
                      case IdeaType.voice:
                        iconData = Icons.mic;
                        iconColor = Colors.orange;
                        break;
                      case IdeaType.email:
                        iconData = Icons.email;
                        iconColor = Colors.purple;
                        break;
                      case IdeaType.text:
                        iconData = Icons.lightbulb_outline;
                        iconColor = Colors.amber;
                        break;
                    }

                    return Slidable(
                      key: Key(idea.createdAt.toString()),
                      startActionPane: ActionPane(
                        motion: const DrawerMotion(),
                        children: [
                          SlidableAction(
                            onPressed: (_) => _moveToHoldForFuture(idea, index),
                            backgroundColor: Colors.purple,
                            foregroundColor: Colors.white,
                            icon: Icons.archive,
                            label: 'Hold',
                          ),
                          SlidableAction(
                            onPressed: (_) => _moveToWaitingFor(idea, index),
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                            icon: Icons.hourglass_bottom,
                            label: 'Waiting',
                          ),
                        ],
                      ),
                      endActionPane: ActionPane(
                        motion: const DrawerMotion(),
                        children: [
                          SlidableAction(
                            onPressed: (_) => _convertToTask(idea, index),
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            icon: Icons.task_alt,
                            label: 'Task',
                          ),
                          SlidableAction(
                            onPressed: (_) => _convertToEvent(idea, index),
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            icon: Icons.event,
                            label: 'Event',
                          ),
                        ],
                      ),
                      child: Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          onTap: () => _showEditIdeaDialog(idea, index),
                          onLongPress: () => _confirmDeleteIdea(index),
                          leading: idea.type == IdeaType.image &&
                                  idea.filePath != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.file(
                                    File(idea.filePath!),
                                    width: 50,
                                    height: 50,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Icon(iconData, color: iconColor, size: 32),
                          title: Text(
                            idea.content,
                            style: const TextStyle(fontSize: 16),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Added: ${idea.createdAt.hour.toString().padLeft(2, '0')}:${idea.createdAt.minute.toString().padLeft(2, '0')} - '
                                '${idea.createdAt.month}/${idea.createdAt.day}/${idea.createdAt.year}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                              if (idea.type == IdeaType.email)
                                GestureDetector(
                                  onTap: () async {
                                    final email = idea.content.replaceFirst(
                                      'Email: ',
                                      '',
                                    );
                                    final Uri emailUri = Uri(
                                      scheme: 'mailto',
                                      path: email,
                                    );
                                    if (await canLaunchUrl(emailUri)) {
                                      await launchUrl(emailUri);
                                    }
                                  },
                                  child: const Text(
                                    'Tap to send email',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.blue,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (idea.type == IdeaType.image &&
                                  idea.filePath != null)
                                IconButton(
                                  icon: const Icon(
                                    Icons.visibility,
                                    color: Colors.blue,
                                  ),
                                  tooltip: 'View Image',
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (context) => Dialog(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Image.file(File(idea.filePath!)),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context),
                                              child: const Text('Close'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              PopupMenuButton<String>(
                                icon: const Icon(Icons.more_vert),
                                tooltip: 'More actions',
                                onSelected: (value) {
                                  switch (value) {
                                    case 'convert_task':
                                      _convertToTask(idea, index);
                                      break;
                                    case 'convert_event':
                                      _convertToEvent(idea, index);
                                      break;
                                    case 'hold_future':
                                      _moveToHoldForFuture(idea, index);
                                      break;
                                    case 'waiting_for':
                                      _moveToWaitingFor(idea, index);
                                      break;
                                    case 'delete':
                                      _deleteIdea(index);
                                      break;
                                  }
                                },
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
                                    value: 'hold_future',
                                    child: Row(
                                      children: [
                                        Icon(Icons.archive, color: Colors.purple),
                                        SizedBox(width: 8),
                                        Text('Hold for Future'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'waiting_for',
                                    child: Row(
                                      children: [
                                        Icon(Icons.hourglass_bottom,
                                            color: Colors.orange),
                                        SizedBox(width: 8),
                                        Text('Waiting For'),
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
                  },
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(context),
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    final primaryColor = const Color.fromARGB(255, 67, 195, 144);
    final baseStyle = ElevatedButton.styleFrom(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
    final activeStyle = ElevatedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: primaryColor,
      padding: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: primaryColor.withValues(alpha: 0.6)),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {},
                style: activeStyle,
                icon: const Icon(Icons.lightbulb_outline),
                label: const Text('Quick Input'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context, 'view_events'),
                style: baseStyle,
                icon: const Icon(Icons.event),
                label: const Text('View Events'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context, 'view_tasks'),
                style: baseStyle,
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('View Tasks'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
