import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:superthai/core/models/models.dart';
import 'package:superthai/core/services/data_service.dart';
import 'package:superthai/ui/widgets/common/shared_core_widgets.dart';
import 'package:superthai/ui/widgets/editor/category_picker.dart';
import 'package:superthai/ui/widgets/settings/shared_settings_widgets.dart';
import 'package:superthai/ui/widgets/shared_widgets.dart';

class _LottieItem {
  final int index;
  final bool isCategoryIcon;
  final String categoryName;
  final LessonPlan? plan;
  final List<LessonPlan> categoryPlans;

  _LottieItem({
    required this.index,
    required this.isCategoryIcon,
    required this.categoryName,
    this.plan,
    required this.categoryPlans,
  });

  String get displayText {
    if (isCategoryIcon) {
      return 'Category Icon "$categoryName"';
    } else {
      return plan?.title ?? '';
    }
  }

  String get typeDisplayName {
    return isCategoryIcon ? 'category icon' : 'lesson';
  }

  String get currentLottieUrl {
    if (isCategoryIcon) {
      return categoryPlans.isNotEmpty
          ? (categoryPlans.first.categoryLottieUrl ?? '')
          : '';
    } else {
      return plan?.lottieUrl ?? '';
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
  String? _selectedCategory;
  String _selectedEmoji = '📚';
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _endNumController = TextEditingController();

  bool _isLoadingItems = false;
  bool _isRunning = false;
  double _progress = 0.0;
  String _statusText = '';
  List<_LottieItem> _targetItems = [];
  final List<_LogItem> _logs = [];

  @override
  void dispose() {
    _urlController.dispose();
    _endNumController.dispose();
    super.dispose();
  }

  Future<void> _selectCategory() async {
    final result = await showCategoryPicker(context);
    if (result != null && result['name'] != null) {
      setState(() {
        _selectedCategory = result['name'];
        _selectedEmoji = result['emoji'] ?? '📚';
      });
      _loadCategoryItems(result['name']!);
    }
  }

  Future<void> _loadCategoryItems(String category) async {
    setState(() {
      _isLoadingItems = true;
      _targetItems = [];
    });

    try {
      final allPlans = await DataService.instance.getAllLessonPlans();
      final categoryPlans =
          allPlans.where((p) => p.category == category).toList()
            ..sort((a, b) => a.index.compareTo(b.index));

      final List<_LottieItem> items = [];
      int globalIndex = 1;

      items.add(
        _LottieItem(
          index: globalIndex++,
          isCategoryIcon: true,
          categoryName: category,
          categoryPlans: categoryPlans,
        ),
      );

      for (var plan in categoryPlans) {
        items.add(
          _LottieItem(
            index: globalIndex++,
            isCategoryIcon: false,
            categoryName: category,
            plan: plan,
            categoryPlans: categoryPlans,
          ),
        );
      }

      if (mounted) {
        setState(() {
          _targetItems = items;
          _isLoadingItems = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingItems = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading data: $e')));
      }
    }
  }

  int? _extractStartNumber(String inputUrl) {
    final trimmed = inputUrl.trim();
    if (trimmed.isEmpty) return null;

    final regex = RegExp(r'^(.*/|\s*)(.*?)(\d+)(\.[a-zA-Z0-9]+)?$');
    final match = regex.firstMatch(trimmed);
    if (match != null) {
      return int.tryParse(match.group(3)!);
    }
    return null;
  }

  String _generateLottieUrl(
    String inputUrl,
    int index, {
    required int? endNumber,
  }) {
    if (endNumber == null) return '';

    final trimmed = inputUrl.trim();
    if (trimmed.isEmpty) return '';

    final regex = RegExp(r'^(.*/|\s*)(.*?)(\d+)(\.[a-zA-Z0-9]+)?$');
    final match = regex.firstMatch(trimmed);

    if (match != null) {
      final prefix = (match.group(1) ?? '') + (match.group(2) ?? '');
      final numStr = match.group(3)!;
      final ext = match.group(4) ?? '';

      final startNumber = int.tryParse(numStr) ?? 1;
      final targetNumber = startNumber + (index - 1);

      if (targetNumber > endNumber) {
        return '';
      }

      final bool hasLeadingZero = numStr.length > 1 && numStr.startsWith('0');
      final formattedNumber = hasLeadingZero
          ? targetNumber.toString().padLeft(numStr.length, '0')
          : targetNumber.toString();

      return '$prefix$formattedNumber$ext';
    }

    return '';
  }

  Future<void> _onCopyAndExport() async {
    if (_selectedCategory == null || _selectedCategory!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category first')),
      );
      return;
    }

    if (_targetItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No lesson items found in this category'),
        ),
      );
      return;
    }

    final safeCategory = _selectedCategory!
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^a-z0-9_]'), '');
    final filename = '${safeCategory}_lottie.xlsx';

    final confirm = await ThaiDialogs.showConfirmDialog(
      context,
      title: "Confirm Export",
      content:
          "Do you want to copy and save the category list as $filename to Downloads folder?",
      confirmLabel: "Yes",
      cancelLabel: "No",
    );
    if (!confirm) return;

    final buffer = StringBuffer();
    buffer.writeln('${_selectedCategory!}\t');
    for (var item in _targetItems) {
      buffer.writeln(
        '${item.index}.${item.displayText}\t${item.typeDisplayName}',
      );
    }

    final content = buffer.toString();

    await Clipboard.setData(ClipboardData(text: content));

    String savedPathMessage = '';
    try {
      Directory? downloadDir;
      if (Platform.isAndroid) {
        downloadDir = Directory('/storage/emulated/0/Download');
        if (!await downloadDir.exists()) {
          await downloadDir.create(recursive: true);
        }
      } else {
        downloadDir = Directory.systemTemp;
      }

      final file = File('${downloadDir.path}/$filename');
      await file.writeAsString(content);
      savedPathMessage = ' and saved $filename to Downloads folder';
    } catch (e) {
      debugPrint("File save error: $e");
      savedPathMessage = ' (Failed to save file: $e)';
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('List items copied successfully$savedPathMessage'),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _startUpdate() async {
    if (_selectedCategory == null || _selectedCategory!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category first')),
      );
      return;
    }

    final baseUrl = _urlController.text.trim();
    if (baseUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the Lottie link')),
      );
      return;
    }

    final startNum = _extractStartNumber(baseUrl);
    if (startNum == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The link must contain a number in the filename (e.g. 1.lottie or 20.lottie)',
          ),
        ),
      );
      return;
    }

    final endNumText = _endNumController.text.trim();
    if (endNumText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the end number')),
      );
      return;
    }

    final endNum = int.tryParse(endNumText);
    if (endNum == null || endNum <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid end number')),
      );
      return;
    }

    if (startNum > endNum) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'End number ($endNum) cannot be less than starting number ($startNum)',
          ),
        ),
      );
      return;
    }

    if (_targetItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No lesson items found in this category'),
        ),
      );
      return;
    }

    final confirm = await ThaiDialogs.showConfirmDialog(
      context,
      title: "Confirm Import Lottie Images",
      content:
          "Do you want to update Lottie image URLs for category \"$_selectedCategory\"?",
      warningText: "This action cannot be undone.",
      confirmLabel: "Yes",
      cancelLabel: "No",
    );
    if (!confirm) return;

    _performImport();
  }

  Future<void> _performImport() async {
    setState(() {
      _isRunning = true;
      _progress = 0.0;
      _statusText = 'Preparing import...';
      _logs.clear();
    });

    try {
      final inputUrl = _urlController.text.trim();
      final endNumText = _endNumController.text.trim();
      final int? endNumber = int.tryParse(endNumText);
      final firestore = FirebaseFirestore.instance;

      int updatedCount = 0;
      final totalItems = _targetItems.length;

      for (int i = 0; i < totalItems; i++) {
        final item = _targetItems[i];
        final generatedUrl = _generateLottieUrl(
          inputUrl,
          item.index,
          endNumber: endNumber,
        );

        if (generatedUrl.isEmpty) {
          continue;
        }

        if (mounted) {
          setState(() {
            _progress = (i + 1) / totalItems;
            _statusText =
                'Updating (${i + 1}/$totalItems): ${item.displayText}';
          });
        }

        try {
          if (item.isCategoryIcon) {
            for (final plan in item.categoryPlans) {
              await firestore
                  .collection('lesson_plans_v2')
                  .doc(plan.id)
                  .update({'categoryLottieUrl': generatedUrl});
            }
          } else {
            final plan = item.plan!;
            await firestore
                .collection('lesson_plans_v2')
                .doc(plan.id)
                .update({'lottieUrl': generatedUrl});
          }

          updatedCount++;
          if (mounted) {
            setState(() {
              _logs.insert(
                0,
                _LogItem(
                  counter: item.index,
                  title: item.displayText,
                  url: generatedUrl,
                  isSuccess: true,
                ),
              );
            });
          }
        } catch (e) {
          if (mounted) {
            setState(() {
              _logs.insert(
                0,
                _LogItem(
                  counter: item.index,
                  title: item.displayText,
                  url: generatedUrl,
                  isSuccess: false,
                  errorMessage: e.toString(),
                ),
              );
            });
          }
        }
      }

      DataService.instance.invalidatePlansCache();

      if (mounted) {
        setState(() {
          _isRunning = false;
          _progress = 1.0;
          _statusText = 'Successfully updated $updatedCount items.';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Lottie images imported successfully! Updated $updatedCount items.',
            ),
            backgroundColor: Colors.green,
          ),
        );

        if (_selectedCategory != null) {
          _loadCategoryItems(_selectedCategory!);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isRunning = false;
          _statusText = 'Error: $e';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Color _getTypeColor(bool isCategoryIcon) {
    return isCategoryIcon ? Colors.purple : Colors.blue;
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
        appBar: ThaiAppBar(
          title: "Import Lottie Images",
          showProfile: false,
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.file_download_rounded),
              tooltip: "Copy / Download",
              onPressed: _isRunning ? null : _onCopyAndExport,
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                elevation: 0,
                color: theme.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.2),
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _isRunning ? null : _selectCategory,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _selectedCategory != null ? _selectedEmoji : '📚',
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "CATEGORY",
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: accentColor,
                                  letterSpacing: 1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _selectedCategory ?? "Select Category",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: _selectedCategory != null
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: _selectedCategory != null
                                      ? theme.textTheme.bodyLarge?.color
                                      : theme.hintColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_drop_down_circle_outlined,
                          color: accentColor,
                        ),
                      ],
                    ),
                  ),
                ),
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

              const SizedBox(height: 24),

              if (_selectedCategory != null) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Items to be updated (${_targetItems.length})",
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "category icon, lesson",
                      style: TextStyle(fontSize: 10, color: theme.hintColor),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_isLoadingItems)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_targetItems.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        "No lesson items in this category",
                        style: TextStyle(color: theme.hintColor),
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _targetItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final item = _targetItems[idx];
                      final inputUrl = _urlController.text.trim();
                      final endNumText = _endNumController.text.trim();
                      final int? endNumber = int.tryParse(endNumText);
                      final int? startNumber = _extractStartNumber(inputUrl);

                      final generatedUrl =
                          (inputUrl.isNotEmpty && endNumber != null)
                              ? _generateLottieUrl(
                                  inputUrl,
                                  item.index,
                                  endNumber: endNumber,
                                )
                              : item.currentLottieUrl;

                      final bool isInvalidLink =
                          inputUrl.isNotEmpty && startNumber == null;
                      final bool isMissingEndNumber = endNumText.isEmpty;
                      final bool isInvalidEndNumber =
                          endNumText.isNotEmpty && endNumber == null;
                      final bool isEndNumberSmaller =
                          endNumber != null &&
                          startNumber != null &&
                          endNumber < startNumber;
                      final bool isExceedingEndNumber =
                          endNumber != null &&
                          startNumber != null &&
                          (startNumber + item.index - 1) > endNumber;

                      return Card(
                        margin: EdgeInsets.zero,
                        elevation: 0,
                        color: theme.cardColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: theme.dividerColor.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: accentColor.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  "${item.index}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: accentColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.displayText,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _getTypeColor(
                                              item.isCategoryIcon,
                                            ).withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            item.typeDisplayName,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: _getTypeColor(
                                                item.isCategoryIcon,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (isInvalidLink) ...[
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Link must contain a number in the filename (e.g. 1.lottie or 20.lottie)',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.red,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ] else if (isMissingEndNumber &&
                                        inputUrl.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Please enter an end number',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.orange,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ] else if (isInvalidEndNumber) ...[
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Please enter a valid end number',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.red,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ] else if (isEndNumberSmaller) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'End number ($endNumber) cannot be less than start number ($startNumber)',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.red,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ] else if (isExceedingEndNumber) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Skipped (exceeds end number $endNumber)',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: theme.hintColor.withValues(
                                            alpha: 0.7,
                                          ),
                                          fontStyle: FontStyle.italic,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ] else if (generatedUrl.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        generatedUrl,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: inputUrl.isNotEmpty
                                              ? Colors.green.shade700
                                              : theme.hintColor,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],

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
