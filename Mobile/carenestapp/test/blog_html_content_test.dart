import 'package:carenestapp/features/blog/presentation/widgets/blog_html_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'renders blog text and inline images from the same HTML document',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BlogHtmlContent(
              html:
                  '<p>Mở đầu bài viết</p>'
                  '<img src="data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///ywAAAAAAQABAAACAUwAOw==" alt="Minh họa">'
                  '<p>Nội dung sau ảnh</p>',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mở đầu bài viết', findRichText: true), findsOneWidget);
      expect(find.text('Nội dung sau ảnh', findRichText: true), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
    },
  );
}
