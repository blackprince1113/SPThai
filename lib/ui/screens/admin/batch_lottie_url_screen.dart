import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:superthai/core/models/models.dart';
import 'package:superthai/core/services/data_service.dart';
import 'package:superthai/ui/widgets/common/shared_core_widgets.dart';
import 'package:superthai/ui/widgets/settings/shared_settings_widgets.dart';

class _UpdateTask {
  final int counter;
  final bool isCategoryIcon;
  final String categoryName;
  final LessonPlan? lesson;
  final List<LessonPlan> lessonsToUpdate;
  final String generatedUrl;

  _UpdateTask({
    required this.counter,
    required this.isCategoryIcon,
    required this.categoryName,
    this.lesson,
    required this.lessonsToUpdate,
    required this.generatedUrl,
  });

  String get displayName {
    if (isCategoryIcon) {
      return 'Category Icon "$categoryName"';
    } else {
      return 'Lesson "${lesson?.title ?? ''}" ($categoryName)';
    }
  }
}

class _LogItem {
  final int counter;
  final String title;
  final String url;
  final bool isSuccess;
  final String? errorMessage;

  _LogItem({
    required this.counter,
    required this.title,
    required this.url,
    required this.isSuccess,
    this.errorMessage,
  });
}

class BatchLottieUrlScreen extends StatefulWidget {
  const BatchLottieUrlScreen({super.key});

  @override
  State<BatchLottieUrlScreen> createState() => _BatchLottieUrlScreenState();
}

class _BatchLottieUrlScreenState extends State<BatchLottieUrlScreen> {
  final TextEditingController _urlController = TextEditingController(
    text:
        'https://pub-1c6dc207289e4bc2b1a835c8baa88092.r2.dev/annimations/1.lottie',
  );
  final TextEditingController _endNumController = TextEditingController();

  bool _isRunning = false;
  double _progress = 0.0;
  String _statusText = '';
  final List<_LogItem> _logs = [];

  @override
  void dispose() {
    _urlController.dispose();
    _endNumController.dispose();
    super.dispose();
  }

  int? _extractStartNumber(String inputUrl) {
    final trimmed = inputUrl.trim();
    if (trimmed.isEmpty) return null;

    final regex = RegExp(r'^(.*\/|\s*)(.*?)(\d+)(\.[a-zA-Z0-9]+)?$');
    final match = regex.firstMatch(trimmed);
    if (match != null) {
      return int.tryParse(match.group(3)!);
    }
    return null;
  }

  String _generateUrl(String template, int counter) {
    final trimmed = template.trim();
    if (trimmed.isEmpty) return '';

    final regex = RegExp(r'^(.*\/|\s*)(.*?)(\d+)(\.[a-zA-Z0-9]+)?$');
    final match = regex.firstMatch(trimmed);

    if (match != null) {
      final prefix = (match.group(1) ?? '') + (match.group(2) ?? '');
      final numStr = match.group(3)!;
      final ext = match.group(4) ?? '';

      final bool hasLeadingZero = numStr.length > 1 && numStr.startsWith('0');
      final formattedNumber = hasLeadingZero
          ? counter.toString().padLeft(numStr.length, '0')
          : counter.toString();

      return '$prefix$formattedNumber$ext';
    }

    return trimmed.replaceAll('1', counter.toString());
  }

  Future<void> _startUpdate() async {
    final baseUrl = _urlController.text.trim();
    if (baseUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a Start Lottie Link.')),
      );
      return;
    }

    final startNum = _extractStartNumber(baseUrl);
    if (startNum == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not parse start number from link (e.g. 1.lottie).',
          ),
        ),
      );
      return;
    }

    final endNum = int.tryParse(_endNumController.text.trim());
    if (endNum == null || endNum <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid end number.')),
      );
      return;
    }

    if (startNum > endNum) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Start number ($startNum) must not be greater than end number ($endNum).',
          ),
        ),
      );
      return;
    }

    final confirm = await ThaiDialogs.showConfirmDialog(
      context,
      title: "Confirm Import Lottie Images",
      content:
          "Do you want to import Lottie images starting from sequence index $startNum to $endNum?\n\n(Only Lottie image fields in Firebase will be updated.)",
      confirmLabel: "Start",
      cancelLabel: "Cancel",
    );
    if (!confirm) return;

    setState(() {
      _isRunning = true;
      _progress = 0.0;
      _statusText = 'Loading lesson data from server...';
      _logs.clear();
    });

    try {
      final allPlans = await DataService.instance.getAllLessonPlans();

      final Map<String, List<LessonPlan>> groups = {};
      final List<String> categoryOrder = [];
      for (final plan in allPlans) {
        if (!groups.containsKey(plan.category)) {
          groups[plan.category] = [];
          categoryOrder.add(plan.category);
        }
        groups[plan.category]!.add(plan);
      }

      final List<_UpdateTask> tasks = [];
      int globalIndex = 1;

      for (final category in categoryOrder) {
        final lessons = groups[category]!;

        if (globalIndex >= startNum && globalIndex <= endNum) {
          final catUrl = _generateUrl(baseUrl, globalIndex);
          tasks.add(
            _UpdateTask(
              counter: globalIndex,
              isCategoryIcon: true,
              categoryName: category,
              lessonsToUpdate: lessons,
              generatedUrl: catUrl,
            ),
          );
        }
        globalIndex++;

        for (final lesson in lessons) {
          if (globalIndex >= startNum && globalIndex <= endNum) {
            final lessonUrl = _generateUrl(baseUrl, globalIndex);
            tasks.add(
              _UpdateTask(
                counter: globalIndex,
                isCategoryIcon: false,
                categoryName: category,
                lesson: lesson,
                lessonsToUpdate: [lesson],
                generatedUrl: lessonUrl,
              ),
            );
          }
          globalIndex++;
        }
      }

      if (tasks.isEmpty) {
        setState(() {
          _isRunning = false;
          _statusText = 'No items to update in range $startNum to $endNum.';
        });
        return;
      }

      final firestore = FirebaseFirestore.instance;
      int completedCount = 0;

      for (int i = 0; i < tasks.length; i++) {
        final task = tasks[i];
        if (!mounted) break;

        setState(() {
          _progress = (i + 1) / tasks.length;
          _statusText =
              'Updating (${i + 1}/${tasks.length}): ${task.displayName} [${task.counter}.lottie]';
        });

        try {
          if (task.isCategoryIcon) {
            for (final plan in task.lessonsToUpdate) {
              await firestore.collection('lesson_plans_v2').doc(plan.id).update(
                {'categoryLottieUrl': task.generatedUrl},
              );
            }
          } else {
            final plan = task.lesson!;
            await firestore.collection('lesson_plans_v2').doc(plan.id).update({
              'lottieUrl': task.generatedUrl,
            });
          }

          completedCount++;
          setState(() {
            _logs.insert(
              0,
              _LogItem(
                counter: task.counter,
                title: task.displayName,
                url: task.generatedUrl,
                isSuccess: true,
              ),
            );
          });
        } catch (e) {
          setState(() {
            _logs.insert(
              0,
              _LogItem(
                counter: task.counter,
                title: task.displayName,
                url: task.generatedUrl,
                isSuccess: false,
                errorMessage: e.toString(),
              ),
            );
          });
        }
      }

      DataService.instance.invalidatePlansCache();

      if (mounted) {
        setState(() {
          _isRunning = false;
          _progress = 1.0;
          _statusText = 'Successfully updated $completedCount items.';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Successfully updated $completedCount Lottie images.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isRunning = false;
          _statusText = 'Error: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const accentColor = Colors.pink;

    return PopScope(
      canPop: !_isRunning,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isRunning) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Import in progress. Please wait...'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: const ThaiAppBar(
          title: "Import Lottie Images",
          showProfile: false,
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ThaiInfoBox(
                icon: Icons.animation_rounded,
                text:
                    "Automatically assigns Lottie images starting from the number in your link up to the specified end number.\nSequence: Category icon first, followed by lessons in that category.\n(Only modifies Lottie image fields in Firebase. All other data remains untouched.)",
                color: accentColor,
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Start Lottie Link",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _urlController,
                          enabled: !_isRunning,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: "https://.../1.lottie",
                            hintStyle: TextStyle(
                              fontSize: 12,
                              color: theme.hintColor.withValues(alpha: 0.6),
                            ),
                            prefixIcon: const Icon(
                              Icons.link_rounded,
                              color: accentColor,
                            ),
                            suffixIcon:
                                _urlController.text.isNotEmpty && !_isRunning
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.clear_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () {
                                      _urlController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: theme.cardColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: theme.dividerColor.withValues(
                                  alpha: 0.2,
                                ),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: theme.dividerColor.withValues(
                                  alpha: 0.2,
                                ),
                              ),
                            ),
                            focusedBorder: const OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(16),
                              ),
                              borderSide: BorderSide(
                                color: accentColor,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              "End Number",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              " *",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.red.shade700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _endNumController,
                          enabled: !_isRunning,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: "e.g. 52",
                            hintStyle: TextStyle(
                              fontSize: 12,
                              color: theme.hintColor.withValues(alpha: 0.6),
                            ),
                            prefixIcon: const Icon(
                              Icons.numbers_rounded,
                              color: accentColor,
                            ),
                            suffixIcon:
                                _endNumController.text.isNotEmpty && !_isRunning
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.clear_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () {
                                      _endNumController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: theme.cardColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: theme.dividerColor.withValues(
                                  alpha: 0.2,
                                ),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: theme.dividerColor.withValues(
                                  alpha: 0.2,
                                ),
                              ),
                            ),
                            focusedBorder: const OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(16),
                              ),
                              borderSide: BorderSide(
                                color: accentColor,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (_isRunning || _statusText.isNotEmpty) ...[
                Card(
                  elevation: 0,
                  color: accentColor.withValues(alpha: 0.08),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (_isRunning)
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: accentColor,
                                ),
                              )
                            else
                              Icon(
                                _progress >= 1.0
                                    ? Icons.check_circle_rounded
                                    : Icons.info_outline_rounded,
                                color: _progress >= 1.0
                                    ? Colors.green
                                    : accentColor,
                                size: 20,
                              ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _statusText,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: accentColor,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_isRunning || _progress > 0) ...[
                          const SizedBox(height: 12),
                          LinearProgressIndicator(
                            value: _progress,
                            backgroundColor: accentColor.withValues(alpha: 0.2),
                            color: accentColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isRunning ? null : _startUpdate,
                  icon: const Icon(Icons.cloud_upload_rounded),
                  label: Text(
                    _isRunning ? "Processing..." : "Import",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              if (_logs.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text(
                  "Updated Items",
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _logs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = _logs[index];
                    return Card(
                      margin: EdgeInsets.zero,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: (item.isSuccess ? Colors.green : Colors.red)
                              .withValues(alpha: 0.2),
                        ),
                      ),
                      child: ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 14,
                          backgroundColor:
                              (item.isSuccess ? Colors.green : Colors.red)
                                  .withValues(alpha: 0.1),
                          child: Text(
                            '${item.counter}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: item.isSuccess ? Colors.green : Colors.red,
                            ),
                          ),
                        ),
                        title: Text(
                          item.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          item.url,
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Icon(
                          item.isSuccess
                              ? Icons.check_circle_rounded
                              : Icons.error_rounded,
                          color: item.isSuccess ? Colors.green : Colors.red,
                          size: 18,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
