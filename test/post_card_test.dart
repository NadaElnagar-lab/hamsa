import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamsa/models/post.dart';
import 'package:hamsa/widgets/post_card.dart';

Post _post(List<String> likes, {int comments = 0}) => Post(
      id: 'p1',
      authorId: 'a',
      authorName: 'Amira',
      text: 'hello',
      createdAt: DateTime(2026, 1, 1),
      likes: likes,
      commentsCount: comments,
    );

void main() {
  testWidgets('like button turns red when liked and back when unliked', (tester) async {
    var likes = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => PostCard(
            post: _post(likes),
            myUid: 'me',
            onLike: () => setState(() => likes = likes.contains('me') ? [] : ['me']),
            onComment: () {},
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    expect(find.text('0'), findsWidgets);

    await tester.tap(find.byKey(const Key('like_button')));
    await tester.pumpAndSettle();
    final liked = tester.widget<Icon>(find.byIcon(Icons.favorite_rounded));
    expect(liked.color, likeRed);
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('like_button')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
  });

  testWidgets('comment button shows count and fires callback', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PostCard(post: _post([], comments: 3), myUid: 'me', onLike: () {}, onComment: () => tapped = true),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('comment_button')));
    expect(tapped, isTrue);
  });
}
