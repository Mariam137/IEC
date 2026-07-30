import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/widgets/stage_card.dart';
import '../../models/practice_session.dart';
import '../../providers/practice_setup_provider.dart';

class RandomTopicScreen extends ConsumerStatefulWidget {
  const RandomTopicScreen({super.key});

  @override
  ConsumerState<RandomTopicScreen> createState() => _RandomTopicScreenState();
}

class _RandomTopicScreenState extends ConsumerState<RandomTopicScreen> {
  final _random = Random();
  
  static const _topics = [
    'The impact of social media on mental health',
    'How artificial intelligence is changing the job market',
    'The importance of sustainable living',
    'The future of space exploration',
    'The benefits of learning a second language',
    'The role of education in reducing poverty',
    'The ethics of genetic engineering',
    'The history of the internet',
    'The impact of climate change on agriculture',
    'The importance of emotional intelligence',
    'The future of renewable energy',
    'The role of technology in modern medicine',
    'The benefits of mindfulness and meditation',
    'The impact of globalization on local cultures',
    'The importance of financial literacy',
    'The future of autonomous vehicles',
    'The role of art in society',
    'The impact of the COVID-19 pandemic on work-life balance',
    'The importance of critical thinking in the age of misinformation',
    'The future of virtual and augmented reality',
    'The role of sports in character building',
    'The impact of fast fashion on the environment',
    'The importance of mental health awareness in schools',
    'The future of biotechnology',
    'The role of volunteerism in community development',
    'The impact of urban planning on public health',
    'The importance of cybersecurity in the digital age',
    'The future of 3D printing',
    'The role of philosophy in everyday life',
    'The impact of music on the human brain',
  ];

  String? _selectedTopic;
  Duration? _selectedDuration;
  bool _isGenerating = false;

  void _generateRandomChallenge() async {
    setState(() {
      _isGenerating = true;
      _selectedTopic = null;
      _selectedDuration = null;
    });

    // Simulate some "generating" animation time
    await Future.delayed(const Duration(milliseconds: 800));

    setState(() {
      _selectedTopic = _topics[_random.nextInt(_topics.length)];
      // Random duration between 1 and 3 minutes
      final minutes = _random.nextInt(3) + 1;
      final seconds = _random.nextInt(60);
      _selectedDuration = Duration(minutes: minutes, seconds: seconds);
      _isGenerating = false;
    });
  }

  void _startChallenge() {
    if (_selectedTopic == null || _selectedDuration == null) return;

    final notifier = ref.read(practiceSetupProvider.notifier);
    notifier.reset();
    notifier.preselect(PracticeType.randomTopicChallenge);
    notifier.setPresentationTopic(_selectedTopic!);
    notifier.setDuration(_selectedDuration!);
    
    context.push(AppRoutes.liveSession);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Random Topic Challenge'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Train your spontaneous speaking skills with a random topic and a random time limit.',
                style: TextStyle(color: colors.textSecondary, fontSize: 16),
              ),
              const SizedBox(height: 40),
              Expanded(
                child: Center(
                  child: _isGenerating
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(color: colors.primaryAccent),
                            const SizedBox(height: 20),
                            Text(
                              'Finding a challenge...',
                              style: TextStyle(color: colors.textMuted),
                            ),
                          ],
                        )
                      : _selectedTopic == null
                          ? _buildEmptyState()
                          : _buildChallengeCard(),
                ),
              ),
              const SizedBox(height: 40),
              if (_selectedTopic != null && !_isGenerating)
                ElevatedButton(
                  onPressed: _startChallenge,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: colors.primaryAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Start Challenge',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _isGenerating ? null : _generateRandomChallenge,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(color: colors.primaryAccent),
                  foregroundColor: colors.primaryAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  _selectedTopic == null ? 'Generate Topic' : 'Try Another Topic',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.lightbulb_outline_rounded,
          size: 80,
          color: colors.textMuted.withValues(alpha: 0.3),
        ),
        const SizedBox(height: 24),
        Text(
          'Ready to be challenged?',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Click the button below to get a topic',
          style: TextStyle(color: colors.textMuted),
        ),
      ],
    );
  }

  Widget _buildChallengeCard() {
    final colors = context.colors;
    return StageCard(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: colors.primaryAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'YOUR TOPIC',
                style: TextStyle(
                  color: colors.primaryAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _selectedTopic!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.timer_outlined, color: colors.textMuted, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Duration: ${_selectedDuration!.inMinutes}m ${_selectedDuration!.inSeconds.remainder(60)}s',
                  style: TextStyle(
                    fontSize: 16,
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
