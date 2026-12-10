import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/app_strings.dart';

/// First-run onboarding: the three pages from the ui-strings catalogue
/// (onboard_1..3). Shown once, until the user finishes or skips it and
/// the host records that fact (see PantryExpiryApp).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  /// Called when the user taps Skip or Get started.
  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  static const _pages = [
    ('onboard_1_title', 'onboard_1_body', Icons.timer_outlined),
    ('onboard_2_title', 'onboard_2_body', Icons.notifications_outlined),
    ('onboard_3_title', 'onboard_3_body', Icons.lock_outlined),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool get _isLastPage => _page == _pages.length - 1;

  void _next() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (!_isLastPage)
            TextButton(
              key: const ValueKey('onboarding-skip'),
              onPressed: widget.onFinished,
              child: Text(strings.t('btn_skip')),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) {
                  final (titleKey, bodyKey, icon) = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, size: 84, color: theme.colorScheme.primary),
                        const SizedBox(height: 24),
                        Text(
                          strings.t(titleKey),
                          style: theme.textTheme.headlineSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          strings.t(bodyKey),
                          style: theme.textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == _page
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: ValueKey(
                    _isLastPage ? 'onboarding-done' : 'onboarding-next',
                  ),
                  onPressed: _isLastPage ? widget.onFinished : _next,
                  child: Text(
                    strings.t(_isLastPage ? 'btn_get_started' : 'btn_next'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
