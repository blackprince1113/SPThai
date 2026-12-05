import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:superthai/core/services/auth_service.dart';
import 'package:superthai/core/services/notification_service.dart';
import 'package:superthai/ui/screens/auth/login_screen.dart';
import 'package:superthai/ui/screens/navigation/main_container.dart';
import 'package:superthai/ui/theme/app_theme.dart';
import 'package:superthai/ui/widgets/common/google_logo_widget.dart';

class OnboardingQuestionnaireScreen extends StatefulWidget {
  final VoidCallback? onComplete;

  const OnboardingQuestionnaireScreen({super.key, this.onComplete});

  @override
  State<OnboardingQuestionnaireScreen> createState() =>
      _OnboardingQuestionnaireScreenState();
}

class _OnboardingQuestionnaireScreenState
    extends State<OnboardingQuestionnaireScreen> {
  int _currentStep = 1;

  // Step 2 Data
  String? _selectedLevel;

  // Step 3 Data
  final Set<String> _canDoSkills = {};
  String? _canReadAlphabet;
  String? _tonesUnderstanding;

  // Step 4 Data
  String? _mainReason;

  // Step 5 Data
  final Set<String> _skillsToImprove = {};

  // Step 6 Data
  String? _dailyTime;
  String? _studyFrequency;

  // Step 7 Data (Reminder)
  int _reminderHour = 18; // Default 6:00 PM
  int _reminderMinute = 0;
  bool _isCustomTime = false;

  // Mark onboarding completed in SharedPreferences (no questionnaire data stored)
  Future<void> _saveQuestionnaireData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_onboarding', true);
  }

  Future<void> _handleLoggedInUserFinish() async {
    await _saveQuestionnaireData();
    if (widget.onComplete != null) widget.onComplete!();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const MainContainer(initialIndex: 3),
        ),
        (route) => false,
      );
    }
  }

  void _nextStep() {
    final user = AuthService.instance.currentUser;
    if (_currentStep == 7 && user != null) {
      _handleLoggedInUserFinish();
      return;
    }

    if (_currentStep < 8) {
      setState(() {
        _currentStep++;
      });
    }
  }

  void _prevStep() {
    if (_currentStep > 1) {
      setState(() {
        _currentStep--;
      });
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _finishAndSignup() async {
    await _saveQuestionnaireData();
    if (widget.onComplete != null) widget.onComplete!();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(initialIsLogin: false),
        ),
        (route) => false,
      );
    }
  }

  Future<void> _finishAndGoogle() async {
    await _saveQuestionnaireData();
    if (mounted) {
      try {
        final cred = await AuthService.instance.signInWithGoogle();
        if (cred != null) {
          if (widget.onComplete != null) widget.onComplete!();
          if (mounted) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (_) => const MainContainer(initialIndex: 3),
              ),
              (route) => false,
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Google sign in: $e"),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _finishAndLogin() async {
    await _saveQuestionnaireData();
    if (widget.onComplete != null) widget.onComplete!();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(initialIsLogin: true),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = AppTheme.primaryColor;

    return PopScope(
      canPop: _currentStep == 1,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentStep > 1) {
          _prevStep();
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              // Top Bar with progress
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: Column(
                  children: [
                    Center(
                      child: Text(
                        "Step $_currentStep of 8",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.grey[300] : Colors.grey[800],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _currentStep / 8.0,
                        minHeight: 6,
                        backgroundColor: isDark
                            ? Colors.grey[800]
                            : Colors.grey.withValues(alpha: 0.2),
                        valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                      ),
                    ),
                  ],
                ),
              ),

              // Step Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: _buildCurrentStepView(),
                ),
              ),

              // Bottom Action Bar (Continue Button for steps 1-6)
              if (_currentStep < 7)
                Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isContinueEnabled() ? _nextStep : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        disabledBackgroundColor:
                            primaryColor.withValues(alpha: 0.35),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: _isContinueEnabled() ? 4 : 0,
                      ),
                      child: const Text(
                        "Continue",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isContinueEnabled() {
    switch (_currentStep) {
      case 1:
        return true;
      case 2:
        return _selectedLevel != null;
      case 3:
        return true;
      case 4:
        return _mainReason != null;
      case 5:
        return _skillsToImprove.isNotEmpty;
      case 6:
        return _dailyTime != null && _studyFrequency != null;
      default:
        return true;
    }
  }

  Widget _buildCurrentStepView() {
    switch (_currentStep) {
      case 1:
        return _buildStep1();
      case 2:
        return _buildStep2();
      case 3:
        return _buildStep3();
      case 4:
        return _buildStep4();
      case 5:
        return _buildStep5();
      case 6:
        return _buildStep6();
      case 7:
        return _buildStep7Reminder();
      case 8:
        return _buildStep8Final();
      default:
        return const SizedBox.shrink();
    }
  }

  // ---------------------------------------------------------------------------
  // STEP 1: Welcome to Super Thai!
  // ---------------------------------------------------------------------------
  Widget _buildStep1() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "🇹🇭 Welcome to Super Thai!",
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        Text(
          "Learn Thai. Speak with Confidence.",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: const Color(0xFFFFB300),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF242424) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Welcome to Super Thai! We're excited to help you learn Thai and feel more confident communicating in everyday life.",
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: isDark ? Colors.grey[300] : Colors.grey[800],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                "Whether you're learning Thai for travel, work, relationships, or living in Thailand, we're here to help you every step of the way.",
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: isDark ? Colors.grey[300] : Colors.grey[800],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                "Before we begin, we'd like to get to know you a little better so we can create a learning experience that suits your needs.",
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 2: What's Your Current Thai Level?
  // ---------------------------------------------------------------------------
  Widget _buildStep2() {
    final levels = [
      {
        'title': '1. Complete Beginner (A0)',
        'subtitle': "I'm completely new to Thai.",
        'key': 'Complete Beginner (A0)',
      },
      {
        'title': '2. Beginner (A1)',
        'subtitle': 'I know some basic Thai words and expressions.',
        'key': 'Beginner (A1)',
      },
      {
        'title': '3. Elementary (A2)',
        'subtitle': 'I can communicate in simple everyday situations.',
        'key': 'Elementary (A2)',
      },
      {
        'title': '4. Intermediate (B1)',
        'subtitle': 'I can have everyday conversations in Thai.',
        'key': 'Intermediate (B1)',
      },
      {
        'title': '5. Upper Intermediate (B2)',
        'subtitle': 'I can communicate quite confidently in Thai.',
        'key': 'Upper Intermediate (B2)',
      },
      {
        'title': '6. Advanced (C1–C2)',
        'subtitle': 'I can communicate confidently and naturally in Thai.',
        'key': 'Advanced (C1–C2)',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "What's Your Current Thai Level?",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          "How would you describe your current Thai language level?",
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFFFB300),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          "Choose the option that best describes your Thai skills. Don't worry if you're not sure. You can change your level later.",
          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
        ),
        const SizedBox(height: 20),

        ...levels.map((item) {
          final isSelected = _selectedLevel == item['key'];
          return _buildSingleSelectCard(
            title: item['title']!,
            subtitle: item['subtitle'],
            isSelected: isSelected,
            onTap: () {
              setState(() {
                _selectedLevel = item['key'];
              });
            },
          );
        }),

        const SizedBox(height: 8),

        _buildOption7Card(),
      ],
    );
  }

  Widget _buildOption7Card() {
    return InkWell(
      onTap: () => _showLevelDetailsBottomSheet(),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.red.withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.help_outline_rounded, color: Colors.red, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    "7. I don't know my Thai language proficiency level",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    "(Click to view detailed guide to help you choose)",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.redAccent,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.red, size: 16),
          ],
        ),
      ),
    );
  }

  void _showLevelDetailsBottomSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final detailedLevels = [
      {
        'title': '1. Complete Beginner (A0)',
        'bullets': [
          "I'm completely new to Thai.",
          "I don't know much Thai.",
          "I can't read or write Thai.",
          "I only know a few basic words, such as Sawasdee or Khop Khun.",
        ],
        'key': 'Complete Beginner (A0)',
      },
      {
        'title': '2. Beginner (A1)',
        'bullets': [
          "I know some basic Thai words and expressions.",
          "I can introduce myself.",
          "I can say simple greetings and ask basic questions.",
          "I can understand a few common words and phrases.",
          "I still find it difficult to have a conversation.",
        ],
        'key': 'Beginner (A1)',
      },
      {
        'title': '3. Elementary (A2)',
        'bullets': [
          "I can communicate in simple everyday situations.",
          "I can order food and drinks.",
          "I can ask for directions and talk about daily activities.",
          "I can understand simple conversations when people speak slowly.",
          "I can make short sentences, but I still make mistakes.",
        ],
        'key': 'Elementary (A2)',
      },
      {
        'title': '4. Intermediate (B1)',
        'bullets': [
          "I can have everyday conversations in Thai.",
          "I can talk about my experiences, plans, work, and interests.",
          "I can understand the main points of everyday conversations.",
          "I can express my opinions and explain simple ideas.",
          "I sometimes struggle with vocabulary, grammar, and natural expressions.",
        ],
        'key': 'Intermediate (B1)',
      },
      {
        'title': '5. Upper Intermediate (B2)',
        'bullets': [
          "I can communicate quite confidently in Thai.",
          "I can have longer conversations about different topics.",
          "I can understand most everyday conversations.",
          "I can explain my opinions and discuss more complex subjects.",
          "I want to improve my fluency and sound more natural.",
        ],
        'key': 'Upper Intermediate (B2)',
      },
      {
        'title': '6. Advanced (C1–C2)',
        'bullets': [
          "I can communicate confidently and naturally in Thai.",
          "I can understand complex conversations and different speaking styles.",
          "I can discuss abstract topics and express detailed opinions.",
          "I understand many Thai expressions, idioms, and cultural references.",
          "I want to improve my accuracy, vocabulary, and understanding of Thai culture.",
        ],
        'key': 'Advanced (C1–C2)',
      },
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.shade300),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.red),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Please read the details below to determine your level, then select the option (1–6) that best describes your skills.",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      itemCount: detailedLevels.length,
                      itemBuilder: (context, index) {
                        final item = detailedLevels[index];
                        final isSelected = _selectedLevel == item['key'];
                        final bullets = item['bullets'] as List<String>;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primaryColor.withValues(alpha: 0.08)
                                : (isDark
                                    ? const Color(0xFF292929)
                                    : Colors.grey[50]),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primaryColor
                                  : (isDark
                                      ? Colors.grey[700]!
                                      : Colors.grey[300]!),
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: InkWell(
                            onTap: () {
                              setSheetState(() {});
                              setState(() {
                                _selectedLevel = item['key'] as String;
                              });
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item['title'] as String,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: isSelected
                                                ? AppTheme.primaryColor
                                                : null,
                                          ),
                                        ),
                                      ),
                                      if (isSelected)
                                        Icon(
                                          Icons.check_circle_rounded,
                                          color: AppTheme.primaryColor,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ...bullets.map(
                                    (bullet) => Padding(
                                      padding: const EdgeInsets.only(
                                          bottom: 4, left: 4),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text("• ",
                                              style: TextStyle(
                                                  fontWeight: FontWeight.bold)),
                                          Expanded(
                                            child: Text(
                                              bullet,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: isDark
                                                    ? Colors.grey[300]
                                                    : Colors.grey[800],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        _selectedLevel != null
                            ? "Confirm Level & Continue"
                            : "Close Guide",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 3: What Can You Do in Thai?
  // ---------------------------------------------------------------------------
  Widget _buildStep3() {
    final canDoList = [
      "I can speak Thai.",
      "I can understand spoken Thai.",
      "I can read Thai letters.",
      "I can write in Thai.",
      "I can read simple Thai sentences.",
      "I can have conversations with Thai people.",
      "I can understand Thai movies or TV shows.",
      "I know some Thai vocabulary but cannot use it confidently.",
    ];

    final alphabetList = [
      "Yes, I can read Thai fluently.",
      "I can read some Thai words.",
      "I know the Thai alphabet but read slowly.",
      "No, I cannot read Thai yet.",
    ];

    final toneList = [
      "Yes, I can recognize and pronounce the five tones.",
      "I understand some tones but often make mistakes.",
      "I find Thai tones difficult.",
      "I haven't learned Thai tones yet.",
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "What Can You Do in Thai?",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          "Let's learn a little more about your Thai skills.",
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFFFB300),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          "Select all the options that apply to you:",
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...canDoList.map((skill) {
          final isSelected = _canDoSkills.contains(skill);
          return _buildMultiSelectCard(
            title: skill,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _canDoSkills.remove(skill);
                } else {
                  _canDoSkills.add(skill);
                }
              });
            },
          );
        }),
        const SizedBox(height: 24),
        const Text(
          "Can you read the Thai alphabet?",
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...alphabetList.map((opt) {
          final isSelected = _canReadAlphabet == opt;
          return _buildSingleSelectCard(
            title: opt,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                _canReadAlphabet = opt;
              });
            },
          );
        }),
        const SizedBox(height: 24),
        const Text(
          "Can you understand Thai tones?",
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...toneList.map((opt) {
          final isSelected = _tonesUnderstanding == opt;
          return _buildSingleSelectCard(
            title: opt,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                _tonesUnderstanding = opt;
              });
            },
          );
        }),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 4: Why Are You Learning Thai?
  // ---------------------------------------------------------------------------
  Widget _buildStep4() {
    final reasons = [
      "Travel in Thailand.",
      "Living in Thailand.",
      "My Thai Partner.",
      "Work and Business.",
      "Studying in Thailand.",
      "Making Thai Friends.",
      "Understanding Thai Culture.",
      "Watching Thai Media.",
      "Personal Interest.",
      "I have another reason.",
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Why Are You Learning Thai?",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          "What's your main reason for learning Thai?",
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFFFB300),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          "Choose the reason that best describes your goal.",
          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
        ),
        const SizedBox(height: 20),
        ...reasons.map((reason) {
          final isSelected = _mainReason == reason;
          return _buildSingleSelectCard(
            title: reason,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                _mainReason = reason;
              });
            },
          );
        }),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 5: What Would You Like to Improve?
  // ---------------------------------------------------------------------------
  Widget _buildStep5() {
    final skills = [
      "Speaking",
      "Listening",
      "Pronunciation",
      "Vocabulary",
      "Grammar",
      "Everyday Conversations",
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "What Would You Like to Improve?",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          "Which Thai language skills would you like to focus on?",
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFFFB300),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          "Select as many as you like.",
          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
        ),
        const SizedBox(height: 20),
        ...skills.map((skill) {
          final isSelected = _skillsToImprove.contains(skill);
          return _buildMultiSelectCard(
            title: skill,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _skillsToImprove.remove(skill);
                } else {
                  _skillsToImprove.add(skill);
                }
              });
            },
          );
        }),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 6: Your Learning Preferences
  // ---------------------------------------------------------------------------
  Widget _buildStep6() {
    final timeList = [
      "5–10 minutes a day",
      "15–20 minutes a day",
      "30 minutes a day",
      "45–60 minutes a day",
      "More than 1 hour a day",
      "A few times a week",
    ];

    final frequencyList = [
      "Every day",
      "3–4 times a week",
      "1–2 times a week",
      "Whenever I have free time",
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Your Learning Preferences",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          "Let's find the best way for you to learn Thai.",
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFFFB300),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          "1. How much time can you spend learning Thai?",
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...timeList.map((time) {
          final isSelected = _dailyTime == time;
          return _buildSingleSelectCard(
            title: time,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                _dailyTime = time;
              });
            },
          );
        }),
        const SizedBox(height: 24),
        const Text(
          "2. How often would you like to study?",
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...frequencyList.map((freq) {
          final isSelected = _studyFrequency == freq;
          return _buildSingleSelectCard(
            title: freq,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                _studyFrequency = freq;
              });
            },
          );
        }),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 7: Daily Study Reminder (NEW STEP!)
  // ---------------------------------------------------------------------------
  Widget _buildStep7Reminder() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryOrange = AppTheme.primaryColor;

    final presetTimes = [
      {'title': '08:00 AM (Morning)', 'hour': 8, 'minute': 0},
      {'title': '12:00 PM (Midday)', 'hour': 12, 'minute': 0},
      {'title': '06:00 PM (Evening)', 'hour': 18, 'minute': 0},
      {'title': '09:00 PM (Night)', 'hour': 21, 'minute': 0},
    ];

    String formattedTime = _formatTimeOfDay(_reminderHour, _reminderMinute);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Daily Study Reminders",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          "Would you like us to remind you to practice Thai every day?",
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFFFB300),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          "Consistent practice is key to mastering Thai. Choose a time that works best for your daily schedule.",
          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
        ),
        const SizedBox(height: 24),

        // Preset Time Cards
        ...presetTimes.map((item) {
          final hour = item['hour'] as int;
          final minute = item['minute'] as int;
          final isSelected =
              !_isCustomTime && _reminderHour == hour && _reminderMinute == minute;

          return _buildSingleSelectCard(
            title: item['title'] as String,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                _isCustomTime = false;
                _reminderHour = hour;
                _reminderMinute = minute;
              });
            },
          );
        }),

        // Custom Time Picker Button
        _buildSingleSelectCard(
          title: _isCustomTime
              ? "Custom Time ($formattedTime)"
              : "Set Custom Time...",
          subtitle: "Tap to pick any hour and minute",
          isSelected: _isCustomTime,
          onTap: () async {
            final TimeOfDay? picked = await showTimePicker(
              context: context,
              initialTime:
                  TimeOfDay(hour: _reminderHour, minute: _reminderMinute),
            );
            if (picked != null) {
              setState(() {
                _isCustomTime = true;
                _reminderHour = picked.hour;
                _reminderMinute = picked.minute;
              });
            }
          },
        ),

        const SizedBox(height: 32),

        // Primary Action: Enable Daily Reminder
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton.icon(
            onPressed: () async {
              try {
                await NotificationService.instance.scheduleDailyReminder(
                  hour: _reminderHour,
                  minute: _reminderMinute,
                );
              } catch (_) {}
              if (mounted) {
                _nextStep();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryOrange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
            ),
            icon: const Icon(Icons.notifications_active_rounded,
                color: Colors.white),
            label: Text(
              "Set Daily Reminder ($formattedTime)",
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Secondary Action: Skip / Not Now
        Center(
          child: TextButton(
            onPressed: () async {
              await NotificationService.instance.cancelReminder();
              _nextStep();
            },
            child: Text(
              "No thanks, maybe later",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _formatTimeOfDay(int hour, int minute) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final formattedHour = hour % 12 == 0 ? 12 : hour % 12;
    final formattedMinute = minute.toString().padLeft(2, '0');
    return "$formattedHour:$formattedMinute $period";
  }

  // ---------------------------------------------------------------------------
  // STEP 8: You're Almost Ready! (Final Step)
  // ---------------------------------------------------------------------------
  Widget _buildStep8Final() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryOrange = AppTheme.primaryColor;
    final user = AuthService.instance.currentUser;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 12),
        const Text("🎉", style: TextStyle(fontSize: 64)),
        const SizedBox(height: 12),
        const Text(
          "You're Almost Ready!",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        Text(
          "Your Thai Learning Journey Starts Here!",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFFFFB300),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF242424) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                "Thank you for answering these questions.",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.grey[200] : Colors.grey[800],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "We're ready to help you build your Thai language skills with lessons designed around your current level, personal goals, and learning preferences.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: isDark ? Colors.grey[300] : Colors.grey[700],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Learn at your own pace, practice every day, and enjoy discovering the Thai language.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: isDark ? Colors.grey[300] : Colors.grey[700],
                ),
              ),
              if (user == null) ...[
                const SizedBox(height: 16),
                const Text(
                  "Create your account to save your progress and start learning!",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFFB300),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 32),

        if (user != null) ...[
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _handleLoggedInUserFinish,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryOrange,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
              ),
              icon: const Icon(Icons.person_rounded, color: Colors.white),
              label: const Text(
                "Go to Profile",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ] else ...[
          // Action 1: Continue with Google
          SizedBox(
            width: double.infinity,
            height: 56,
            child: OutlinedButton(
              onPressed: _finishAndGoogle,
              style: OutlinedButton.styleFrom(
                backgroundColor:
                    isDark ? const Color(0xFF2C2C2C) : Colors.white,
                side: BorderSide(
                  color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 1,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const GoogleLogoWidget(size: 22),
                  const SizedBox(width: 12),
                  Text(
                    "Continue with Google",
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF333333),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Action 2: Sign up with Email
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _finishAndSignup,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryOrange,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
              ),
              icon: const Icon(Icons.email_outlined, color: Colors.white),
              label: const Text(
                "Sign up with Email",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Action 3: Already have an account? Log In
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Already have an account? ",
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              GestureDetector(
                onTap: _finishAndLogin,
                child: const Text(
                  "Log In",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFFB300),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),
          Text(
            "By creating an account, you agree to our Terms of Service and Privacy Policy.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.grey[500] : Colors.grey[500],
            ),
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Card UI Components
  // ---------------------------------------------------------------------------
  Widget _buildSingleSelectCard({
    required String title,
    String? subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = AppTheme.primaryColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isSelected
            ? primaryColor.withValues(alpha: 0.08)
            : (isDark ? const Color(0xFF242424) : Colors.white),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected
              ? primaryColor
              : (isDark ? Colors.grey[800]! : Colors.grey[300]!),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w600,
                        color: isSelected
                            ? primaryColor
                            : (isDark ? Colors.grey[200] : Colors.grey[900]),
                      ),
                    ),
                    if (subtitle != null && subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? primaryColor : Colors.grey,
                    width: isSelected ? 6 : 2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMultiSelectCard({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = AppTheme.primaryColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isSelected
            ? primaryColor.withValues(alpha: 0.08)
            : (isDark ? const Color(0xFF242424) : Colors.white),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected
              ? primaryColor
              : (isDark ? Colors.grey[800]! : Colors.grey[300]!),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                color: isSelected ? primaryColor : Colors.grey,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? primaryColor
                        : (isDark ? Colors.grey[200] : Colors.grey[900]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
