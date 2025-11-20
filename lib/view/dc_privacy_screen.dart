import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class DcPrivacyScreen extends StatelessWidget {
  const DcPrivacyScreen({super.key});

  Future<String> _loadPrivacyPolicy() async {
    return await rootBundle.loadString('assets/privacy_policy.md');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('隐私政策'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Get.back(),
        ),
      ),
      body: FutureBuilder<String>(
        future: _loadPrivacyPolicy(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '加载隐私政策失败',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text('暂无隐私政策内容'),
            );
          }

          return _MarkdownViewer(content: snapshot.data!);
        },
      ),
    );
  }
}

class _MarkdownViewer extends StatelessWidget {
  final String content;

  const _MarkdownViewer({required this.content});

  List<Widget> _parseMarkdown(String markdown, BuildContext context) {
    final List<Widget> widgets = [];
    final lines = markdown.split('\n');

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];

      if (line.isEmpty) {
        widgets.add(const SizedBox(height: 8));
        continue;
      }

      // H1 标题 - #
      if (line.startsWith('# ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 24.0, bottom: 16.0),
          child: Text(
            line.substring(2),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
          ),
        ));
        continue;
      }

      // H2 标题 - ##
      if (line.startsWith('## ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 20.0, bottom: 12.0),
          child: Text(
            line.substring(3),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ));
        continue;
      }

      // H3 标题 - ###
      if (line.startsWith('### ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
          child: Text(
            line.substring(4),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ));
        continue;
      }

      // 分隔线 - ---
      if (line.trim() == '---') {
        widgets.add(const Padding(
          padding: EdgeInsets.symmetric(vertical: 16.0),
          child: Divider(thickness: 2),
        ));
        continue;
      }

      // 无序列表 -
      if (line.startsWith('- ')) {
        final content = line.substring(2);
        final parsedContent = _parseInlineMarkdown(content, context);
        widgets.add(Padding(
          padding: const EdgeInsets.only(left: 16.0, bottom: 4.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('• ', style: TextStyle(fontSize: 16)),
              Expanded(child: parsedContent),
            ],
          ),
        ));
        continue;
      }

      // 普通段落
      final parsedContent = _parseInlineMarkdown(line, context);
      widgets.add(Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: parsedContent,
      ));
    }

    return widgets;
  }

  Widget _parseInlineMarkdown(String text, BuildContext context) {
    final List<InlineSpan> spans = [];
    final boldPattern = RegExp(r'\*\*(.+?)\*\*');
    int lastIndex = 0;

    for (final match in boldPattern.allMatches(text)) {
      // 添加匹配前的普通文本
      if (match.start > lastIndex) {
        spans.add(TextSpan(
          text: text.substring(lastIndex, match.start),
        ));
      }

      // 添加粗体文本
      spans.add(TextSpan(
        text: match.group(1),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ));

      lastIndex = match.end;
    }

    // 添加剩余的文本
    if (lastIndex < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastIndex),
      ));
    }

    return RichText(
      text: TextSpan(
        style: Theme.of(context).textTheme.bodyMedium,
        children: spans.isEmpty ? [TextSpan(text: text)] : spans,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _parseMarkdown(content, context),
      ),
    );
  }
}
