import 'package:flutter/material.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onDone,
  });

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final ValueNotifier<double> _pageOffsetNotifier = ValueNotifier<double>(0);
  int _currentIndex = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      imageAsset: 'assets/onboarding/slide_1.png',
      title: 'Welcome to DUFUTH SmartCare',
      body:
          'Book hospital appointments, manage your visits, and access important hospital information from one simple app.',
    ),
    _OnboardingSlide(
      imageAsset: 'assets/onboarding/slide_2.png',
      title: 'Book and Manage Appointments',
      body:
          'Choose a department, select a doctor, pick an available time, and manage your appointments with ease.',
    ),
    _OnboardingSlide(
      imageAsset: 'assets/onboarding/slide_3.png',
      title: 'Stay Updated and Informed',
      body:
          'Receive reminders, get appointment updates, and find answers to common questions whenever you need them.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _pageOffsetNotifier.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _pageController.addListener(() {
      if (!mounted) {
        return;
      }
      final nextOffset = _pageController.hasClients
          ? (_pageController.page ?? _currentIndex.toDouble())
          : _currentIndex.toDouble();
      _pageOffsetNotifier.value = nextOffset;
    });
  }

  Future<void> _handlePrimaryAction() async {
    if (_currentIndex == _slides.length - 1) {
      widget.onDone();
      return;
    }

    await _pageController.nextPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _handleBack() async {
    if (_currentIndex == 0) {
      return;
    }

    await _pageController.previousPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEAF4FF), Color(0xFFF9FCFF)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SizedBox(
                      width: 84,
                      child: _currentIndex == 0
                          ? null
                          : TextButton.icon(
                              onPressed: _handleBack,
                              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                              label: const Text('Back'),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                                foregroundColor: const Color(0xFF1E437A),
                              ),
                            ),
                    ),
                    if (_currentIndex != _slides.length - 1)
                      TextButton(
                        onPressed: widget.onDone,
                        child: const Text('Skip'),
                      )
                    else
                      const SizedBox(width: 84),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                      child: Column(
                        children: [
                          Expanded(
                            child: Center(
                              child: Image.asset(
                                slide.imageAsset,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: const Color(0xFF1E437A),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            slide.body,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: const Color(0xFF5F6F8A),
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                child: Column(
                  children: [
                    SizedBox(
                      width: 52,
                      height: 8,
                      child: ValueListenableBuilder<double>(
                        valueListenable: _pageOffsetNotifier,
                        builder: (context, pageOffset, child) {
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              const dotSize = 8.0;
                              const activeWidth = 18.0;
                              final slotWidth =
                                  (constraints.maxWidth - dotSize) /
                                  (_slides.length - 1);
                              final left = (pageOffset * slotWidth)
                                  .clamp(0.0, constraints.maxWidth - activeWidth);

                              return Stack(
                                alignment: Alignment.centerLeft,
                                children: [
                                  child!,
                                  Positioned(
                                    left: left,
                                    child: Container(
                                      height: dotSize,
                                      width: activeWidth,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF3A7AF3),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List<Widget>.generate(
                            _slides.length,
                            (index) => Container(
                              height: 8,
                              width: 8,
                              decoration: BoxDecoration(
                                color: const Color(0xFFD0DDF5),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        onPressed: _handlePrimaryAction,
                        child: Text(
                          _currentIndex == _slides.length - 1
                              ? 'Get Started'
                              : 'Next',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.imageAsset,
    required this.title,
    required this.body,
  });

  final String imageAsset;
  final String title;
  final String body;
}
