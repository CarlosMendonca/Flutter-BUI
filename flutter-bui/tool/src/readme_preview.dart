// Copyright 2026 Carlos Mendonça
//
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import 'dart:io';

import 'package:path/path.dart' as p;

import 'workspace.dart';

const String _rawGithubPrefix =
    'https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/';

/// Generates an offline HTML preview of all package README.md files.
Future<void> runPreviewReadmes(String workspaceRoot) async {
  final outDir = Directory(p.join(workspaceRoot, 'build', 'readme_preview'));
  await outDir.create(recursive: true);

  final tabs = <({String id, String title, String subtitle, String html})>[];

  for (final pkg in kPackages) {
    final readmeFile = File(pkg.readmePath(workspaceRoot));
    final raw = readmeFile.existsSync()
        ? await readmeFile.readAsString()
        : '# ${pkg.title}\n\n_README.md not found at `${readmeFile.path}`._\n';
    final rewritten = _rewriteReadmeUrls(markdown: raw, pkgName: pkg.name);
    tabs.add((
      id: pkg.name,
      title: pkg.title,
      subtitle: pkg.subtitle,
      html: _renderMarkdownToHtml(rewritten),
    ));
  }

  final rootReadme = File(p.join(workspaceRoot, '..', 'README.md'));
  if (rootReadme.existsSync()) {
    final raw = await rootReadme.readAsString();
    final rewritten = _rewriteReadmeUrls(markdown: raw, pkgName: null);
    tabs.add((
      id: 'repo_root',
      title: 'Repository README',
      subtitle: 'Root Flutter-BUI overview',
      html: _renderMarkdownToHtml(rewritten),
    ));
  }

  final outFile = File(p.join(outDir.path, 'index.html'));
  await outFile.writeAsString(_buildPreviewHtml(tabs), flush: true);
  stdout.writeln('Generated local README preview:');
  stdout.writeln('  ${Uri.file(p.canonicalize(outFile.path))}');
}

String _rewriteReadmeUrls({
  required String markdown,
  required String? pkgName,
}) {
  var out = markdown.replaceAll(_rawGithubPrefix, '../../../');

  if (pkgName != null) {
    out = out.replaceAllMapped(
      RegExp(r'(src|srcset)="((?:doc|docs)/[^"]+)"'),
      (Match m) => '${m[1]}="../../packages/$pkgName/${m[2]}"',
    );
    out = out.replaceAllMapped(
      RegExp(r'!\[([^\]]*)\]\(((?:doc|docs)/[^)]+)\)'),
      (Match m) => '![${m[1]}](../../packages/$pkgName/${m[2]})',
    );
  }
  return out;
}

String _buildPreviewHtml(
  List<({String id, String title, String subtitle, String html})> tabs,
) {
  final navButtons = StringBuffer();
  final sections = StringBuffer();

  for (var i = 0; i < tabs.length; i++) {
    final tab = tabs[i];
    final activeClass = i == 0 ? ' active' : '';
    navButtons.writeln(
      '      <button type="button" class="tab-btn$activeClass" '
      'data-tab="${_escapeHtml(tab.id)}" '
      'onclick="selectTab(\'${_escapeHtml(tab.id)}\')">'
      '${_escapeHtml(tab.title)}</button>',
    );
    sections.writeln(
      '    <article id="tab-${_escapeHtml(tab.id)}" '
      'class="readme-panel$activeClass">\n'
      '      <div class="panel-meta">${_escapeHtml(tab.subtitle)}</div>\n'
      '      <div class="markdown-body">\n${tab.html}\n      </div>\n'
      '    </article>',
    );
  }

  return '''<!DOCTYPE html>
<!--
  Copyright 2026 Carlos Mendonça

  SPDX-License-Identifier: GPL-3.0-or-later
-->
<html lang="en" data-theme="dark">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Flutter-BUI Local README Preview</title>
  <style>
    :root[data-theme="dark"] {
      --bg: #0d1117;
      --surface: #161b22;
      --border: #30363d;
      --text: #e6edf3;
      --text-muted: #8b949e;
      --accent: #58a6ff;
      --code-bg: #161b22;
      --table-alt: #161b22;
      --btn-bg: #21262d;
      --btn-active: #1f6feb;
    }
    :root[data-theme="light"] {
      --bg: #ffffff;
      --surface: #f6f8fa;
      --border: #d0d7de;
      --text: #1f2328;
      --text-muted: #656d76;
      --accent: #0969da;
      --code-bg: #f6f8fa;
      --table-alt: #f6f8fa;
      --btn-bg: #eaeef2;
      --btn-active: #0969da;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", "Noto Sans", Helvetica, Arial, sans-serif;
      background: var(--bg);
      color: var(--text);
      line-height: 1.6;
    }
    header {
      position: sticky;
      top: 0;
      z-index: 20;
      background: var(--surface);
      border-bottom: 1px solid var(--border);
      padding: 10px 20px;
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
    }
    .brand {
      font-weight: 700;
      font-size: 15px;
      display: flex;
      align-items: center;
      gap: 10px;
    }
    .tabs {
      display: flex;
      flex-wrap: wrap;
      gap: 6px;
    }
    .tab-btn, .theme-btn {
      border: 1px solid var(--border);
      background: var(--btn-bg);
      color: var(--text);
      border-radius: 6px;
      padding: 6px 12px;
      font-size: 13px;
      font-weight: 500;
      cursor: pointer;
    }
    .tab-btn.active {
      background: var(--btn-active);
      border-color: var(--btn-active);
      color: #ffffff;
    }
    main {
      max-width: 1012px;
      margin: 24px auto 64px;
      padding: 0 24px;
    }
    .readme-panel { display: none; }
    .readme-panel.active { display: block; }
    .panel-meta {
      font-size: 12px;
      color: var(--text-muted);
      margin-bottom: 16px;
      padding-bottom: 8px;
      border-bottom: 1px dashed var(--border);
    }
    .markdown-body h1, .markdown-body h2 {
      border-bottom: 1px solid var(--border);
      padding-bottom: 0.3em;
      margin-top: 24px;
    }
    .markdown-body h3, .markdown-body h4 { margin-top: 20px; }
    .markdown-body a { color: var(--accent); text-decoration: none; }
    .markdown-body a:hover { text-decoration: underline; }
    .markdown-body img {
      max-width: 100%;
      height: auto;
      border-radius: 6px;
    }
    .markdown-body pre {
      background: var(--code-bg);
      border: 1px solid var(--border);
      border-radius: 6px;
      padding: 14px 16px;
      overflow-x: auto;
      font-size: 13px;
      line-height: 1.45;
    }
    .markdown-body code {
      font-family: ui-monospace, SFMono-Regular, SF Mono, Menlo, Consolas, monospace;
      background: var(--code-bg);
      padding: 0.2em 0.4em;
      border-radius: 4px;
      font-size: 85%;
    }
    .markdown-body pre code {
      background: transparent;
      padding: 0;
      font-size: 100%;
    }
    .markdown-body blockquote {
      margin: 0 0 16px;
      padding: 0 1em;
      color: var(--text-muted);
      border-left: 0.25em solid var(--border);
    }
    .markdown-body table {
      border-collapse: collapse;
      width: 100%;
      margin: 16px 0;
    }
    .markdown-body th, .markdown-body td {
      border: 1px solid var(--border);
      padding: 8px 12px;
      text-align: left;
    }
    .markdown-body tr:nth-child(2n) {
      background: var(--table-alt);
    }
    .markdown-body hr {
      border: 0;
      border-top: 1px solid var(--border);
      margin: 24px 0;
    }
  </style>
</head>
<body>
  <header>
    <div class="brand">
      <span>Flutter-BUI README Preview</span>
      <nav class="tabs">
$navButtons      </nav>
    </div>
    <button id="theme-toggle" type="button" class="theme-btn" onclick="toggleTheme()">
      Theme: Dark (Switch to Light)
    </button>
  </header>
  <main>
$sections  </main>
  <script>
    function selectTab(id) {
      document.querySelectorAll('.tab-btn').forEach(btn => {
        btn.classList.toggle('active', btn.dataset.tab === id);
      });
      document.querySelectorAll('.readme-panel').forEach(panel => {
        panel.classList.toggle('active', panel.id === 'tab-' + id);
      });
    }

    function applyPictureTheme(theme) {
      document.querySelectorAll('picture').forEach(pic => {
        const img = pic.querySelector('img');
        if (!img) return;
        if (!img.dataset.defaultSrc) {
          img.dataset.defaultSrc = img.getAttribute('src') || '';
        }
        const sources = Array.from(pic.querySelectorAll('source'));
        let matched = null;
        for (const src of sources) {
          const media = src.dataset.origMedia || src.getAttribute('media') || '';
          if (!src.dataset.origMedia && media) {
            src.dataset.origMedia = media;
          }
          src.setAttribute('media', 'not all');
          if (media.includes('prefers-color-scheme: ' + theme)) {
            matched = src.getAttribute('srcset');
          }
        }
        img.setAttribute('src', matched || img.dataset.defaultSrc);
      });
    }

    function setTheme(theme) {
      document.documentElement.setAttribute('data-theme', theme);
      const btn = document.getElementById('theme-toggle');
      btn.textContent = theme === 'dark'
        ? 'Theme: Dark (Switch to Light)'
        : 'Theme: Light (Switch to Dark)';
      applyPictureTheme(theme);
    }

    function toggleTheme() {
      const current = document.documentElement.getAttribute('data-theme') || 'dark';
      setTheme(current === 'dark' ? 'light' : 'dark');
    }

    setTheme('dark');
  </script>
</body>
</html>
''';
}

String _renderMarkdownToHtml(String markdown) {
  final lines = markdown.replaceAll('\r\n', '\n').split('\n');
  final out = StringBuffer();
  var i = 0;

  while (i < lines.length) {
    final line = lines[i];
    final trimmed = line.trim();

    if (trimmed.isEmpty) {
      i++;
      continue;
    }

    if (trimmed.startsWith('```')) {
      final lang = trimmed.substring(3).trim();
      final code = StringBuffer();
      i++;
      while (i < lines.length && !lines[i].trim().startsWith('```')) {
        code.writeln(lines[i]);
        i++;
      }
      if (i < lines.length) i++;
      final classAttr = lang.isEmpty
          ? ''
          : ' class="language-${_escapeHtml(lang)}"';
      out.writeln(
        '<pre><code$classAttr>${_escapeHtml(code.toString())}</code></pre>',
      );
      continue;
    }

    if (trimmed.startsWith('<') &&
        (trimmed.startsWith('<p') ||
            trimmed.startsWith('</p') ||
            trimmed.startsWith('<picture') ||
            trimmed.startsWith('</picture') ||
            trimmed.startsWith('<source') ||
            trimmed.startsWith('<img') ||
            trimmed.startsWith('<div') ||
            trimmed.startsWith('</div') ||
            trimmed.startsWith('<details') ||
            trimmed.startsWith('</details') ||
            trimmed.startsWith('<summary') ||
            trimmed.startsWith('<a ') ||
            trimmed.startsWith('<br') ||
            trimmed.startsWith('<!--'))) {
      final block = StringBuffer()..writeln(line);
      i++;
      while (i < lines.length && lines[i].trim().isNotEmpty) {
        block.writeln(lines[i]);
        i++;
      }
      out.writeln(block.toString());
      continue;
    }

    if (RegExp(r'^(-{3,}|\*{3,}|_{3,})$').hasMatch(trimmed)) {
      out.writeln('<hr>');
      i++;
      continue;
    }

    final heading = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(trimmed);
    if (heading != null) {
      final level = heading[1]!.length;
      out.writeln('<h$level>${_renderInline(heading[2]!.trim())}</h$level>');
      i++;
      continue;
    }

    if (trimmed.startsWith('>')) {
      final quoteLines = <String>[];
      while (i < lines.length && lines[i].trim().startsWith('>')) {
        quoteLines.add(lines[i].trim().replaceFirst(RegExp(r'^>\s?'), ''));
        i++;
      }
      out.writeln(
        '<blockquote><p>${_renderInline(quoteLines.join(' '))}</p></blockquote>',
      );
      continue;
    }

    if (line.contains('|') &&
        i + 1 < lines.length &&
        RegExp(r'^\s*\|?[\s:-]+\|[\s|:-]*$').hasMatch(lines[i + 1])) {
      final headers = _splitTableRow(line);
      i += 2;
      final rows = <List<String>>[];
      while (i < lines.length &&
          lines[i].trim().isNotEmpty &&
          lines[i].contains('|')) {
        rows.add(_splitTableRow(lines[i]));
        i++;
      }
      out.writeln('<table><thead><tr>');
      for (final h in headers) {
        out.writeln('<th>${_renderInline(h)}</th>');
      }
      out.writeln('</tr></thead><tbody>');
      for (final row in rows) {
        out.writeln('<tr>');
        for (final cell in row) {
          out.writeln('<td>${_renderInline(cell)}</td>');
        }
        out.writeln('</tr>');
      }
      out.writeln('</tbody></table>');
      continue;
    }

    if (RegExp(r'^[-*+]\s+').hasMatch(trimmed)) {
      out.writeln('<ul>');
      while (i < lines.length && RegExp(r'^\s*[-*+]\s+').hasMatch(lines[i])) {
        final item = lines[i].trim().replaceFirst(RegExp(r'^[-*+]\s+'), '');
        out.writeln('<li>${_renderInline(item)}</li>');
        i++;
      }
      out.writeln('</ul>');
      continue;
    }

    if (RegExp(r'^\d+\.\s+').hasMatch(trimmed)) {
      out.writeln('<ol>');
      while (i < lines.length && RegExp(r'^\s*\d+\.\s+').hasMatch(lines[i])) {
        final item = lines[i].trim().replaceFirst(RegExp(r'^\d+\.\s+'), '');
        out.writeln('<li>${_renderInline(item)}</li>');
        i++;
      }
      out.writeln('</ol>');
      continue;
    }

    final para = <String>[trimmed];
    i++;
    while (i < lines.length) {
      final next = lines[i].trim();
      if (next.isEmpty ||
          next.startsWith('#') ||
          next.startsWith('```') ||
          next.startsWith('>') ||
          RegExp(r'^[-*+]\s+').hasMatch(next) ||
          RegExp(r'^\d+\.\s+').hasMatch(next)) {
        break;
      }
      para.add(next);
      i++;
    }
    out.writeln('<p>${_renderInline(para.join(' '))}</p>');
  }

  return out.toString();
}

List<String> _splitTableRow(String line) {
  var cleaned = line.trim();
  if (cleaned.startsWith('|')) cleaned = cleaned.substring(1);
  if (cleaned.endsWith('|')) {
    cleaned = cleaned.substring(0, cleaned.length - 1);
  }
  return cleaned.split('|').map((String c) => c.trim()).toList();
}

String _renderInline(String text) {
  final placeholders = <String>[];
  var working = text.replaceAllMapped(RegExp(r'`([^`]+)`'), (Match m) {
    final idx = placeholders.length;
    placeholders.add('<code>${_escapeHtml(m[1]!)}</code>');
    return '\u0000CODE$idx\u0000';
  });

  working = _escapeHtml(working);

  working = working.replaceAllMapped(
    RegExp(r'!\[([^\]]*)\]\(([^)]+)\)'),
    (Match m) => '<img alt="${m[1]}" src="${m[2]}">',
  );

  working = working.replaceAllMapped(
    RegExp(r'\[([^\]]+)\]\(([^)]+)\)'),
    (Match m) => '<a href="${m[2]}">${m[1]}</a>',
  );

  working = working.replaceAllMapped(
    RegExp(r'\*\*([^*]+)\*\*'),
    (Match m) => '<strong>${m[1]}</strong>',
  );
  working = working.replaceAllMapped(
    RegExp(r'\*([^*]+)\*'),
    (Match m) => '<em>${m[1]}</em>',
  );

  for (var idx = 0; idx < placeholders.length; idx++) {
    working = working.replaceAll('\u0000CODE$idx\u0000', placeholders[idx]);
  }
  return working;
}

String _escapeHtml(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
