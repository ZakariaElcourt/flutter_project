import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/chat_repository.dart';
import '../widgets/assistant_markdown.dart';
import '../theme/app_theme.dart';
import '../widgets/studio_surface.dart';

class AssistantChatSheet extends StatefulWidget {
  const AssistantChatSheet({
    super.key,
    required this.repository,
    required this.onConversationChanged,
    this.initialConversation,
    this.draft,
  });

  final ChatRepository repository;
  final String? initialConversation;
  final String? draft;
  final ValueChanged<String?> onConversationChanged;

  static String label(BuildContext context) =>
      _s(context, 'Assistant IA', 'AI Assistant', 'مساعد الذكاء الاصطناعي');

  static String _s(BuildContext context, String fr, String en, String ar) =>
      switch (Localizations.localeOf(context).languageCode) {
        'ar' => ar,
        'en' => en,
        _ => fr,
      };

  @override
  State<AssistantChatSheet> createState() => _AssistantChatSheetState();
}

class _AssistantChatSheetState extends State<AssistantChatSheet> {
  static const _maxBytes = 5 * 1024 * 1024;
  late final _question = TextEditingController(text: widget.draft);
  final _scroll = ScrollController();
  late final _session = widget.repository.session;
  List<Map<String, dynamic>> _conversations = [];
  Map<String, dynamic>? _conversation;
  String? _selected;
  String _mode = 'auto';
  String? _error;
  String? _pendingQuestion;
  bool _busy = true;
  bool _uploading = false;

  bool get _active => mounted && _session == widget.repository.session;

  String _s(String fr, String en, String ar) =>
      AssistantChatSheet._s(context, fr, en, ar);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_active) _run(() => _refresh(widget.initialConversation));
    });
  }

  @override
  void dispose() {
    _question.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool upload = false,
  }) async {
    if (!_active) return;
    setState(() {
      _busy = true;
      _uploading = upload;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (_active) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (_active) {
        setState(() {
          _busy = false;
          _uploading = false;
          _pendingQuestion = null;
        });
      }
    }
  }

  Future<void> _refresh([String? preferred]) async {
    final conversations = await widget.repository.conversations();
    if (!_active) return;
    final chosen = conversations.any((row) => row['id'].toString() == preferred)
        ? preferred
        : conversations.isEmpty
        ? null
        : conversations.first['id'].toString();
    final detail = chosen == null ? null : await widget.repository.read(chosen);
    if (!_active) return;
    setState(() {
      _conversations = conversations;
      _selected = chosen;
      _conversation = detail;
    });
    widget.onConversationChanged(chosen);
    if (ChatRepository.rows(detail?['messages']).isNotEmpty) {
      _scrollToLatest();
    } else if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  Future<String?> _ensureConversation() async {
    if (_selected != null) return _selected;
    final row = await widget.repository.create();
    if (!_active) return null;
    final id = row['id'].toString();
    await _refresh(id);
    return _active ? id : null;
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_active || !_scroll.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
        return;
      }
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _newConversation() => _run(() async {
    final row = await widget.repository.create();
    if (!_active) return;
    _question.clear();
    await _refresh(row['id'].toString());
  });

  Future<void> _send() async {
    final question = _question.text.trim();
    if (_busy || question.isEmpty || question.length > 2000) return;
    await _run(() async {
      final id = await _ensureConversation();
      if (!_active || id == null) return;
      setState(() => _pendingQuestion = question);
      _scrollToLatest();
      await widget.repository.send(id, question, _mode);
      if (!_active) return;
      _question.clear();
      setState(() => _pendingQuestion = null);
      await _refresh(id);
    });
  }

  Future<void> _pickFile() => _run(() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'docx', 'txt', 'csv', 'xlsx', 'pptx'],
    );
    if (!_active || result.isEmpty) return;
    final file = result.single;
    final length = file.lengthSync();
    if (length != null && (length <= 0 || length > _maxBytes)) {
      throw FormatException(
        _s(
          'Choisis un document non vide de 5 Mo maximum.',
          'Choose a non-empty document up to 5 MB.',
          'اختر مستندًا غير فارغ بحجم لا يتجاوز 5 ميغابايت.',
        ),
      );
    }
    final bytes = BytesBuilder(copy: false);
    await for (final part in file.readAsByteStream()) {
      if (!_active) return;
      if (bytes.length + part.length > _maxBytes) {
        throw const FormatException('5 MB maximum');
      }
      bytes.add(part);
    }
    if (bytes.isEmpty) throw const FormatException('Empty document');
    if (!_active) return;
    final id = await _ensureConversation();
    if (!_active || id == null) return;
    await widget.repository.upload(id, file.name, bytes.takeBytes());
    if (_active) await _refresh(id);
  }, upload: true);

  Future<void> _rename() async {
    final id = _selected;
    if (id == null) return;
    var value = _conversation?['title']?.toString() ?? '';
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_s('Renommer', 'Rename', 'إعادة تسمية')),
        content: TextFormField(
          initialValue: value,
          maxLength: 100,
          autofocus: true,
          onChanged: (text) => value = text,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(_s('Annuler', 'Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(value.trim()),
            child: Text(_s('Enregistrer', 'Save', 'حفظ')),
          ),
        ],
      ),
    );
    if (!_active || title == null || title.isEmpty) return;
    await _run(() async {
      await widget.repository.rename(id, title);
      if (_active) await _refresh(id);
    });
  }

  Future<bool> _confirm(String title, String description) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(description),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(_s('Annuler', 'Cancel', 'إلغاء')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(_s('Supprimer', 'Delete', 'حذف')),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _deleteConversation() async {
    final id = _selected;
    if (id == null ||
        !await _confirm(
          _s(
            'Supprimer la conversation ?',
            'Delete conversation?',
            'حذف المحادثة؟',
          ),
          _s(
            'Les messages et documents de cette conversation seront supprimés.',
            'Messages and documents in this conversation will be deleted.',
            'ستُحذف الرسائل والمستندات في هذه المحادثة.',
          ),
        ) ||
        !_active) {
      return;
    }
    await _run(() async {
      await widget.repository.delete(id);
      if (_active) await _refresh();
    });
  }

  Future<void> _deleteDocument(Map<String, dynamic> doc) async {
    final id = _selected;
    if (id == null ||
        !await _confirm(
          _s('Supprimer le document ?', 'Delete document?', 'حذف المستند؟'),
          doc['filename'].toString(),
        ) ||
        !_active) {
      return;
    }
    await _run(() async {
      await widget.repository.removeDocument(id, doc['id'].toString());
      if (_active) await _refresh(id);
    });
  }

  String _sourceTitle(Map<String, dynamic> source) {
    final filename = source['filename']?.toString() ?? '';
    final index = source['index'];
    final label = index == null ? filename : '[$index] $filename';
    final page = source['page'];
    if (page == null) return label;
    return '$label · ${_s('p.', 'p.', 'ص.')} $page';
  }

  Widget _message(Map<String, dynamic> message) {
    final colors = Theme.of(context).colorScheme;
    final mine = message['role'] == 'user';
    final content = message['content']?.toString() ?? '';
    final sources = ChatRepository.rows(message['sources']);
    final (kind, glyph) = switch (message['mode']) {
      'student' => (
        _s('Mes résultats', 'My results', 'نتائجي'),
        Icons.school_outlined,
      ),
      'document' => (
        _s('Document', 'Document', 'المستند'),
        Icons.description_outlined,
      ),
      'hybrid' => (
        _s('Cours et résultats', 'Course and results', 'الدرس والنتائج'),
        Icons.layers_outlined,
      ),
      'general' => (
        _s('Général', 'General', 'عام'),
        Icons.auto_awesome_rounded,
      ),
      _ => (AssistantChatSheet.label(context), Icons.auto_awesome_rounded),
    };
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: mine
              ? (MediaQuery.sizeOf(context).width * .78).clamp(0.0, 480.0)
              : 680,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: mine ? colors.primary : context.semanticColors.surface,
          border: mine
              ? null
              : Border.all(color: context.semanticColors.border),
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(20),
            topEnd: const Radius.circular(20),
            bottomStart: Radius.circular(mine ? 20 : 6),
            bottomEnd: Radius.circular(mine ? 6 : 20),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(glyph, size: 17, color: colors.primary),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      kind,
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(color: colors.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            if (mine)
              SelectableText(
                content,
                style: TextStyle(color: colors.onPrimary, height: 1.45),
              )
            else
              AssistantMarkdown(content),
            if (!mine) ...[
              Wrap(
                spacing: 6,
                children: [
                  IconButton(
                    tooltip: _s('Copier', 'Copy', 'نسخ'),
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: content)),
                    icon: const Icon(Icons.content_copy, size: 17),
                  ),
                  for (final source in sources)
                    ActionChip(
                      backgroundColor: context.semanticColors.infoSoft,
                      avatar: const Icon(Icons.description_outlined, size: 16),
                      label: Text(
                        _sourceTitle(source),
                        overflow: TextOverflow.ellipsis,
                      ),
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: Text(_sourceTitle(source)),
                          content: SingleChildScrollView(
                            child: SelectableText(
                              source['excerpt']?.toString() ?? '',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(),
                              child: Text(_s('Fermer', 'Close', 'إغلاق')),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final messages = ChatRepository.rows(_conversation?['messages']);
    final docs = ChatRepository.rows(_conversation?['documents']);
    final suggestions = [
      _s(
        'Résume le document importé.',
        'Summarize the uploaded document.',
        'لخّص المستند المرفوع.',
      ),
      _s(
        'Quelle est ma moyenne générale ?',
        'What is my overall average?',
        'ما معدلي العام؟',
      ),
      _s(
        'Explique la validation croisée.',
        'Explain cross-validation.',
        'اشرح التحقق المتقاطع.',
      ),
    ];
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = Text(
      AssistantChatSheet.label(context),
      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      overflow: TextOverflow.ellipsis,
    );
    return SafeArea(
      top: false,
      child: AnimatedPadding(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 120),
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: FractionallySizedBox(
          heightFactor: .94,
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 820,
              height: double.infinity,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 850),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        8,
                        4,
                        0,
                      ),
                      child: Row(
                        children: [
                          const StudioIcon(Icons.auto_awesome_rounded),
                          const SizedBox(width: 10),
                          Expanded(child: title),
                          IconButton(
                            tooltip: _s('Fermer', 'Close', 'إغلاق'),
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(16, 5, 12, 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: DropdownButton<String>(
                              underline: const SizedBox.shrink(),
                              icon: Icon(
                                Icons.expand_more_rounded,
                                color: colors.primary,
                              ),
                              isExpanded: true,
                              value: _selected,
                              hint: Text(
                                _s(
                                  'Conversations',
                                  'Conversations',
                                  'المحادثات',
                                ),
                              ),
                              onChanged: _busy
                                  ? null
                                  : (id) {
                                      if (id != null) _run(() => _refresh(id));
                                    },
                              items: [
                                for (final row in _conversations)
                                  DropdownMenuItem<String>(
                                    value: row['id'].toString(),
                                    child: Text(
                                      row['title'].toString(),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: _s(
                              'Nouvelle conversation',
                              'New conversation',
                              'محادثة جديدة',
                            ),
                            onPressed: _busy ? null : _newConversation,
                            icon: const Icon(Icons.add_comment_outlined),
                          ),
                          PopupMenuButton<String>(
                            enabled: !_busy && _selected != null,
                            onSelected: (action) {
                              if (action == 'rename') {
                                _rename();
                              } else {
                                _deleteConversation();
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'rename',
                                child: Text(
                                  _s('Renommer', 'Rename', 'إعادة تسمية'),
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(_s('Supprimer', 'Delete', 'حذف')),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (docs.isNotEmpty)
                      SizedBox(
                        height: 48,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            for (final doc in docs)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 6,
                                ),
                                child: InputChip(
                                  avatar: const Icon(
                                    Icons.description_outlined,
                                    size: 16,
                                  ),
                                  label: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 200,
                                    ),
                                    child: Text(
                                      doc['filename'].toString(),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  onDeleted: _busy
                                      ? null
                                      : () => _deleteDocument(doc),
                                ),
                              ),
                          ],
                        ),
                      ),
                    const Divider(height: 1),
                    if (_busy) const LinearProgressIndicator(minHeight: 2),
                    if (_uploading)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Text(
                          _s(
                            'Importation et indexation…',
                            'Importing and indexing…',
                            'جارٍ الاستيراد والفهرسة…',
                          ),
                        ),
                      ),
                    if (_error case final error?)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                error,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => _run(() => _refresh(_selected)),
                              child: Text(_s('Actualiser', 'Refresh', 'تحديث')),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: ListView(
                        controller: _scroll,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                        children: [
                          if (messages.isEmpty && !_busy) ...[
                            Icon(
                              Icons.forum_outlined,
                              color: colors.primary,
                              size: 25,
                            ),
                            const SizedBox(height: 9),
                            Text(
                              _s(
                                'Comment puis-je t’aider ?',
                                'How can I help?',
                                'كيف يمكنني مساعدتك؟',
                              ),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _s(
                                'Pose une question ou importe un document de cours. Utilise uniquement des documents que tu as le droit de traiter.',
                                'Ask a question or attach course material you are allowed to process.',
                                'اطرح سؤالًا أو أرفق مستندًا دراسيًا يُسمح لك بمعالجته.',
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final item in suggestions)
                                  ActionChip(
                                    backgroundColor:
                                        context.semanticColors.surface,
                                    avatar: const Icon(
                                      Icons.arrow_outward,
                                      size: 16,
                                    ),
                                    label: Text(item),
                                    onPressed: () => _question.text = item,
                                  ),
                              ],
                            ),
                          ],
                          for (final item in messages) _message(item),
                          if (_pendingQuestion case final pending?)
                            _message({'role': 'user', 'content': pending}),
                          if (_pendingQuestion != null)
                            Text(
                              _s(
                                'Réponse en cours…',
                                'Generating…',
                                'جارٍ إعداد الرد…',
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: DropdownButton<String>(
                        underline: const SizedBox.shrink(),
                        icon: Icon(
                          Icons.expand_more_rounded,
                          color: colors.primary,
                        ),
                        value: _mode,
                        isExpanded: true,
                        onChanged: _busy
                            ? null
                            : (mode) {
                                if (mode != null) setState(() => _mode = mode);
                              },
                        items: [
                          DropdownMenuItem(
                            value: 'auto',
                            child: Text(
                              _s(
                                'Mode automatique',
                                'Automatic mode',
                                'الوضع التلقائي',
                              ),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'general',
                            child: Text(
                              _s(
                                'Question générale',
                                'General question',
                                'سؤال عام',
                              ),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'document',
                            child: Text(
                              _s('Documents', 'Documents', 'المستندات'),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'student',
                            child: Text(
                              _s('Mes données', 'My data', 'بياناتي'),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'hybrid',
                            child: Text(
                              _s(
                                'Documents et données',
                                'Documents and data',
                                'المستندات والبيانات',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    CallbackShortcuts(
                      bindings: {
                        const SingleActivator(
                          LogicalKeyboardKey.enter,
                          control: true,
                        ): _send,
                        const SingleActivator(
                          LogicalKeyboardKey.enter,
                          meta: true,
                        ): _send,
                      },
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        padding: const EdgeInsets.all(5),
                        decoration: Studio.panel(
                          context,
                          accent: colors.primary,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            IconButton(
                              tooltip: _s(
                                'Importer un document',
                                'Attach a document',
                                'إرفاق مستند',
                              ),
                              onPressed: _busy ? null : _pickFile,
                              icon: Icon(
                                Icons.attach_file_rounded,
                                color: colors.primary,
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                key: const ValueKey('assistant-chat-composer'),
                                controller: _question,
                                enabled: !_busy,
                                minLines: 1,
                                maxLines:
                                    MediaQuery.viewInsetsOf(context).bottom > 0
                                    ? 2
                                    : 4,
                                maxLength: 2000,
                                decoration: InputDecoration(
                                  hintText: _s(
                                    'Écris ta question…',
                                    'Ask a question…',
                                    'اكتب سؤالك…',
                                  ),
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  counterText: '',
                                  isDense: true,
                                ),
                              ),
                            ),
                            IconButton.filled(
                              tooltip: _s('Envoyer', 'Send', 'إرسال'),
                              onPressed: _busy ? null : _send,
                              icon: const Icon(Icons.arrow_upward_rounded),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
