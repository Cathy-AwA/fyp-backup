import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';


import '../models/event.dart';
import '../models/future_item.dart';
import '../models/task.dart';
import '../models/waiting_item.dart';
import '../services/ocr_service.dart';
import '../services/speech_service.dart';
import '../services/email_import_service.dart';
import '../widgets/bottom_navigation_bar.dart';
import '../widgets/convert_to_event_dialog.dart';
import '../widgets/convert_to_task_dialog.dart';
import '../widgets/picked_image_view.dart';
import '../widgets/shortcut_text_field.dart';
import '../widgets/add_task_dialog.dart';
import '../services/ocr_text_parser.dart';
import 'hold_future_page.dart';
import 'waiting_for_page.dart';

enum IdeaType { text, image, voice, email }

class QuickIdea {
  final String content;
  final DateTime createdAt;
  final IdeaType type;
  final String? filePath; // For images and voice recordings
  final Uint8List? fileBytes; // Raw bytes for web compatibility
  final String? recognizedText;
  final String? priority; // Parsed from #P1-P4
  final DateTime? deadline; // Parsed from @date
  final String? section; // Parsed from /section

  QuickIdea({
    required this.content,
    required this.createdAt,
    required this.type,
    this.filePath,
    this.fileBytes,
    this.recognizedText,
    this.priority,
    this.deadline,
    this.section,
  });
}

enum _DetectedItemType { event, datedTask, genericTask }

class _DetectedItem {
  _DetectedItem({
    required this.line,
    required this.type,
    this.date,
    this.startTime,
    this.endTime,
  });

  final String line;
  final _DetectedItemType type;
  final DateTime? date;
  final DateTime? startTime;
  final DateTime? endTime;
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
  final TextEditingController _emailContentController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final AudioRecorder _audioRecorder = AudioRecorder();
  final OcrService _ocrService = const OcrService();
  bool _isRecording = false;
  bool _isImportingEmails = false;
  late List<String> _availableSections;
  final DateFormat _dateFormatter = DateFormat('yyyy/MM/dd');
  final DateFormat _timeFormatter = DateFormat('h:mm a');
  final RegExp _timeRangeRegex = RegExp(
    r'(\d{1,2}(?::\d{2})?\s*(?:AM|PM|am|pm)?)\s*(?:-|–|to)\s*(\d{1,2}(?::\d{2})?\s*(?:AM|PM|am|pm)?)',
    caseSensitive: false,
  );
  final RegExp _isoDateRegex = RegExp(r'\b\d{4}[/-]\d{1,2}[/-]\d{1,2}\b');
  final RegExp _numericDateRegex = RegExp(r'\b\d{1,2}[/-]\d{1,2}[/-]\d{2,4}\b');
  final RegExp _monthNameDateRegex = RegExp(
    r'\b(?:jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\s+\d{1,2}(?:,\s*\d{4})?\b',
    caseSensitive: false,
  );

  static const Map<String, int> _monthLookup = {
    'jan': 1,
    'january': 1,
    'feb': 2,
    'february': 2,
    'mar': 3,
    'march': 3,
    'apr': 4,
    'april': 4,
    'may': 5,
    'jun': 6,
    'june': 6,
    'jul': 7,
    'july': 7,
    'aug': 8,
    'august': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'oct': 10,
    'october': 10,
    'nov': 11,
    'november': 11,
    'dec': 12,
    'december': 12,
  };

  @override
  void initState() {
    super.initState();
    _availableSections = [...widget.sections];
  }

  @override
  void dispose() {
    _ideaController.dispose();
    _emailController.dispose();
    _emailContentController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  // Parse shortcuts from text like "task1 #P2 @Tomorrow /FYP"
  Map<String, dynamic> _parseShortcuts(String text) {
    String? priority;
    DateTime? deadline;
    String? section;
    String cleanedContent = text;

    // Parse priority: #P1, #P2, #P3, #P4
    final priorityRegex = RegExp(r'#(P[1-4])\b');
    final priorityMatch = priorityRegex.firstMatch(text);
    if (priorityMatch != null) {
      priority = priorityMatch.group(1);
      // Remove priority tag from content
      cleanedContent = cleanedContent.replaceAll(RegExp(r'#P[1-4]\b'), '');
    }

    // Parse section: /SectionName
    final sectionRegex = RegExp(r'/(\S+)');
    final sectionMatch = sectionRegex.firstMatch(text);
    if (sectionMatch != null) {
      section = sectionMatch.group(1);
      // Remove section tag from content
      cleanedContent = cleanedContent.replaceAll(RegExp(r'/\S+'), '');
    }

    // Parse date: @Today, @Tomorrow, etc., or @YYYY/MM/DD format
    final dateRegex = RegExp(r'@(\S+)');
    final dateMatch = dateRegex.firstMatch(text);
    if (dateMatch != null) {
      final dateStr = dateMatch.group(1)!;

      // Try to parse common date keywords
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 17, 0);

      switch (dateStr.toLowerCase()) {
        case 'today':
          deadline = today;
          break;
        case 'tomorrow':
          deadline = today.add(const Duration(days: 1));
          break;
        case 'nextmonday':
          deadline = _getNextWeekday(today, DateTime.monday);
          break;
        case 'nextfriday':
          deadline = _getNextWeekday(today, DateTime.friday);
          break;
        default:
          // Try to parse YYYY/MM/DD format
          final dateFormatRegex = RegExp(r'(\d{4})/(\d{2})/(\d{2})');
          final dateFormatMatch = dateFormatRegex.firstMatch(dateStr);
          if (dateFormatMatch != null) {
            try {
              final year = int.parse(dateFormatMatch.group(1)!);
              final month = int.parse(dateFormatMatch.group(2)!);
              final day = int.parse(dateFormatMatch.group(3)!);
              deadline = DateTime(year, month, day, 17, 0);
            } catch (e) {
              // Invalid date format, ignore
            }
          }
      }

      // Remove date tag from content
      cleanedContent = cleanedContent.replaceAll(RegExp(r'@\S+'), '');
    }

    // Clean up extra whitespace
    cleanedContent = cleanedContent.trim().replaceAll(RegExp(r'\s+'), ' ');

    return {
      'priority': priority,
      'deadline': deadline,
      'section': section,
      'cleanedContent': cleanedContent,
    };
  }

  DateTime _getNextWeekday(DateTime from, int weekday) {
    final base = DateTime(from.year, from.month, from.day);
    final delta = (weekday - base.weekday + 7) % 7;
    final daysToAdd = delta == 0 ? 7 : delta;
    return base.add(Duration(days: daysToAdd));
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'P1':
        return Colors.red;
      case 'P2':
        return Colors.orange;
      case 'P3':
        return Colors.blue;
      case 'P4':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  void _addIdea() {
    if (_ideaController.text.trim().isNotEmpty) {
      final text = _ideaController.text.trim();
      final parsed = _parseShortcuts(text);

      setState(() {
        _ideas.add(
          QuickIdea(
            content: parsed['cleanedContent'] as String,
            createdAt: DateTime.now(),
            type: IdeaType.text,
            priority: parsed['priority'] as String?,
            deadline: parsed['deadline'] as DateTime?,
            section: parsed['section'] as String?,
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
        final Uint8List? bytes = kIsWeb ? await image.readAsBytes() : null;
        final recognizedText = await _extractTextFromImage(
          image,
          preloadedBytes: bytes,
        );

      //final recognizedText = 'meeting\n2025/11/28 09:00 - 10:00';

        setState(() {
          _ideas.add(
            QuickIdea(
              content: 'Image: ${image.name}',
              createdAt: DateTime.now(),
              type: IdeaType.image,
              filePath: image.path,
              fileBytes: bytes,
              recognizedText: recognizedText,
            ),
          );
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image added successfully!')),
          );
        }
        await _handleDetectedItemsFromText(recognizedText);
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
        final Uint8List? bytes = kIsWeb ? await photo.readAsBytes() : null;
        final recognizedText = await _extractTextFromImage(
          photo,
          preloadedBytes: bytes,
        );

        setState(() {
          _ideas.add(
            QuickIdea(
              content: 'Photo: ${photo.name}',
              createdAt: DateTime.now(),
              type: IdeaType.image,
              filePath: photo.path,
              fileBytes: bytes,
              recognizedText: recognizedText,
            ),
          );
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo captured successfully!')),
          );
        }
        await _handleDetectedItemsFromText(recognizedText);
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
    debugPrint('[Speech] _toggleRecording start, isRecording=$_isRecording, isWeb=$kIsWeb');
    if (_isRecording) {
      // Stop recording (path on mobile, bytes on web)
      final result = await _audioRecorder.stop();
      Uint8List? audioBytes;
      String? path;

      if (result is String) {
        path = result;
      } else if (result is Uint8List) {
        audioBytes = result;
      }

      if ((path == null || path.isEmpty) && (audioBytes == null || audioBytes.isEmpty)) {
        debugPrint('[Speech] stop returned null/empty result');
        setState(() => _isRecording = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Recording failed to save.')),
          );
        }
        debugPrint('[Speech] _toggleRecording end (stop failed)');
        return;
      }

      final idea = QuickIdea(
        content: 'Voice recording',
        createdAt: DateTime.now(),
        type: IdeaType.voice,
        filePath: path,
        fileBytes: audioBytes,
      );
      setState(() {
        _ideas.add(idea);
        _isRecording = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recording saved!')),
        );
      }
      // Kick off transcription
      await _transcribeVoiceIdea(idea);
      debugPrint('[Speech] _toggleRecording end (stopped)');
    } else {
      // Request permission and start recording
      if (await Permission.microphone.request().isGranted) {
        try {
          String path;
          if (kIsWeb) {
            // Web: simple filename; stop() should return bytes, path may be ignored.
            path = 'recording_${DateTime.now().millisecondsSinceEpoch}.m4a';
          } else {
            final directory = await getApplicationDocumentsDirectory();
            path =
                '${directory.path}/recording_${DateTime.now().millisecondsSinceEpoch}.m4a';
          }

          await _audioRecorder.start(
            const RecordConfig(
              encoder: AudioEncoder.wav,
              sampleRate: 16000,
              numChannels: 1,
            ),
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
      debugPrint('[Speech] _toggleRecording end (started)');
    }
  }

  Future<void> _transcribeVoiceIdea(QuickIdea idea) async {
    debugPrint(
      '[Speech] _transcribeVoiceIdea called, path=${idea.filePath}, bytes=${idea.fileBytes?.length}',
    );

    String? text;
    if (kIsWeb) {
      Uint8List? data = idea.fileBytes;
      if ((data == null || data.isEmpty) &&
          idea.filePath != null &&
          idea.filePath!.startsWith('blob:')) {
        debugPrint('[Speech] fetching blob data from ${idea.filePath}');
        data = await SpeechService.fetchBytesFromUrl(idea.filePath!);
        debugPrint(
          '[Speech] fetched blob bytes length=${data?.length ?? 0}',
        );
      }
      if (data == null || data.isEmpty) {
        debugPrint('[Speech] no bytes available for web transcription');
        return;
      }
      debugPrint('[Speech] calling SpeechService.transcribeBytes');
      text = await SpeechService.transcribeBytes(data);
    } else {
      if (idea.filePath == null || idea.filePath!.isEmpty) {
        debugPrint('[Speech] no filePath available for transcription');
        return;
      }
      debugPrint('[Speech] calling SpeechService.transcribeFile');
      text = await SpeechService.transcribeFile(idea.filePath!);
    }

    debugPrint('[Speech] transcription result="$text"');

    if (!mounted || text == null || text.trim().isEmpty) {
      debugPrint('[Speech] transcription returned empty');
      return;
    }
    final trimmed = text.trim();

    setState(() {
      final index = _ideas.indexOf(idea);
      if (index != -1) {
        _ideas[index] = QuickIdea(
          content: idea.content,
          createdAt: idea.createdAt,
          type: idea.type,
          filePath: idea.filePath,
          fileBytes: idea.fileBytes,
          recognizedText: trimmed,
          priority: idea.priority,
          deadline: idea.deadline,
          section: idea.section,
        );
      }
    });

    debugPrint('[Speech] recognized text: $trimmed');

    // Open the AddTaskDialog prefilled from the transcribed text.
    await _createFromRecognizedText(idea, trimmed);
    debugPrint('[Speech] _transcribeVoiceIdea completed for path=${idea.filePath}');
  }

  Future<void> _addEmail() async {
    final email = _emailController.text.trim();
    final emailContent = _emailContentController.text.trim();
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
          recognizedText: emailContent.isNotEmpty ? emailContent : null,
        ),
      );
      _emailController.clear();
      _emailContentController.clear();
    });

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Email contact added!')));
    }

    if (emailContent.isNotEmpty) {
      await _handleDetectedItemsFromText(emailContent);
    }
  }

  Future<void> _importEmailsFromBackend() async {
    if (_isImportingEmails) return;
    setState(() {
      _isImportingEmails = true;
    });
    try {
      final imported = await importEmailsAndSaveToLocalDb(
        listName: widget.currentListName,
        onTaskCreated: widget.onTaskCreated,
        onEventCreated: widget.onEventCreated,
      );
      if (mounted) {
        final total = imported.total;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              total == 0
                  ? 'No new email items'
                  : 'Imported $total email item(s): '
                      '${imported.events.length} event(s), '
                      '${imported.tasks.length} task(s)',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Email import error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isImportingEmails = false;
        });
      } else {
        _isImportingEmails = false;
      }
    }
  }

  // Gmail UI removed; backend import only.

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
            TextField(
              controller: _emailContentController,
              decoration: const InputDecoration(
                labelText: 'Email content (for task/event detection)',
                hintText: 'Paste email subject or body here',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              minLines: 3,
              maxLines: 6,
              keyboardType: TextInputType.multiline,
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

              // Reparse shortcuts from the edited text
              final text = contentController.text.trim();
              final parsed = _parseShortcuts(text);

              setState(() {
                _ideas[index] = QuickIdea(
                  content: parsed['cleanedContent'] as String,
                  createdAt: idea.createdAt,
                  type: idea.type,
                  filePath: idea.filePath,
                  fileBytes: idea.fileBytes,
                  recognizedText: idea.recognizedText,
                  priority: parsed['priority'] as String?,
                  deadline: parsed['deadline'] as DateTime?,
                  section: parsed['section'] as String?,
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
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Idea deleted')));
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
          fileBytes: idea.fileBytes,
          recognizedText: idea.recognizedText,
        ),
      );
      _ideas.removeAt(index);
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Moved to Hold for Future')));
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
                    fileBytes: idea.fileBytes,
                    recognizedText: idea.recognizedText,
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

  Future<bool> _convertToEvent(QuickIdea idea, int index) {
    return showDialog<bool>(
      context: context,
      builder: (context) => ConvertToEventDialog(
        ideaContent: idea.content,
        ideaTypeLabel: idea.type.toString().split('.').last,
        ideaCreatedAt: idea.createdAt,
        ideaRecognizedText: idea.recognizedText,
        ideaFilePath: idea.filePath,
        currentListName: widget.currentListName,
        availableSections: List<String>.from(_availableSections),
        initialSection: idea.section,
        initialDate: idea.deadline,
        onSectionCreated: (section) {
          setState(() {
            _availableSections.add(section);
          });
          widget.onSectionCreated(section);
        },
        onEventCreated: (event) {
          if (widget.onEventCreated != null) {
            widget.onEventCreated!(event);
          }
          if (index >= 0 && index < _ideas.length) {
            if (mounted) {
              setState(() {
                _ideas.removeAt(index);
              });
            } else {
              _ideas.removeAt(index);
            }
          }
          if (index >= 0 && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Event created successfully!')),
            );
          }
        },
      ),
    ).then((result) => result ?? false);
  }

  Future<bool> _convertToTask(QuickIdea idea, int index) {
    return showDialog<bool>(
      context: context,
      builder: (context) => ConvertToTaskDialog(
        ideaContent: idea.content,
        ideaTypeLabel: idea.type.toString().split('.').last,
        ideaCreatedAt: idea.createdAt,
        ideaRecognizedText: idea.recognizedText,
        ideaFilePath: idea.filePath,
        currentListName: widget.currentListName,
        availableSections: List<String>.from(_availableSections),
        initialPriority: idea.priority,
        initialDeadline: idea.deadline,
        initialSection: idea.section,
        onSectionCreated: (section) {
          setState(() {
            _availableSections.add(section);
          });
          widget.onSectionCreated(section);
        },
        onTaskCreated: (task) {
          widget.onTaskCreated(task);
          if (index >= 0 && index < _ideas.length) {
            if (mounted) {
              setState(() {
                _ideas.removeAt(index);
              });
            } else {
              _ideas.removeAt(index);
            }
          }
          if (index >= 0 && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Task created successfully!')),
            );
          }
        },
      ),
    ).then((result) => result ?? false);
  }

  /// Open AddTaskDialog prefilled from OCR text.
  Future<void> _createFromOcr(QuickIdea idea) async {
    await _createFromRecognizedText(idea, idea.recognizedText ?? '');
  }

  /// Shared entry point for any recognized text (OCR or speech) to open the AddTaskDialog.
  Future<void> _createFromRecognizedText(QuickIdea idea, String text) async {
    final fallbackTitle = _inferIdeaTitle(idea);
    final trimmed = text.trim();

    debugPrint('[OCR] _createFromRecognizedText ENTER, text="$trimmed"');

    if (trimmed.isEmpty) {
      await _openAddTaskDialogFromDraft(
        idea,
        const OcrItemDraft(),
        fallbackTitle: fallbackTitle,
      );
      debugPrint('[OCR] _createFromRecognizedText EXIT (empty)');
      return;
    }

    try {
      final draft = const OcrTextParser().parse(trimmed);
      debugPrint(
        '[OCR] draft -> title="${draft.title}", desc="${draft.description}", '
        'deadline=${draft.deadline}, start=${draft.startDateTime}, '
        'end=${draft.endDateTime}, isEvent=${draft.isEvent}',
      );
      await _openAddTaskDialogFromDraft(
        idea,
        draft,
        fallbackTitle: fallbackTitle,
        fallbackDescription: trimmed,
      );
    } catch (e, stack) {
      debugPrint('[OCR] parse threw: $e');
      debugPrint('[OCR] stack: $stack');
      await _openAddTaskDialogFromDraft(
        idea,
        const OcrItemDraft(),
        fallbackTitle: fallbackTitle,
        fallbackDescription: trimmed,
      );
    }

    debugPrint('[OCR] _createFromRecognizedText EXIT');
  }

  /// Launches AddTaskDialog with prefilled OCR draft, keeping existing callbacks.
  Future<void> _openAddTaskDialogFromDraft(
    QuickIdea idea,
    OcrItemDraft draft, {
    String? fallbackTitle,
    String? fallbackDescription,
  }) async {
    debugPrint(
      '[OCR] _openAddTaskDialogFromDraft ENTER draft='
      'title="${draft.title}", desc="${draft.description}", '
      'deadline=${draft.deadline}, start=${draft.startDateTime}, '
      'end=${draft.endDateTime}, isEvent=${draft.isEvent}',
    );

    final recognized = idea.recognizedText?.trim();
    final lines = (recognized != null && recognized.isNotEmpty)
        ? recognized.split(RegExp(r'\r?\n')).map((l) => l.trim()).toList()
        : <String>[];
    final firstNonEmptyLine =
        lines.firstWhere((l) => l.isNotEmpty, orElse: () => '');
    final remainingLines = lines.skip(firstNonEmptyLine.isEmpty ? 0 : 1).toList();
    final remainingText = remainingLines.where((l) => l.isNotEmpty).join('\n');

    // Title priority: draft.title -> first OCR line -> fallbackTitle -> ''
    String dialogTitle = (draft.title ?? '').trim();
    if (dialogTitle.isEmpty) {
      dialogTitle = firstNonEmptyLine.isNotEmpty
          ? firstNonEmptyLine
          : (fallbackTitle ?? '');
    }

    // Description priority: draft.description -> remaining OCR text (or full OCR if no remaining) -> fallbackDescription -> fallbackTitle/content -> ''
    String dialogDescription = (draft.description ?? '').trim();
    if (dialogDescription.isEmpty) {
      if (remainingText.isNotEmpty) {
        dialogDescription = remainingText;
      } else if ((recognized ?? '').isNotEmpty) {
        dialogDescription = recognized!;
      } else if (fallbackDescription != null && fallbackDescription.isNotEmpty) {
        dialogDescription = fallbackDescription;
      } else if (fallbackTitle != null && fallbackTitle.isNotEmpty) {
        dialogDescription = fallbackTitle;
      } else {
        dialogDescription = idea.content;
      }
    }

    debugPrint(
      '[OCR] prefill -> title: "$dialogTitle", description: "$dialogDescription"',
    );

    debugPrint('[OCR] _openAddTaskDialogFromDraft ENTER');
    try {
      debugPrint('[OCR] about to call showDialog(AddTaskDialog)');
      await showDialog(
        context: context, // use InputPageState context
        builder: (dialogContext) {
          debugPrint('[OCR] inside AddTaskDialog builder');
          return AddTaskDialog(
            onTaskAdded: (task) {
              debugPrint('[InputPage] onTaskAdded called');
              widget.onTaskCreated(task);
            },
            onEventAdded: (event) {
              debugPrint('[InputPage] onEventAdded called');
              widget.onEventCreated?.call(event);
            },
            currentListName: widget.currentListName,
            availableSections: List<String>.from(_availableSections),
            onSectionCreated: (section) {
              setState(() {
                _availableSections.add(section);
              });
              widget.onSectionCreated(section);
            },
            initialTitle: dialogTitle,
            initialDescription: dialogDescription,
            initialDeadline: draft.isEvent ? null : draft.deadline,
            initialStartDateTime: draft.isEvent ? draft.startDateTime : null,
            initialEndDateTime: draft.isEvent ? draft.endDateTime : null,
            initialIsEvent: draft.isEvent ? true : false,
          );
        },
      );
      debugPrint('[OCR] showDialog completed normally');
    } catch (e, stack) {
      debugPrint('[OCR] showDialog threw: $e');
      debugPrint('[OCR] stack: $stack');
    }
    debugPrint('[OCR] _openAddTaskDialogFromDraft EXIT');
  }

  String _inferIdeaTitle(QuickIdea idea) {
    if (idea.content.isNotEmpty) return idea.content;
    if (idea.filePath != null && idea.filePath!.isNotEmpty) {
      final segments = idea.filePath!.split(RegExp(r'[\\/]'));
      if (segments.isNotEmpty) return segments.last;
    }
    return '';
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
          onConvertToTask: (item) async {
            final idea = QuickIdea(
              content: item.content,
              createdAt: item.createdAt,
              type: IdeaType.values.firstWhere(
                (e) => e.toString().split('.').last == item.type,
                orElse: () => IdeaType.text,
              ),
              filePath: item.filePath,
              fileBytes: item.fileBytes,
              recognizedText: item.recognizedText,
              deadline: item.reviewDate,
            );
            final messenger = ScaffoldMessenger.of(context);
            final created = await _convertToTask(idea, -1);
            if (!mounted) {
              return created;
            }
            if (created) {
              messenger.showSnackBar(
                const SnackBar(content: Text('Task created successfully!')),
              );
            }
            return created;
          },
          onConvertToEvent: (item) async {
            final idea = QuickIdea(
              content: item.content,
              createdAt: item.createdAt,
              type: IdeaType.values.firstWhere(
                (e) => e.toString().split('.').last == item.type,
                orElse: () => IdeaType.text,
              ),
              filePath: item.filePath,
              fileBytes: item.fileBytes,
              recognizedText: item.recognizedText,
              deadline: item.reviewDate,
            );
            final messenger = ScaffoldMessenger.of(context);
            final created = await _convertToEvent(idea, -1);
            if (!mounted) {
              return created;
            }
            if (created) {
              messenger.showSnackBar(
                const SnackBar(content: Text('Event created successfully!')),
              );
            }
            return created;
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
          onConvertToTask: (item) async {
            final idea = QuickIdea(
              content: item.content,
              createdAt: item.createdAt,
              type: IdeaType.values.firstWhere(
                (e) => e.toString().split('.').last == item.type,
                orElse: () => IdeaType.text,
              ),
              filePath: item.filePath,
              fileBytes: item.fileBytes,
              recognizedText: item.recognizedText,
              deadline: item.followUpDate,
            );
            final messenger = ScaffoldMessenger.of(context);
            final created = await _convertToTask(idea, -1);
            if (!mounted) {
              return created;
            }
            if (created) {
              messenger.showSnackBar(
                const SnackBar(content: Text('Task created successfully!')),
              );
            }
            return created;
          },
          onConvertToEvent: (item) async {
            final idea = QuickIdea(
              content: item.content,
              createdAt: item.createdAt,
              type: IdeaType.values.firstWhere(
                (e) => e.toString().split('.').last == item.type,
                orElse: () => IdeaType.text,
              ),
              filePath: item.filePath,
              fileBytes: item.fileBytes,
              recognizedText: item.recognizedText,
              deadline: item.followUpDate,
            );
            final messenger = ScaffoldMessenger.of(context);
            final created = await _convertToEvent(idea, -1);
            if (!mounted) {
              return created;
            }
            if (created) {
              messenger.showSnackBar(
                const SnackBar(content: Text('Event created successfully!')),
              );
            }
            return created;
          },
        ),
      ),
    ).then((_) => setState(() {}));
  }

  Widget _buildIdeaImage(
    QuickIdea idea, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
  }) {
    final xFile = _ideaToXFile(idea);
    if (xFile == null) {
      return const SizedBox();
    }

    return PickedImageView(
      image: xFile,
      width: width,
      height: height,
      fit: fit,
      placeholder: width != null && height != null
          ? SizedBox(
              width: width,
              height: height,
              child: const DecoratedBox(
                decoration: BoxDecoration(color: Colors.black12),
              ),
            )
          : null,
    );
  }

  XFile? _ideaToXFile(QuickIdea idea) {
    if (idea.fileBytes != null) {
      final name = idea.filePath != null
          ? idea.filePath!.split(RegExp(r'[\\/]')).last
          : 'picked_image.png';
      return XFile.fromData(idea.fileBytes!, name: name, mimeType: 'image/*');
    }
    if (idea.filePath != null) {
      return XFile(idea.filePath!);
    }
    return null;
  }

  Future<String?> _extractTextFromImage(
    XFile image, {
    Uint8List? preloadedBytes,
  }) async {
    try {
      return await _ocrService.recognizeText(
        image,
        preloadedBytes: preloadedBytes,
      );
    } catch (e) {
      debugPrint('Failed to extract text from image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to extract text from the selected image.'),
          ),
        );
      }
      return null;
    }
  }

  Future<void> _handleDetectedItemsFromText(String? recognizedText) async {
    if (!mounted || recognizedText == null) {
      return;
    }
    final suggestions = _detectItemsFromRecognizedText(recognizedText);
    if (suggestions.isEmpty) {
      return;
    }
    final selected = await _showDetectedItemsDialog(suggestions);
    if (!mounted || selected == null || selected.isEmpty) {
      return;
    }
    _addDetectedIdeas(selected);
  }

  List<_DetectedItem> _detectItemsFromRecognizedText(String text) {
    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    final List<_DetectedItem> detected = [];
    for (final line in lines) {
      if (line.length < 3) {
        continue;
      }
      final timeMatch = _timeRangeRegex.firstMatch(line);
      if (timeMatch != null) {
        final rawStart = timeMatch.group(1)!;
        final rawEnd = timeMatch.group(2)!;
        final detectedDate = _extractDateFromLine(line);
        final baseDate = detectedDate ?? DateTime.now();
        final base = DateTime(baseDate.year, baseDate.month, baseDate.day);
        final startTime = _combineDateAndTime(base, rawStart);
        final endTime = _combineDateAndTime(base, rawEnd);
        detected.add(
          _DetectedItem(
            line: line,
            type: _DetectedItemType.event,
            date: detectedDate,
            startTime: startTime,
            endTime: endTime,
          ),
        );
        continue;
      }

      final detectedDate = _extractDateFromLine(line);
      if (detectedDate != null) {
        detected.add(
          _DetectedItem(
            line: line,
            type: _DetectedItemType.datedTask,
            date: _normalizeDeadline(detectedDate),
          ),
        );
      } else {
        detected.add(
          _DetectedItem(line: line, type: _DetectedItemType.genericTask),
        );
      }
    }
    return detected;
  }

  Future<List<_DetectedItem>?> _showDetectedItemsDialog(
    List<_DetectedItem> items,
  ) {
    final selections = List<bool>.filled(items.length, true);
    return showDialog<List<_DetectedItem>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final selectedCount = selections.where((selected) => selected).length;
          return AlertDialog(
            title: const Text('Detected Items'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select the tasks or events you want to add from the recognized text.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.min(320, items.length * 64.0 + 16),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final subtitle = _buildDetectedItemSubtitle(item);
                        return CheckboxListTile(
                          value: selections[index],
                          onChanged: (value) {
                            setDialogState(() {
                              selections[index] = value ?? false;
                            });
                          },
                          title: Text(item.line),
                          subtitle: subtitle != null ? Text(subtitle) : null,
                          controlAffinity: ListTileControlAffinity.leading,
                          secondary: Icon(_iconForDetectedType(item.type)),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: selectedCount == 0
                    ? null
                    : () {
                        final selectedItems = <_DetectedItem>[];
                        for (var i = 0; i < items.length; i++) {
                          if (selections[i]) {
                            selectedItems.add(items[i]);
                          }
                        }
                        Navigator.pop(context, selectedItems);
                      },
                child: const Text('Add Selected'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _addDetectedIdeas(List<_DetectedItem> items) {
    if (items.isEmpty) {
      return;
    }
    setState(() {
      for (final item in items) {
        _ideas.add(
          QuickIdea(
            content: _formatDetectedIdeaContent(item),
            createdAt: DateTime.now(),
            type: IdeaType.text,
            deadline: item.type == _DetectedItemType.datedTask
                ? item.date
                : null,
          ),
        );
      }
    });
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          items.length == 1
              ? '1 detected item added.'
              : '${items.length} detected items added.',
        ),
      ),
    );
  }

  String _formatDetectedIdeaContent(_DetectedItem item) {
    switch (item.type) {
      case _DetectedItemType.event:
        return 'Event (OCR): ${item.line}';
      case _DetectedItemType.datedTask:
        return 'Task (OCR): ${item.line}';
      case _DetectedItemType.genericTask:
        return 'Task (OCR): ${item.line}';
    }
  }

  String? _buildDetectedItemSubtitle(_DetectedItem item) {
    final parts = <String>[_labelForDetectedType(item.type)];
    switch (item.type) {
      case _DetectedItemType.event:
        final start = item.startTime;
        final end = item.endTime;
        if (start != null && end != null) {
          parts.add('${_formatTime(start)} - ${_formatTime(end)}');
        } else if (start != null) {
          parts.add(_formatTime(start));
        }
        final date = item.date ?? item.startTime;
        if (date != null) {
          parts.add(_formatDate(date));
        }
        break;
      case _DetectedItemType.datedTask:
        if (item.date != null) {
          parts.add(_formatDate(item.date!));
        }
        break;
      case _DetectedItemType.genericTask:
        break;
    }
    return parts.isEmpty ? null : parts.join(' • ');
  }

  IconData _iconForDetectedType(_DetectedItemType type) {
    switch (type) {
      case _DetectedItemType.event:
        return Icons.event;
      case _DetectedItemType.datedTask:
        return Icons.task_alt;
      case _DetectedItemType.genericTask:
        return Icons.check_circle_outline;
    }
  }

  String _labelForDetectedType(_DetectedItemType type) {
    switch (type) {
      case _DetectedItemType.event:
        return 'Event';
      case _DetectedItemType.datedTask:
        return 'Task with deadline';
      case _DetectedItemType.genericTask:
        return 'Task';
    }
  }

  DateTime? _extractDateFromLine(String line) {
    final lower = line.toLowerCase();
    if (lower.contains('today')) {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day);
    }
    if (lower.contains('tomorrow')) {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      return DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    }
    final isoMatch = _isoDateRegex.firstMatch(line);
    if (isoMatch != null) {
      final parsed = _parseIsoDateToken(isoMatch.group(0)!);
      if (parsed != null) {
        return parsed;
      }
    }
    final monthMatch = _monthNameDateRegex.firstMatch(line);
    if (monthMatch != null) {
      final parsed = _parseMonthNameToken(monthMatch.group(0)!);
      if (parsed != null) {
        return parsed;
      }
    }
    final numericMatch = _numericDateRegex.firstMatch(line);
    if (numericMatch != null) {
      final parsed = _parseNumericDateToken(numericMatch.group(0)!);
      if (parsed != null) {
        return parsed;
      }
    }
    return null;
  }

  DateTime? _parseIsoDateToken(String token) {
    final parts = token.split(RegExp(r'[/-]'));
    if (parts.length != 3) {
      return null;
    }
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) {
      return null;
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    return DateTime(year, month, day);
  }

  DateTime? _parseNumericDateToken(String token) {
    final parts = token.split(RegExp(r'[/-]'));
    if (parts.length != 3) {
      return null;
    }
    final first = int.tryParse(parts[0]);
    final second = int.tryParse(parts[1]);
    var year = int.tryParse(parts[2]);
    if (first == null || second == null || year == null) {
      return null;
    }
    if (year < 100) {
      year += 2000;
    }
    if (first < 1 || first > 12 || second < 1 || second > 31) {
      return null;
    }
    return DateTime(year, first, second);
  }

  DateTime? _parseMonthNameToken(String token) {
    final cleaned = token.replaceAll(',', '').toLowerCase();
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length < 2) {
      return null;
    }
    final month = _monthLookup[parts[0]];
    final day = int.tryParse(parts[1]);
    if (month == null || day == null) {
      return null;
    }
    if (day < 1 || day > 31) {
      return null;
    }
    int year;
    if (parts.length >= 3) {
      year = int.tryParse(parts[2]) ?? DateTime.now().year;
    } else {
      year = DateTime.now().year;
      final candidate = DateTime(year, month, day);
      if (candidate.isBefore(DateTime.now())) {
        year += 1;
      }
    }
    if (year < 100) {
      year += 2000;
    }
    return DateTime(year, month, day);
  }

  DateTime _normalizeDeadline(DateTime date) {
    return DateTime(date.year, date.month, date.day, 17, 0);
  }

  DateTime? _combineDateAndTime(DateTime date, String timeString) {
    final match = RegExp(
      r'(\d{1,2})(?::(\d{2}))?\s*(AM|PM|am|pm)?',
    ).firstMatch(timeString.trim());
    if (match == null) {
      return null;
    }
    var hour = int.tryParse(match.group(1) ?? '');
    final minute = int.tryParse(match.group(2) ?? '0') ?? 0;
    final period = match.group(3);
    if (hour == null) {
      return null;
    }
    if (period != null) {
      final upper = period.toUpperCase();
      if (hour == 12) {
        hour = upper == 'AM' ? 0 : 12;
      } else if (upper == 'PM') {
        hour += 12;
      }
    } else if (hour > 23) {
      return null;
    }
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  String _formatDate(DateTime date) => _dateFormatter.format(date);

  String _formatTime(DateTime dateTime) => _timeFormatter.format(dateTime);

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
              style: TextStyle(
                color: Colors.black45,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ShortcutTextField(
                    controller: _ideaController,
                    availableSections: _availableSections,
                    showQuickButtons: false,
                    decoration: InputDecoration(
                      hintText: 'Enter an idea...',
                      helperText:
                          'Tips: Use # for priority, @ for date, / for section',
                      helperMaxLines: 2,
                      helperStyle: const TextStyle(
                        fontSize: 10,
                        color: Colors.blue,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onSubmitted: (_) => _addIdea(),
                    onPrioritySelected: (priority) {
                      // Shortcuts in quick input just insert text inline for fast capture
                    },
                    onDateSelected: (date) {
                      // Shortcuts in quick input just insert text inline for fast capture
                    },
                    onSectionSelected: (section) {
                      // Shortcuts in quick input just insert text inline for fast capture
                    },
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
            // Backend email import button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed:
                    _isImportingEmails ? null : _importEmailsFromBackend,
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
                            onPressed: (_) {
                              _convertToTask(idea, index);
                            },
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            icon: Icons.task_alt,
                            label: 'Task',
                          ),
                          SlidableAction(
                            onPressed: (_) {
                              _convertToEvent(idea, index);
                            },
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
                          leading:
                              idea.type == IdeaType.image &&
                                  (idea.filePath != null ||
                                      idea.fileBytes != null)
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: _buildIdeaImage(
                                    idea,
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
                              // Display parsed metadata
                              if (idea.priority != null ||
                                  idea.deadline != null ||
                                  idea.section != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      if (idea.priority != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _getPriorityColor(
                                              idea.priority!,
                                            ).withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            border: Border.all(
                                              color: _getPriorityColor(
                                                idea.priority!,
                                              ),
                                              width: 1,
                                            ),
                                          ),
                                          child: Text(
                                            idea.priority!,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: _getPriorityColor(
                                                idea.priority!,
                                              ),
                                            ),
                                          ),
                                        ),
                                      if (idea.deadline != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.blue.withValues(
                                              alpha: 0.15,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            border: Border.all(
                                              color: Colors.blue,
                                              width: 1,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.calendar_today,
                                                size: 10,
                                                color: Colors.blue,
                                              ),
                                              const SizedBox(width: 2),
                                              Text(
                                                '${idea.deadline!.month}/${idea.deadline!.day}/${idea.deadline!.year}',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.blue,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      if (idea.section != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.withValues(
                                              alpha: 0.15,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            border: Border.all(
                                              color: Colors.orange,
                                              width: 1,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.folder,
                                                size: 10,
                                                color: Colors.orange,
                                              ),
                                              const SizedBox(width: 2),
                                              Text(
                                                idea.section!,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.orange,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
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
                              if ((idea.type == IdeaType.image ||
                                      idea.type == IdeaType.email) &&
                                  idea.recognizedText != null &&
                                  idea.recognizedText!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    idea.type == IdeaType.email
                                        ? 'Email content: ${idea.recognizedText}'
                                        : 'Recognized text: ${idea.recognizedText}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black87,
                                    ),
                                    maxLines: 4,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (idea.type == IdeaType.image &&
                                  (idea.filePath != null ||
                                      idea.fileBytes != null))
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
                                            ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                maxWidth: 600,
                                                maxHeight: 600,
                                              ),
                                              child: _buildIdeaImage(
                                                idea,
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                            if (idea.recognizedText != null &&
                                                idea.recognizedText!.isNotEmpty)
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 12,
                                                    ),
                                                child: Text(
                                                  idea.recognizedText!,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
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
                              IconButton(
                                icon: const Icon(
                                  Icons.task,
                                  color: Colors.green,
                                ),
                                tooltip: 'Create task/event from OCR',
                                onPressed: () => _createFromOcr(idea),
                              ),
                              PopupMenuButton<String>(
                                icon: const Icon(Icons.more_vert),
                                tooltip: 'More actions',
                                onSelected: (value) {
                                  switch (value) {
                                    case 'ocr_create':
                                      _createFromOcr(idea);
                                      break;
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
                                    value: 'ocr_create',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.task,
                                          color: Colors.green,
                                        ),
                                        SizedBox(width: 8),
                                        Text('Create from OCR'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'convert_task',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.task_alt,
                                          color: Colors.green,
                                        ),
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
                                        Icon(
                                          Icons.archive,
                                          color: Colors.purple,
                                        ),
                                        SizedBox(width: 8),
                                        Text('Hold for Future'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'waiting_for',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.hourglass_bottom,
                                          color: Colors.orange,
                                        ),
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
    return AppBottomNavigationBar(
      currentPage: NavigationPage.quickInput,
      onQuickInputTap: () {}, // Current page, no action
      onViewEventsTap: () => Navigator.pop(context, 'view_events'),
      onViewTasksTap: () => Navigator.pop(context, 'view_tasks'),
    );
  }
}
