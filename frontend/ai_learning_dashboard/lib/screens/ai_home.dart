import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../widgets/studio_surface.dart';

class AiHome extends StatelessWidget {
  const AiHome({
    super.key,
    required this.onChat,
    required this.onRecommendations,
    required this.onInsights,
  });

  final void Function([String? draft]) onChat;
  final VoidCallback onRecommendations;
  final VoidCallback onInsights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final language = Localizations.localeOf(context).languageCode;
    String label(String fr, String en, String ar) => switch (language) {
      'ar' => ar,
      'en' => en,
      _ => fr,
    };
    final ideas = [
      (
        Icons.calendar_today_rounded,
        label('Planifier mes révisions', 'Plan my revision', 'خطّط لمراجعتي'),
        label(
          'Aide-moi à organiser mes révisions pour cette semaine. Demande-moi mes disponibilités et mes priorités.',
          'Help me plan this week’s revision. Ask about my schedule and priorities.',
          'ساعدني في تنظيم مراجعتي لهذا الأسبوع. اسألني عن أوقات فراغي وأولوياتي.',
        ),
      ),
      (
        Icons.lightbulb_outline_rounded,
        label('Comprendre une notion', 'Explain a concept', 'اشرح لي مفهومًا'),
        label(
          'Demande-moi quelle notion je veux comprendre, puis explique-la avec un exemple simple.',
          'Ask which concept I want to understand, then explain it with a simple example.',
          'اسألني عن المفهوم الذي أريد فهمه ثم اشرحه بمثال بسيط.',
        ),
      ),
      (
        Icons.quiz_outlined,
        label('Tester mes connaissances', 'Quiz me', 'اختبر معلوماتي'),
        label(
          'Demande-moi un sujet, puis pose-moi cinq questions, une à la fois. Corrige chaque réponse.',
          'Ask me for a topic, then quiz me with five questions, one at a time. Give feedback on each answer.',
          'اسألني عن الموضوع ثم اطرح خمسة أسئلة واحدًا تلو الآخر وصحّح كل إجابة.',
        ),
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.aiTitle),
        actions: [
          IconButton(
            tooltip: context.l10n.aiRecommendationsTooltip,
            onPressed: onRecommendations,
            icon: const Icon(Icons.tips_and_updates_outlined),
          ),
          IconButton(
            tooltip: label(
              'Analyses avancées',
              'Advanced analytics',
              'تحليلات متقدمة',
            ),
            onPressed: onInsights,
            icon: const Icon(Icons.insights_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 490),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StudioBanner(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            size: 34,
                            color: Studio.paper,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          label(
                            'Que veux-tu réviser ?',
                            'What would you like to study?',
                            'ماذا تريد أن تراجع؟',
                          ),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Studio.paper,
                            letterSpacing: -.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 22),
                        FilledButton.icon(
                          onPressed: () => onChat(),
                          style: FilledButton.styleFrom(
                            backgroundColor: Studio.paper,
                            foregroundColor: Studio.ink,
                            minimumSize: const Size(0, 52),
                          ),
                          icon: const Icon(Icons.chat_bubble_outline_rounded),
                          label: Text(
                            label(
                              'Poser une question',
                              'Ask a question',
                              'اطرح سؤالًا',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    label(
                      'Idées pour commencer',
                      'Try a suggestion',
                      'اقتراحات للبدء',
                    ),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final (icon, title, draft) in ideas)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Material(
                        color: context.semanticColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          leading: StudioIcon(
                            icon,
                            tone: icon == Icons.lightbulb_outline_rounded
                                ? context.semanticColors.violet
                                : icon == Icons.quiz_outlined
                                ? context.semanticColors.success
                                : colors.primary,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          title: Text(title),
                          trailing: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 19,
                          ),
                          onTap: () => onChat(draft),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
