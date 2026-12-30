import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// `CHANGELOG.md` 中的一节：标题与要点列表。
typedef ChangelogSection = ({String title, List<String> items});

/// 解析随应用打包的 `CHANGELOG.md`。首个二级标题之前是写给维护者的说明，忽略。
List<ChangelogSection> parseChangelog(String text) {
  final sections = <ChangelogSection>[];
  for (final raw in text.split('\n')) {
    final line = raw.trim();
    if (line.startsWith('## ')) {
      sections.add((title: line.substring(3).trim(), items: <String>[]));
    } else if (line.startsWith('- ') && sections.isNotEmpty) {
      sections.last.items.add(line.substring(2).trim());
    }
  }
  return sections;
}

/// 更新日志页：展示历次功能与目录改动，离线可用。
class ChangelogPage extends StatefulWidget {
  const ChangelogPage({super.key});

  @override
  State<ChangelogPage> createState() => _ChangelogPageState();
}

class _ChangelogPageState extends State<ChangelogPage> {
  late final Future<List<ChangelogSection>> _sections =
      rootBundle.loadString('CHANGELOG.md').then(parseChangelog);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('更新日志')),
      body: FutureBuilder<List<ChangelogSection>>(
        future: _sections,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('更新日志读取失败'));
          }
          final sections = snapshot.data;
          if (sections == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            itemCount: sections.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final section = sections[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(section.title, style: theme.textTheme.titleMedium),
                      for (final item in section.items)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('•  ', style: theme.textTheme.bodyMedium),
                              Expanded(
                                child: Text(
                                  item,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
