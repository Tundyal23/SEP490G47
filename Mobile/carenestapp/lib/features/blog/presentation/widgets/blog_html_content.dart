import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';

class BlogHtmlContent extends StatelessWidget {
  const BlogHtmlContent({super.key, required this.html});

  final String html;

  @override
  Widget build(BuildContext context) => HtmlWidget(
    html,
    textStyle: const TextStyle(
      color: CareNestColors.ink,
      fontSize: 15,
      height: 1.75,
    ),
    customStylesBuilder: (element) {
      switch (element.localName) {
        case 'img':
          return const {'width': '100%', 'height': 'auto', 'margin': '12px 0'};
        case 'h1':
          return const {'font-size': '26px', 'font-weight': '700'};
        case 'h2':
          return const {'font-size': '22px', 'font-weight': '700'};
        case 'h3':
          return const {'font-size': '19px', 'font-weight': '700'};
        case 'a':
          return const {'color': '#0b715f', 'font-weight': '700'};
        case 'blockquote':
          return const {
            'background-color': '#e4f1e9',
            'border-left': '3px solid #f6a36b',
            'padding': '10px 16px',
          };
        default:
          return null;
      }
    },
    onTapUrl: (url) async {
      final target = Uri.tryParse(url);
      if (target == null) return false;
      return launchUrl(target, mode: LaunchMode.externalApplication);
    },
  );
}
